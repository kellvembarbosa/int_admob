import 'dart:async';
import '../core/ad_logger.dart';
import '../core/ad_config.dart';

/// Serviço para controle de frequência de exibição de anúncios interstitial
class InterstitialFrequencyLimiter {
  static InterstitialFrequencyLimiter? _instance;
  static InterstitialFrequencyLimiter get instance =>
      _instance ??= InterstitialFrequencyLimiter._internal();

  InterstitialFrequencyLimiter._internal();

  final AdLogger _logger = AdLogger.instance;

  /// Timestamp da última exibição de anúncio interstitial
  DateTime? _lastInterstitialShowTime;

  /// Timestamp da última exibição de anúncio premiado
  DateTime? _lastRewardedShowTime;

  /// Contador de tentativas bloqueadas
  int _blockedInterstitialAttempts = 0;
  int _blockedRewardedAttempts = 0;

  /// Configuração atual
  Duration _interstitialShowInterval = const Duration(seconds: 30);
  Duration _rewardedShowInterval = const Duration(seconds: 30);

  /// Atualiza a configuração do limitador
  void updateConfig(AdConfig config) {
    _interstitialShowInterval = config.interstitialShowInterval;
    _rewardedShowInterval =
        config.interstitialShowInterval; // Usa o mesmo intervalo por padrão

    _logger.debug(
      'Interstitial frequency limiter updated: '
      'interstitial interval=${_interstitialShowInterval.inSeconds}s, '
      'rewarded interval=${_rewardedShowInterval.inSeconds}s',
    );
  }

  /// Verifica se pode exibir um anúncio interstitial
  bool canShowInterstitial({bool forceShow = false}) {
    if (forceShow) {
      _logger.debug('Force show interstitial, bypassing frequency limit');
      return true;
    }

    if (_lastInterstitialShowTime == null) {
      _logger.debug('No previous interstitial show, allowing display');
      return true;
    }

    final now = DateTime.now();
    final timeSinceLastShow = now.difference(_lastInterstitialShowTime!);

    if (timeSinceLastShow >= _interstitialShowInterval) {
      _logger.debug('Interstitial frequency limit passed, allowing display');
      return true;
    }

    final remainingTime = _interstitialShowInterval - timeSinceLastShow;
    _blockedInterstitialAttempts++;

    _logger.debug(
      'Interstitial frequency limit active, blocking display. '
      'Remaining time: ${remainingTime.inSeconds}s, '
      'Blocked attempts: $_blockedInterstitialAttempts',
    );

    return false;
  }

  /// Verifica se pode exibir um anúncio premiado
  bool canShowRewarded({bool forceShow = false}) {
    if (forceShow) {
      _logger.debug('Force show rewarded, bypassing frequency limit');
      return true;
    }

    if (_lastRewardedShowTime == null) {
      _logger.debug('No previous rewarded show, allowing display');
      return true;
    }

    final now = DateTime.now();
    final timeSinceLastShow = now.difference(_lastRewardedShowTime!);

    if (timeSinceLastShow >= _rewardedShowInterval) {
      _logger.debug('Rewarded frequency limit passed, allowing display');
      return true;
    }

    final remainingTime = _rewardedShowInterval - timeSinceLastShow;
    _blockedRewardedAttempts++;

    _logger.debug(
      'Rewarded frequency limit active, blocking display. '
      'Remaining time: ${remainingTime.inSeconds}s, '
      'Blocked attempts: $_blockedRewardedAttempts',
    );

    return false;
  }

  /// Registra a exibição de um anúncio interstitial
  void registerInterstitialShow() {
    _lastInterstitialShowTime = DateTime.now();
    _logger.debug('Interstitial show registered at $_lastInterstitialShowTime');
  }

  /// Registra a exibição de um anúncio premiado
  void registerRewardedShow() {
    _lastRewardedShowTime = DateTime.now();
    _logger.debug('Rewarded show registered at $_lastRewardedShowTime');
  }

  /// Obtém o tempo restante até poder exibir um interstitial
  Duration getInterstitialRemainingTime() {
    if (_lastInterstitialShowTime == null) return Duration.zero;

    final now = DateTime.now();
    final timeSinceLastShow = now.difference(_lastInterstitialShowTime!);
    final remainingTime = _interstitialShowInterval - timeSinceLastShow;

    return remainingTime.isNegative ? Duration.zero : remainingTime;
  }

