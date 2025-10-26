import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart' as gma;
import '../core/ad_config.dart';
import '../core/ad_logger.dart';
import '../enums/ad_size.dart';
import '../enums/ad_status.dart';
import '../models/ad_callback.dart';
import '../models/ad_error.dart';
import '../models/ad_response.dart';
import '../models/ad_error.dart';

/// Serviço para gerenciamento de anúncios banner
class BannerService {
  static BannerService? _instance;
  static BannerService get instance => _instance ??= BannerService._internal();

  BannerService._internal();

  final AdLogger _logger = AdLogger.instance;

  /// Mapa de banners carregados por chave
  final Map<String, gma.BannerAd> _loadedBanners = {};

  /// Callbacks registrados por chave
  final Map<String, AdCallback> _callbacks = {};

  /// Carrega um banner
  Future<AdResponse<gma.BannerAd>> loadBanner({
    required String adUnitId,
    required AdSize adSize,
    AdCallback? callback,
    String? customKey,
  }) async {
    final key = customKey ?? '${adSize.name}_$adUnitId';

    try {
      _logger.logAdEvent('banner', 'load_start', {
        'adUnitId': adUnitId,
        'adSize': adSize.name,
        'key': key,
      });

      // Se já existe um banner para esta chave, retorna-o
      if (_loadedBanners.containsKey(key)) {
        final existingAd = _loadedBanners[key]!;
        _logger.logAdEvent('banner', 'loaded_from_cache', {'key': key});
        callback?.callOnAdLoaded();
        return AdResponse.success(existingAd);
      }

      // Registra callback
      if (callback != null) {
        _callbacks[key] = callback;
      }

      // Converte AdSize para o formato do Google Mobile Ads
      final gmaAdSize = _convertAdSize(adSize);

      // Cria o banner
      final bannerAd = gma.BannerAd(
        adUnitId: adUnitId,
        size: gmaAdSize,
        request: const gma.AdRequest(),
        listener: gma.BannerAdListener(
          onAdLoaded: (ad) {
            _logger.logAdEvent('banner', 'loaded', {'key': key});
            _loadedBanners[key] = ad as gma.BannerAd;
            _callbacks[key]?.callOnAdLoaded();
          },
          onAdFailedToLoad: (ad, error) {
            _logger.logAdEvent('banner', 'failed_to_load', {
              'key': key,
              'error': error.toString(),
            });

            final adError = AdError.fromLoadAdError(
              error,
              adType: AdType.banner,
            );
            _callbacks[key]?.callOnAdFailedToLoad(adError);
            _callbacks.remove(key);
          },
          onAdOpened: (ad) {
            _logger.logAdEvent('banner', 'opened', {'key': key});
            _callbacks[key]?.callOnAdOpened();
          },
          onAdClosed: (ad) {
            _logger.logAdEvent('banner', 'closed', {'key': key});
            _callbacks[key]?.callOnAdClosed();
          },
          onAdImpression: (ad) {
            _logger.logAdEvent('banner', 'impression', {'key': key});
            _callbacks[key]?.callOnAdImpression();
          },
        ),
      );

      // Carrega o banner
      await bannerAd.load();

      return AdResponse.success(bannerAd);
    } catch (e, stackTrace) {
      _logger.logException(
        'BannerService.loadBanner',
        e as Exception,
        stackTrace,
      );

      final adError = AdError.fromException(
        e as Exception,
        adType: AdType.banner,
        stackTrace: stackTrace,
      );

      _callbacks[key]?.callOnAdFailedToLoad(adError);
      _callbacks.remove(key);

      return AdResponse.failure(adError);
    }
  }

