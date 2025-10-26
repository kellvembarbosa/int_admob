import 'dart:async';
import 'dart:collection';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/ad_logger.dart';
import '../core/ad_config.dart';
import '../enums/ad_unit_type.dart';

/// Entrada de registro de requisição
class RequestEntry {
  final DateTime timestamp;
  final bool success;
  final AdUnitType adType;

  RequestEntry({
    required this.timestamp,
    required this.success,
    required this.adType,
  });
}

/// Estatísticas de requisições para um tipo de anúncio
class RequestStats {
  int totalRequests = 0;
  int successfulRequests = 0;
  int failedRequests = 0;
  DateTime? lastRequestTime;
  DateTime? lastSuccessTime;
  int consecutiveFailures = 0;
  Duration currentBackoff = Duration.zero;

  /// Taxa de sucesso (0.0 a 1.0)
  double get successRate {
    if (totalRequests == 0) return 0.0;
    return successfulRequests / totalRequests;
  }

  /// Verifica se está em backoff
  bool get isInBackoff => currentBackoff.inMilliseconds > 0;

  /// Registra uma nova requisição
  void recordRequest(bool success) {
    totalRequests++;
    lastRequestTime = DateTime.now();

    if (success) {
      successfulRequests++;
      lastSuccessTime = DateTime.now();
      consecutiveFailures = 0;
      currentBackoff = Duration.zero;
    } else {
      failedRequests++;
      consecutiveFailures++;
    }
  }

  /// Calcula o próximo backoff
  Duration calculateNextBackoff(
    Duration baseDelay,
    double multiplier,
    Duration maxDelay,
  ) {
    if (consecutiveFailures <= 1) return Duration.zero;

    final nextBackoff = Duration(
      milliseconds:
          (baseDelay.inMilliseconds * (multiplier * (consecutiveFailures - 1)))
              .round(),
    );

    return nextBackoff > maxDelay ? maxDelay : nextBackoff;
  }

  /// Reseta as estatísticas
  void reset() {
    totalRequests = 0;
    successfulRequests = 0;
    failedRequests = 0;
    lastRequestTime = null;
    lastSuccessTime = null;
    consecutiveFailures = 0;
    currentBackoff = Duration.zero;
  }
}

/// Controlador de frequência para evitar sobrecarga de requisições
class FrequencyController {
  static FrequencyController? _instance;
  static FrequencyController get instance =>
      _instance ??= FrequencyController._internal();

  FrequencyController._internal() {
    _initialize();
  }

  final AdLogger _logger = AdLogger.instance;
  SharedPreferences? _prefs;
  final Map<String, Queue<RequestEntry>> _requestHistory = {};
  final Map<String, RequestStats> _requestStats = {};
  Timer? _cleanupTimer;

