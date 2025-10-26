import 'dart:async';
import 'package:google_mobile_ads/google_mobile_ads.dart' as gma;
import '../core/ad_config.dart';
import '../core/ad_logger.dart';
import '../enums/ad_status.dart';
import '../models/ad_callback.dart';
import '../models/ad_error.dart';
import '../models/ad_response.dart';
import '../models/reward_item.dart';

/// Serviço para gerenciamento de anúncios premiado (rewarded interstitial)
class RewardedService {
  static RewardedService? _instance;
  static RewardedService get instance =>
      _instance ??= RewardedService._internal();

  RewardedService._internal();

  final AdLogger _logger = AdLogger.instance;

  /// Anúncio premiado carregado
  gma.RewardedInterstitialAd? _rewardedAd;

  /// Callbacks registrados
  AdCallback? _callback;

  /// Indica se o anúncio está sendo exibido
  bool _isShowing = false;

  /// Carrega um anúncio premiado
  Future<AdResponse<gma.RewardedInterstitialAd>> loadRewardedAd({
    required String adUnitId,
    AdCallback? callback,
  }) async {
    try {
      _logger.logAdEvent('rewarded', 'load_start', {'adUnitId': adUnitId});

      // Se já existe um anúncio carregado, descarta-o
      if (_rewardedAd != null) {
        _rewardedAd?.dispose();
        _rewardedAd = null;
      }

      // Registra callback
      _callback = callback;

      // Carrega o anúncio premiado
      final completer = Completer<AdResponse<gma.RewardedInterstitialAd>>();

      await gma.RewardedInterstitialAd.load(
        adUnitId: adUnitId,
        request: const gma.AdRequest(),
        rewardedInterstitialAdLoadCallback:
            gma.RewardedInterstitialAdLoadCallback(
              onAdLoaded: (gma.RewardedInterstitialAd ad) {
                _logger.logAdEvent('rewarded', 'loaded');
                _rewardedAd = ad;
                _callback?.callOnAdLoaded();
                completer.complete(AdResponse.success(ad));
              },
              onAdFailedToLoad: (gma.LoadAdError error) {
                _logger.logAdEvent('rewarded', 'failed_to_load', {
                  'error': error.toString(),
                });

                final adError = AdError.fromLoadAdError(
                  error,
                  adType: AdType.rewardedInterstitial,
                );
                _callback?.callOnAdFailedToLoad(adError);
                _callback = null;
                completer.complete(AdResponse.failure(adError));
              },
            ),
      );

      return await completer.future;
    } catch (e, stackTrace) {
      _logger.logException(
        'RewardedService.loadRewardedAd',
        e is Exception ? e as Exception : Exception(e.toString()),
        stackTrace,
      );

      final adError = AdError.fromException(
        e is Exception ? e as Exception : Exception(e.toString()),
        adType: AdType.rewardedInterstitial,
        stackTrace: stackTrace,
      );

      _callback?.callOnAdFailedToLoad(adError);
      _callback = null;

      return AdResponse.failure(adError);
    }
  }

  /// Exibe o anúncio premiado
  Future<bool> showRewardedAd({AdCallback? callback}) async {
    try {
      if (_rewardedAd == null) {
        _logger.warning('No rewarded ad loaded');
        callback?.callOnFallback();
        return false;
      }

      if (_isShowing) {
        _logger.warning('Rewarded ad is already showing');
        callback?.callOnFallback();
        return false;
      }

      // Atualiza callback se fornecido
      if (callback != null) {
        _callback = callback;
      }

      _logger.logAdEvent('rewarded', 'show_start');

      await _rewardedAd!.show(
        onUserEarnedReward: (gma.AdWithoutView ad, gma.RewardItem reward) {
          _logger.logAdEvent('rewarded', 'reward_earned', {
            'amount': reward.amount,
            'type': reward.type,
          });

          final rewardItem = RewardItem(
            amount: reward.amount.toInt(),
            type: reward.type,
          );

          _callback?.callOnRewarded(rewardItem);
        },
      );

      return true;
    } catch (e, stackTrace) {
      _logger.logException(
        'RewardedService.showRewardedAd',
        e is Exception ? e as Exception : Exception(e.toString()),
        stackTrace,
      );

      final adError = AdError.fromException(
        e is Exception ? e as Exception : Exception(e.toString()),
        adType: AdType.rewardedInterstitial,
        stackTrace: stackTrace,
      );

      _callback?.callOnAdFailedToLoad(adError);
      _callback = null;

      return false;
    }
  }