  /// Carrega um banner adaptativo
  Future<AdResponse<gma.BannerAd>> loadAdaptiveBanner({
    required String adUnitId,
    required BoxConstraints constraints,
    AdCallback? callback,
    String? customKey,
  }) async {
    final key =
        customKey ?? 'adaptive_${constraints.maxWidth.toInt()}_$adUnitId';

    try {
      _logger.logAdEvent('adaptive_banner', 'load_start', {
        'adUnitId': adUnitId,
        'maxWidth': constraints.maxWidth,
        'key': key,
      });

      // Se já existe um banner adaptativo para esta chave, retorna-o
      if (_loadedBanners.containsKey(key)) {
        final existingAd = _loadedBanners[key]!;
        _logger.logAdEvent('adaptive_banner', 'loaded_from_cache', {
          'key': key,
        });
        callback?.callOnAdLoaded();
        return AdResponse.success(existingAd);
      }

      // Registra callback
      if (callback != null) {
        _callbacks[key] = callback;
      }

      // Calcula o tamanho adaptativo
      final anchoredAdaptiveBannerAdSize = await gma
          .AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(
        constraints.maxWidth.truncate(),
      );

      if (anchoredAdaptiveBannerAdSize == null) {
        final adError = AdError(
          code: 'ADAPTIVE_SIZE_ERROR',
          message: 'Could not determine adaptive banner size',
          domain: 'int_admob',
          adType: AdType.banner,
        );

        _callbacks[key]?.callOnAdFailedToLoad(adError);
        _callbacks.remove(key);

        return AdResponse.failure(adError);
      }

      // Cria o banner adaptativo
      final bannerAd = gma.BannerAd(
        adUnitId: adUnitId,
        size: anchoredAdaptiveBannerAdSize,
        request: const gma.AdRequest(),
        listener: gma.BannerAdListener(
          onAdLoaded: (ad) {
            _logger.logAdEvent('adaptive_banner', 'loaded', {
              'key': key,
              'width': anchoredAdaptiveBannerAdSize.width,
              'height': anchoredAdaptiveBannerAdSize.height,
            });
            _loadedBanners[key] = ad as gma.BannerAd;
            _callbacks[key]?.callOnAdLoaded();
          },
          onAdFailedToLoad: (ad, error) {
            _logger.logAdEvent('adaptive_banner', 'failed_to_load', {
              'key': key,
              'error': error.toString(),
            });

            final adError = AdError.fromLoadAdError(
              error,
              adType: AdType.banner,
            );
            _callbacks[key]?.callOnAdFailedToLoad(adError);
            _callbacks.remove(key);
          },
          onAdOpened: (ad) {
            _logger.logAdEvent('adaptive_banner', 'opened', {'key': key});
            _callbacks[key]?.callOnAdOpened();
          },
          onAdClosed: (ad) {
            _logger.logAdEvent('adaptive_banner', 'closed', {'key': key});
            _callbacks[key]?.callOnAdClosed();
          },
          onAdImpression: (ad) {
            _logger.logAdEvent('adaptive_banner', 'impression', {'key': key});
            _callbacks[key]?.callOnAdImpression();
          },
        ),
      );

      // Carrega o banner
      await bannerAd.load();

      return AdResponse.success(bannerAd);
    } catch (e, stackTrace) {
      _logger.logException(
        'BannerService.loadAdaptiveBanner',
        e as Exception,
        stackTrace,
      );

      final adError = AdError.fromException(
        e as Exception,
        adType: AdType.banner,
        stackTrace: stackTrace,
      );

      _callbacks[key]?.callOnAdFailedToLoad(adError);
      _callbacks.remove(key);

      return AdResponse.failure(adError);
    }
  }

  /// Obtém um banner carregado
  gma.BannerAd? getBanner(String key) {
    return _loadedBanners[key];
  }

  /// Descarta um banner específico
  void disposeBanner(String key) {
    final banner = _loadedBanners.remove(key);
    if (banner != null) {
      banner.dispose();
      _logger.logAdEvent('banner', 'disposed', {'key': key});
    }
    _callbacks.remove(key);
  }

  /// Descarta todos os banners
  void disposeAllBanners() {
    for (final entry in _loadedBanners.entries) {
      entry.value.dispose();
      _logger.logAdEvent('banner', 'disposed', {'key': entry.key});
    }
    _loadedBanners.clear();
    _callbacks.clear();
    _logger.info('All banners disposed');
  }

  /// Verifica se um banner está carregado
  bool isBannerLoaded(String key) {
    return _loadedBanners.containsKey(key);
  }

  /// Obtém a lista de banners carregados
  List<String> getLoadedBannerKeys() {
    return _loadedBanners.keys.toList();
  }

  /// Obtém estatísticas do serviço
  Map<String, dynamic> getStats() {
    return {
      'loadedBanners': _loadedBanners.length,
      'registeredCallbacks': _callbacks.length,
      'bannerKeys': _loadedBanners.keys.toList(),
    };
  }

  /// Converte AdSize do package para AdSize do Google Mobile Ads
  gma.AdSize _convertAdSize(AdSize adSize) {
    switch (adSize) {
      case AdSize.banner:
        return gma.AdSize.banner;
      case AdSize.largeBanner:
        return gma.AdSize.largeBanner;
      case AdSize.mediumRectangle:
        return gma.AdSize.mediumRectangle;
      case AdSize.fullBanner:
        return gma.AdSize.fullBanner;
      case AdSize.leaderboard:
        return gma.AdSize.leaderboard;
      case AdSize.adaptive:
        throw ArgumentError('Use loadAdaptiveBanner() for adaptive banners');
    }
  }

  /// Libera recursos do serviço
  void dispose() {
    disposeAllBanners();
    _logger.debug('BannerService disposed');
  }
}