  /// Inicializa o controlador
  Future<void> _initialize() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      _loadPersistedStats();
      _startCleanupTimer();
      _logger.info('FrequencyController initialized');
    } catch (e, stackTrace) {
      _logger.logException(
        'FrequencyController initialization',
        e is Exception ? e as Exception : Exception(e.toString()),
        stackTrace,
      );
    }
  }

  /// Inicia o timer de limpeza automática
  void _startCleanupTimer() {
    _cleanupTimer?.cancel();
    _cleanupTimer = Timer.periodic(
      Duration(minutes: 10),
      (_) => _cleanupOldEntries(),
    );
  }

  /// Verifica se pode fazer uma requisição para o tipo de anúncio
  Future<bool> canMakeRequest(
    AdUnitType adType, {
    FrequencyControlConfig? config,
  }) async {
    try {
      final effectiveConfig = config ?? FrequencyControlConfig();
      final key = adType.identifier;

      // Verifica limites de tempo
      if (!_checkTimeLimits(key, effectiveConfig)) {
        _logger.debug('Request blocked by time limits: $key');
        return false;
      }

      // Verifica backoff exponencial
      if (!_checkBackoff(key, effectiveConfig)) {
        _logger.debug('Request blocked by backoff: $key');
        return false;
      }

      return true;
    } catch (e, stackTrace) {
      _logger.logException(
        'FrequencyController.canMakeRequest',
        e is Exception ? e as Exception : Exception(e.toString()),
        stackTrace,
      );
      return true; // Em caso de erro, permite a requisição
    }
  }

  /// Registra uma requisição
  Future<void> recordRequest(
    AdUnitType adType,
    bool success, {
    FrequencyControlConfig? config,
  }) async {
    try {
      final effectiveConfig = config ?? FrequencyControlConfig();
      final key = adType.identifier;
      final entry = RequestEntry(
        timestamp: DateTime.now(),
        success: success,
        adType: adType,
      );

      // Adiciona ao histórico
      _addToHistory(key, entry);

      // Atualiza estatísticas
      _updateStats(key, success, effectiveConfig);

      // Persiste estatísticas
      await _persistStats(key);

      _logger.debug(
        'Request recorded: $key (${success ? 'success' : 'failure'})',
      );
    } catch (e, stackTrace) {
      _logger.logException(
        'FrequencyController.recordRequest',
        e is Exception ? e as Exception : Exception(e.toString()),
        stackTrace,
      );
    }
  }

  /// Registra uma impressão
  Future<void> recordImpression(AdUnitType adType) async {
    try {
      // Impressões não contam para limites de requisição
      // Mas podem ser usadas para estatísticas futuras
      _logger.debug('Impression recorded: ${adType.identifier}');
    } catch (e, stackTrace) {
      _logger.logException(
        'FrequencyController.recordImpression',
        e as Exception,
        stackTrace,
      );
    }
  }

  /// Obtém o delay até a próxima requisição permitida
  Duration getNextRequestDelay(
    AdUnitType adType, {
    FrequencyControlConfig? config,
  }) {
    try {
      final effectiveConfig = config ?? FrequencyControlConfig();
      final key = adType.identifier;
      final now = DateTime.now();

      // Verifica se está em backoff
      final stats = _requestStats[key];
      if (stats?.isInBackoff == true) {
        final backoffEnd = now.add(stats!.currentBackoff);
        return backoffEnd.difference(now);
      }

      // Verifica limites de tempo
      final history = _requestHistory[key];
      if (history != null) {
        // Verifica limite por minuto
        final minuteAgo = now.subtract(Duration(minutes: 1));
        final recentMinuteRequests =
            history.where((e) => e.timestamp.isAfter(minuteAgo)).length;
        if (recentMinuteRequests >= effectiveConfig.maxRequestsPerMinute) {
          final oldestRecent = history
              .where((e) => e.timestamp.isAfter(minuteAgo))
              .reduce((a, b) => a.timestamp.isBefore(b.timestamp) ? a : b);
          return minuteAgo
              .add(Duration(minutes: 1))
              .difference(oldestRecent.timestamp);
        }

        // Verifica limite por hora
        final hourAgo = now.subtract(Duration(hours: 1));
        final recentHourRequests =
            history.where((e) => e.timestamp.isAfter(hourAgo)).length;
        if (recentHourRequests >= effectiveConfig.maxRequestsPerHour) {
          final oldestRecent = history
              .where((e) => e.timestamp.isAfter(hourAgo))
              .reduce((a, b) => a.timestamp.isBefore(b.timestamp) ? a : b);
          return hourAgo
              .add(Duration(hours: 1))
              .difference(oldestRecent.timestamp);
        }

        // Verifica limite por dia
        final dayAgo = now.subtract(Duration(days: 1));
        final recentDayRequests =
            history.where((e) => e.timestamp.isAfter(dayAgo)).length;
        if (recentDayRequests >= effectiveConfig.maxRequestsPerDay) {
          final oldestRecent = history
              .where((e) => e.timestamp.isAfter(dayAgo))
              .reduce((a, b) => a.timestamp.isBefore(b.timestamp) ? a : b);
          return dayAgo
              .add(Duration(days: 1))
              .difference(oldestRecent.timestamp);
        }
      }

      return Duration.zero;
    } catch (e, stackTrace) {
      _logger.logException(
        'FrequencyController.getNextRequestDelay',
        e as Exception,
        stackTrace,
      );
      return Duration.zero;
    }
  }

  /// Obtém estatísticas detalhadas
  Map<String, dynamic> getStats() {
    final stats = <String, dynamic>{};

    for (final entry in _requestStats.entries) {
      final requestStats = entry.value;
      final history = _requestHistory[entry.key];

      stats[entry.key] = {
        'totalRequests': requestStats.totalRequests,
        'successfulRequests': requestStats.successfulRequests,
        'failedRequests': requestStats.failedRequests,
        'successRate': requestStats.successRate,
        'consecutiveFailures': requestStats.consecutiveFailures,
        'isInBackoff': requestStats.isInBackoff,
        'currentBackoffMs': requestStats.currentBackoff.inMilliseconds,
        'lastRequestTime': requestStats.lastRequestTime?.toIso8601String(),
        'lastSuccessTime': requestStats.lastSuccessTime?.toIso8601String(),
        'recentRequestsMinute':
            history
                ?.where(
                  (e) => e.timestamp.isAfter(
                    DateTime.now().subtract(Duration(minutes: 1)),
                  ),
                )
                .length ??
            0,
        'recentRequestsHour':
            history
                ?.where(
                  (e) => e.timestamp.isAfter(
                    DateTime.now().subtract(Duration(hours: 1)),
                  ),
                )
                .length ??
            0,
        'recentRequestsDay':
            history
                ?.where(
                  (e) => e.timestamp.isAfter(
                    DateTime.now().subtract(Duration(days: 1)),
                  ),
                )
                .length ??
            0,
      };
    }

    return {
      'adTypes': stats,
      'totalAdTypes': _requestStats.length,
      'cleanupTimerActive': _cleanupTimer?.isActive ?? false,
    };
  }

  /// Reseta todas as estatísticas
  Future<void> reset() async {
    try {
      _requestHistory.clear();
      _requestStats.clear();

      if (_prefs != null) {
        final keys = _prefs!.getKeys().where(
          (key) => key.startsWith('freq_stats_'),
        );
        for (final key in keys) {
          await _prefs!.remove(key);
        }
      }

      _logger.info('FrequencyController reset');
    } catch (e, stackTrace) {
      _logger.logException(
        'FrequencyController.reset',
        e is Exception ? e as Exception : Exception(e.toString()),
        stackTrace,
      );
    }
  }

  /// Verifica limites de tempo
  bool _checkTimeLimits(String adType, FrequencyControlConfig config) {
    final now = DateTime.now();
    final history = _requestHistory[adType];

    if (history == null) return true;

    // Verifica limite por minuto
    final minuteAgo = now.subtract(Duration(minutes: 1));
    final recentMinuteRequests =
        history.where((e) => e.timestamp.isAfter(minuteAgo)).length;
    if (recentMinuteRequests >= config.maxRequestsPerMinute) {
      return false;
    }

    // Verifica limite por hora
    final hourAgo = now.subtract(Duration(hours: 1));
    final recentHourRequests =
        history.where((e) => e.timestamp.isAfter(hourAgo)).length;
    if (recentHourRequests >= config.maxRequestsPerHour) {
      return false;
    }

    // Verifica limite por dia
    final dayAgo = now.subtract(Duration(days: 1));
    final recentDayRequests =
        history.where((e) => e.timestamp.isAfter(dayAgo)).length;
    if (recentDayRequests >= config.maxRequestsPerDay) {
      return false;
    }

    return true;
  }

  /// Verifica backoff exponencial
  bool _checkBackoff(String adType, FrequencyControlConfig config) {
    final stats = _requestStats[adType];
    if (stats?.isInBackoff == true) {
      final backoffEnd = DateTime.now().add(stats!.currentBackoff);
      if (DateTime.now().isBefore(backoffEnd)) {
        return false;
      } else {
        // Backoff expirou
        stats.currentBackoff = Duration.zero;
      }
    }
    return true;
  }

  /// Adiciona entrada ao histórico
  void _addToHistory(String adType, RequestEntry entry) {
    final history = _requestHistory.putIfAbsent(adType, () => Queue());
    history.add(entry);

    // Mantém apenas as últimas 24 horas no histórico
    final dayAgo = DateTime.now().subtract(Duration(days: 1));
    while (history.isNotEmpty && history.first.timestamp.isBefore(dayAgo)) {
      history.removeFirst();
    }
  }

  /// Atualiza estatísticas
  void _updateStats(
    String adType,
    bool success,
    FrequencyControlConfig config,
  ) {
    final stats = _requestStats.putIfAbsent(adType, () => RequestStats());
    stats.recordRequest(success);

    if (!success) {
      stats.currentBackoff = stats.calculateNextBackoff(
        config.backoffBaseDelay,
        config.backoffMultiplier,
        config.maxBackoffDelay,
      );
    }
  }

  /// Limpa entradas antigas
  void _cleanupOldEntries() {
    try {
      final now = DateTime.now();
      final dayAgo = now.subtract(Duration(days: 1));

      for (final entry in _requestHistory.entries) {
        final history = entry.value;
        while (history.isNotEmpty && history.first.timestamp.isBefore(dayAgo)) {
          history.removeFirst();
        }
      }

      _logger.debug('FrequencyController cleanup completed');
    } catch (e, stackTrace) {
      _logger.logException(
        'FrequencyController._cleanupOldEntries',
        e as Exception,
        stackTrace,
      );
    }
  }

  /// Carrega estatísticas persistidas
  void _loadPersistedStats() {
    if (_prefs == null) return;

    try {
      final keys = _prefs!.getKeys().where(
        (key) => key.startsWith('freq_stats_'),
      );

      for (final key in keys) {
        final adType = key.substring('freq_stats_'.length);
        final json = _prefs!.getString(key);

        if (json != null) {
          // Implementar desserialização das estatísticas
          // Por enquanto, apenas inicializa estatísticas vazias
          _requestStats[adType] = RequestStats();
        }
      }
    } catch (e, stackTrace) {
      _logger.logException(
        'FrequencyController._loadPersistedStats',
        e as Exception,
        stackTrace,
      );
    }
  }

  /// Persiste estatísticas
  Future<void> _persistStats(String adType) async {
    if (_prefs == null) return;

    try {
      final stats = _requestStats[adType];
      if (stats != null) {
        // Implementar serialização das estatísticas
        // Por enquanto, não persiste dados complexos
        await _prefs!.setInt('freq_stats_${adType}_total', stats.totalRequests);
        await _prefs!.setInt(
          'freq_stats_${adType}_success',
          stats.successfulRequests,
        );
        await _prefs!.setInt(
          'freq_stats_${adType}_failures',
          stats.failedRequests,
        );
      }
    } catch (e, stackTrace) {
      _logger.logException(
        'FrequencyController._persistStats',
        e as Exception,
        stackTrace,
      );
    }
  }

  /// Libera recursos
  void dispose() {
    _cleanupTimer?.cancel();
    _requestHistory.clear();
    _requestStats.clear();
    _logger.debug('FrequencyController disposed');
  }
}