  /// Configura os callbacks de tela cheia para o anúncio
  void _setFullScreenContentCallback() {
    if (_rewardedAd == null) return;

    _rewardedAd!.fullScreenContentCallback = gma.FullScreenContentCallback(
      onAdShowedFullScreenContent: (gma.RewardedInterstitialAd ad) {
        _logger.logAdEvent('rewarded', 'opened');
        _isShowing = true;
        _callback?.callOnAdOpened();
      },
      onAdDismissedFullScreenContent: (gma.RewardedInterstitialAd ad) {
        _logger.logAdEvent('rewarded', 'closed');
        _isShowing = false;
        _callback?.callOnAdClosed();
        _callback?.callOnAdDismissed();
        _callback = null;

        // Descarta o anúncio após fechamento
        ad.dispose();
        _rewardedAd = null;
      },
      onAdImpression: (gma.RewardedInterstitialAd ad) {
        _logger.logAdEvent('rewarded', 'impression');
        _callback?.callOnAdImpression();
      },
    );
  }

  /// Verifica se há um anúncio premiado carregado e pronto para exibição
  bool get isReady {
    if (_rewardedAd == null) return false;
    _setFullScreenContentCallback();
    return true;
  }

  /// Verifica se um anúncio está sendo exibido
  bool get isShowing => _isShowing;

  /// Descarta o anúncio premiado
  void dispose() {
    if (_rewardedAd != null) {
      _rewardedAd!.dispose();
      _rewardedAd = null;
      _logger.logAdEvent('rewarded', 'disposed');
    }
    _callback = null;
    _isShowing = false;
    _logger.debug('RewardedService disposed');
  }

  /// Obtém estatísticas do serviço
  Map<String, dynamic> getStats() {
    return {
      'isReady': isReady,
      'isShowing': isShowing,
      'hasAd': _rewardedAd != null,
      'hasCallback': _callback != null,
    };
  }

  /// Força o descarte do anúncio atual
  void forceDispose() {
    if (_rewardedAd != null) {
      _rewardedAd!.dispose();
      _rewardedAd = null;
      _logger.logAdEvent('rewarded', 'force_disposed');
    }
    _isShowing = false;
    _callback = null;
  }

  /// Limpa callbacks sem descartar o anúncio
  void clearCallbacks() {
    _callback = null;
    _logger.debug('Rewarded callbacks cleared');
  }

  /// Recarrega o anúncio atual (se existir)
  Future<AdResponse<gma.RewardedInterstitialAd>?> reload({
    String? adUnitId,
    AdCallback? callback,
  }) async {
    if (_rewardedAd != null && adUnitId != null) {
      final currentAdUnitId = adUnitId;
      dispose();
      return await loadRewardedAd(
        adUnitId: currentAdUnitId,
        callback: callback,
      );
    }
    return null;
  }

  /// Verifica se o anúncio suporta recompensa
  bool get supportsReward => _rewardedAd != null;

  /// Obtém informações sobre a recompensa esperada
  Map<String, dynamic>? getRewardInfo() {
    if (_rewardedAd == null) return null;

    // O Google Mobile Ads não fornece informações sobre a recompensa antes da exibição
    // Retornamos informações genéricas
    return {
      'type': 'unknown',
      'amount': 'unknown',
      'message': 'Reward information available only after ad display',
    };
  }
}
