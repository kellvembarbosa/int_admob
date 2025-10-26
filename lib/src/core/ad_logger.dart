import 'dart:io';
import 'dart:developer' as developer;
import '../enums/log_level.dart';
import '../models/ad_error.dart';

/// Sistema de logging detalhado para debugging de anúncios
class AdLogger {
  static AdLogger? _instance;
  static AdLogger get instance => _instance ??= AdLogger._internal();

  AdLogger._internal();

  /// Nível atual de log
  LogLevel _currentLevel = LogLevel.info;

  /// Indica se o logging está habilitado
  bool _enabled = true;

  /// Prefixo para todas as mensagens de log
  static const String _prefix = '[IntAdMob]';

  /// Inicializa o logger com configuração
  void initialize({required LogLevel level, bool enabled = true}) {
    _currentLevel = level;
    _enabled = enabled;

    if (_enabled && _currentLevel.shouldLog(LogLevel.info)) {
      info('Logger initialized with level: ${level.description}');
    }
  }

  /// Define o nível de log
  void setLevel(LogLevel level) {
    _currentLevel = level;
    if (_enabled && _currentLevel.shouldLog(LogLevel.info)) {
      info('Log level changed to: ${level.description}');
    }
  }

  /// Habilita ou desabilita o logging
  void setEnabled(bool enabled) {
    _enabled = enabled;
    if (_enabled && _currentLevel.shouldLog(LogLevel.info)) {
      info('Logging ${enabled ? 'enabled' : 'disabled'}');
    }
  }

  /// Verifica se um nível específico deve ser logado
  bool _shouldLog(LogLevel level) => _enabled && _currentLevel.shouldLog(level);

  /// Formata uma mensagem de log
  String _formatMessage(LogLevel level, String message) {
    final timestamp = DateTime.now().toIso8601String();
    final levelStr = level.description.padRight(7);
    return '$timestamp $_prefix [$levelStr] $message';
  }

  /// Log em nível DEBUG
  void debug(String message, [Object? error, StackTrace? stackTrace]) {
    if (!_shouldLog(LogLevel.debug)) return;

    final formattedMessage = _formatMessage(LogLevel.debug, message);

    if (Platform.isIOS || Platform.isAndroid) {
      developer.log(
        formattedMessage,
        time: DateTime.now(),
        level: _getDeveloperLevel(LogLevel.debug),
        error: error,
        stackTrace: stackTrace,
      );
    } else {
      print('${LogLevel.debug.colorCode}$formattedMessage\x1B[0m');
      if (error != null) print('  Error: $error');
      if (stackTrace != null) print('  StackTrace: $stackTrace');
    }
  }

  /// Log em nível INFO
  void info(String message, [Object? error, StackTrace? stackTrace]) {
    if (!_shouldLog(LogLevel.info)) return;

    final formattedMessage = _formatMessage(LogLevel.info, message);

    if (Platform.isIOS || Platform.isAndroid) {
      developer.log(
        formattedMessage,
        time: DateTime.now(),
        level: _getDeveloperLevel(LogLevel.info),
        error: error,
        stackTrace: stackTrace,
      );
    } else {
      print('${LogLevel.info.colorCode}$formattedMessage\x1B[0m');
      if (error != null) print('  Error: $error');
      if (stackTrace != null) print('  StackTrace: $stackTrace');
    }
  }

  /// Log em nível WARNING
  void warning(String message, [Object? error, StackTrace? stackTrace]) {
    if (!_shouldLog(LogLevel.warning)) return;

    final formattedMessage = _formatMessage(LogLevel.warning, message);

    if (Platform.isIOS || Platform.isAndroid) {
      developer.log(
        formattedMessage,
        time: DateTime.now(),
        level: _getDeveloperLevel(LogLevel.warning),
        error: error,
        stackTrace: stackTrace,
      );
    } else {
      print('${LogLevel.warning.colorCode}$formattedMessage\x1B[0m');
      if (error != null) print('  Error: $error');
      if (stackTrace != null) print('  StackTrace: $stackTrace');
    }
  }

  /// Log em nível ERROR
  void error(String message, [Object? error, StackTrace? stackTrace]) {
    if (!_shouldLog(LogLevel.error)) return;

    final formattedMessage = _formatMessage(LogLevel.error, message);

    if (Platform.isIOS || Platform.isAndroid) {
      developer.log(
        formattedMessage,
        time: DateTime.now(),
        level: _getDeveloperLevel(LogLevel.error),
        error: error,
        stackTrace: stackTrace,
      );
    } else {
      print('${LogLevel.error.colorCode}$formattedMessage\x1B[0m');
      if (error != null) print('  Error: $error');
      if (stackTrace != null) print('  StackTrace: $stackTrace');
    }
  }