  /// Obtém o tempo restante até poder exibir um premiado
  Duration getRewardedRemainingTime() {
    if (_lastRewardedShowTime == null) return Duration.zero;

    final now = DateTime.now();
    final timeSinceLastShow = now.difference(_lastRewardedShowTime!);
    final remainingTime = _rewardedShowInterval - timeSinceLastShow;

    return remainingTime.isNegative ? Duration.zero : remainingTime;
  }

  /// Reseta o estado do limitador
  void reset() {
    _lastInterstitialShowTime = null;
    _lastRewardedShowTime = null;
    _blockedInterstitialAttempts = 0;
    _blockedRewardedAttempts = 0;
    _logger.info('Interstitial frequency limiter reset');
  }

  /// Reseta apenas o estado do interstitial
  void resetInterstitial() {
    _lastInterstitialShowTime = null;
    _blockedInterstitialAttempts = 0;
    _logger.info('Interstitial frequency limiter reset for interstitial ads');
  }

  /// Reseta apenas o estado do premiado
  void resetRewarded() {
    _lastRewardedShowTime = null;
    _blockedRewardedAttempts = 0;
    _logger.info('Interstitial frequency limiter reset for rewarded ads');
  }

  /// Define o intervalo mínimo para anúncios interstitial
  void setInterstitialInterval(Duration duration) {
    _interstitialShowInterval = duration;
    _logger.info(
      'Interstitial show interval set to ${duration.inSeconds} seconds',
    );
  }

  /// Define o intervalo mínimo para anúncios premiado
  void setRewardedInterval(Duration duration) {
    _rewardedShowInterval = duration;
    _logger.info('Rewarded show interval set to ${duration.inSeconds} seconds');
  }

  /// Obtém estatísticas do limitador
  Map<String, dynamic> getStats() {
    final now = DateTime.now();

    return {
      'interstitial': {
        'lastShowTime': _lastInterstitialShowTime?.toIso8601String(),
        'canShow': canShowInterstitial(),
        'remainingTime': getInterstitialRemainingTime().inSeconds,
        'interval': _interstitialShowInterval.inSeconds,
        'blockedAttempts': _blockedInterstitialAttempts,
      },
      'rewarded': {
        'lastShowTime': _lastRewardedShowTime?.toIso8601String(),
        'canShow': canShowRewarded(),
        'remainingTime': getRewardedRemainingTime().inSeconds,
        'interval': _rewardedShowInterval.inSeconds,
        'blockedAttempts': _blockedRewardedAttempts,
      },
      'currentTime': now.toIso8601String(),
    };
  }

  /// Obtém um relatório detalhado para debugging
  String getDebugReport() {
    final stats = getStats();
    final buffer = StringBuffer();

    buffer.writeln('=== Interstitial Frequency Limiter Debug Report ===');
    buffer.writeln('Current Time: ${stats['currentTime']}');

    buffer.writeln('\n--- Interstitial Ads ---');
    buffer.writeln(
      'Last Show: ${stats['interstitial']['lastShowTime'] ?? 'Never'}',
    );
    buffer.writeln('Can Show: ${stats['interstitial']['canShow']}');
    buffer.writeln(
      'Remaining Time: ${stats['interstitial']['remainingTime']} seconds',
    );
    buffer.writeln(
      'Configured Interval: ${stats['interstitial']['interval']} seconds',
    );
    buffer.writeln(
      'Blocked Attempts: ${stats['interstitial']['blockedAttempts']}',
    );

    buffer.writeln('\n--- Rewarded Ads ---');
    buffer.writeln(
      'Last Show: ${stats['rewarded']['lastShowTime'] ?? 'Never'}',
    );
    buffer.writeln('Can Show: ${stats['rewarded']['canShow']}');
    buffer.writeln(
      'Remaining Time: ${stats['rewarded']['remainingTime']} seconds',
    );
    buffer.writeln(
      'Configured Interval: ${stats['rewarded']['interval']} seconds',
    );
    buffer.writeln('Blocked Attempts: ${stats['rewarded']['blockedAttempts']}');

    buffer.writeln('\n=== End Report ===');

    return buffer.toString();
  }

  /// Libera recursos
  void dispose() {
    reset();
    _logger.debug('InterstitialFrequencyLimiter disposed');
  }
}