  /// Log específico para eventos de anúncios
  void logAdEvent(String adType, String event, [Map<String, dynamic>? data]) {
    if (!_shouldLog(LogLevel.info)) return;

    final dataStr =
        data != null && data.isNotEmpty ? ' | Data: ${data.toString()}' : '';

    info('Ad Event: $adType -> $event$dataStr');
  }

  /// Log específico para performance
  void logPerformance(
    String operation,
    Duration duration, [
    Map<String, dynamic>? data,
  ]) {
    if (!_shouldLog(LogLevel.debug)) return;

    final dataStr =
        data != null && data.isNotEmpty ? ' | Data: ${data.toString()}' : '';

    debug('Performance: $operation took ${duration.inMilliseconds}ms$dataStr');
  }

  /// Log específico para erros de anúncios
  void logAdError(AdError adError) {
    if (!_shouldLog(LogLevel.error)) return;

    error('Ad Error: ${adError.description}', adError);
  }

  /// Log específico para inicialização
  void logInitialization(String component, bool success, [String? error]) {
    if (!_shouldLog(LogLevel.info)) return;

    if (success) {
      info('Component initialized: $component');
    } else {
      final errorMsg =
          error != null
              ? 'Component initialization failed: $component - $error'
              : 'Component initialization failed: $component';
      this.error(errorMsg);
    }
  }

  /// Log específico para cache
  void logCacheOperation(String operation, String key, [bool? success]) {
    if (!_shouldLog(LogLevel.debug)) return;

    final status = success != null ? (success ? 'SUCCESS' : 'FAILED') : '';
    debug('Cache $operation: $key $status'.trim());
  }

  /// Log específico para configuração
  void logConfiguration(String component, Map<String, dynamic> config) {
    if (!_shouldLog(LogLevel.info)) return;

    info('Configuration for $component: ${config.toString()}');
  }

  /// Log específico para callbacks
  void logCallback(String callbackType, String adType, [bool? executed]) {
    if (!_shouldLog(LogLevel.debug)) return;

    final status = executed != null ? (executed ? 'EXECUTED' : 'SKIPPED') : '';
    debug('Callback $callbackType for $adType $status'.trim());
  }

  /// Converte LogLevel para nível do developer.log
  int _getDeveloperLevel(LogLevel level) {
    switch (level) {
      case LogLevel.debug:
        return 500;
      case LogLevel.info:
        return 800;
      case LogLevel.warning:
        return 900;
      case LogLevel.error:
        return 1000;
      case LogLevel.none:
        return 0;
    }
  }

  /// Obtém estatísticas do logger
  Map<String, dynamic> getStats() {
    return {
      'enabled': _enabled,
      'level': _currentLevel.name,
      'levelDescription': _currentLevel.description,
      'platform': Platform.operatingSystem,
    };
  }

  /// Reseta o logger para o estado inicial
  void reset() {
    _currentLevel = LogLevel.info;
    _enabled = true;
    if (_enabled && _currentLevel.shouldLog(LogLevel.info)) {
      info('Logger reset to default state');
    }
  }
}

/// Extension para facilitar o uso do logger
extension AdLoggerExtension on AdLogger {
  /// Método para log de exceções
  void logException(
    String context,
    Exception exception, [
    StackTrace? stackTrace,
  ]) {
    error(
      'Exception in $context: ${exception.toString()}',
      exception,
      stackTrace,
    );
  }

  /// Método para log de operações assíncronas
  Future<T> logAsyncOperation<T>(
    String operation,
    Future<T> Function() func, {
    Map<String, dynamic>? data,
  }) async {
    final stopwatch = Stopwatch()..start();

    try {
      logAdEvent('operation', 'start', {'operation': operation, ...?data});

      final result = await func();

      stopwatch.stop();
      logPerformance(operation, stopwatch.elapsed, {
        'status': 'success',
        ...?data,
      });
      logAdEvent('operation', 'complete', {
        'operation': operation,
        'duration': stopwatch.elapsedMilliseconds,
      });

      return result;
    } catch (e, stackTrace) {
      stopwatch.stop();
      logPerformance(operation, stopwatch.elapsed, {
        'status': 'error',
        ...?data,
      });
      logAdEvent('operation', 'error', {
        'operation': operation,
        'error': e.toString(),
      });

      if (e is Exception) {
        logException(operation, e, stackTrace);
      } else {
        error('Error in $operation: ${e.toString()}', e, stackTrace);
      }

      rethrow;
    }
  }
}
