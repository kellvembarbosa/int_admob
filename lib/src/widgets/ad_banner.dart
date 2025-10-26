import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart' as gma;
import '../core/ad_logger.dart';
import '../core/ad_manager.dart';
import '../enums/ad_size.dart';
import '../enums/ad_status.dart';
import '../enums/ad_unit_type.dart';
import '../models/ad_callback.dart';
import '../models/ad_error.dart';
import '../services/banner_service.dart';

/// Widget para exibir anúncios banner
class AdBanner extends StatefulWidget {
  /// Tamanho do banner
  final AdSize adSize;

  /// ID do anúncio (opcional, usa do AdConfig se não fornecido)
  final String? adUnitId;

  /// Widget a ser exibido quando o banner não puder ser carregado
  final Widget? fallbackWidget;

  /// Callback executado quando o fallback é exibido
  final VoidCallback? onFallback;

  /// Callback executado quando o anúncio falha ao carregar
  final Function(AdError error)? onAdFailedToLoad;

  /// Callback executado quando o anúncio é carregado com sucesso
  final VoidCallback? onAdLoaded;

  /// Mantém o banner vivo mesmo quando não está visível
  final bool keepAlive;

  /// Margem ao redor do banner
  final EdgeInsets? margin;

  /// Decoração para o container do banner
  final Decoration? decoration;

  /// Chave customizada para o banner (usada para cache)
  final String? customKey;

  const AdBanner({
    Key? key,
    required this.adSize,
    this.adUnitId,
    this.fallbackWidget,
    this.onFallback,
    this.onAdFailedToLoad,
    this.onAdLoaded,
    this.keepAlive = true,
    this.margin,
    this.decoration,
    this.customKey,
  }) : super(key: key);

  @override
  State<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends State<AdBanner>
    with AutomaticKeepAliveClientMixin {
  final AdLogger _logger = AdLogger.instance;
  final BannerService _bannerService = BannerService.instance;

  gma.BannerAd? _bannerAd;
  bool _isLoading = true;
  bool _hasError = false;
  AdError? _lastError;
  String? _adUnitId;

  @override
  bool get wantKeepAlive => widget.keepAlive;

  @override
  void initState() {
    super.initState();
    _initializeAd();
  }

  @override
  void didUpdateWidget(AdBanner oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Recarrega se o ID do anúncio ou tamanho mudou
    if (oldWidget.adUnitId != widget.adUnitId ||
        oldWidget.adSize != widget.adSize ||
        oldWidget.customKey != widget.customKey) {
      _disposeAd();
      _initializeAd();
    }
  }

  @override
  void dispose() {
    _disposeAd();
    super.dispose();
  }

  /// Inicializa o anúncio
  Future<void> _initializeAd() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _hasError = false;
      _lastError = null;
    });

    try {
      // Obtém o ID do anúncio
      _adUnitId = widget.adUnitId;
      if (_adUnitId == null) {
        try {
          _adUnitId = AdManager.instance.config.getAdUnitIdByType(
            AdUnitType.banner,
          );
        } catch (e) {
          _logger.warning('AdManager not initialized, using fallback');
          _adUnitId = '';
        }
      }

      if (_adUnitId == null || _adUnitId!.isEmpty) {
        _showError(
          AdError(
            code: 'NO_AD_UNIT_ID',
            message: 'No ad unit ID provided',
            domain: 'int_admob',
          ),
        );
        return;
      }

      // Carrega o banner
      final response = await _bannerService.loadBanner(
        adUnitId: _adUnitId!,
        adSize: widget.adSize,
        customKey: widget.customKey,
        callback: AdCallback(
          onAdLoaded: () {
            if (mounted) {
              setState(() {
                _isLoading = false;
                _hasError = false;
              });
              widget.onAdLoaded?.call();
            }
          },
          onAdFailedToLoad: (error) {
            if (mounted) {
              _showError(error);
            }
          },
        ),
      );

      if (response.isSuccess && response.ad != null) {
        _bannerAd = response.ad;
      } else if (response.error != null) {
        _showError(response.error!);
      }
    } catch (e, stackTrace) {
      _logger.logException(
        'AdBanner._initializeAd',
        e as Exception,
        stackTrace,
      );
      _showError(
        AdError.fromException(e, adType: AdType.banner, stackTrace: stackTrace),
      );
    }
  }

  /// Mostra erro e exibe fallback
  void _showError(AdError error) {
    if (mounted) {
      setState(() {
        _isLoading = false;
        _hasError = true;
        _lastError = error;
      });

      widget.onAdFailedToLoad?.call(error);
      widget.onFallback?.call();
    }
  }

  /// Descarta o anúncio
  void _disposeAd() {
    if (_bannerAd != null) {
      _bannerAd?.dispose();
      _bannerAd = null;
    }
  }

  /// Constrói o widget de fallback
  Widget _buildFallback() {
    if (widget.fallbackWidget != null) {
      return widget.fallbackWidget!;
    }

    // Fallback padrão
    return Container(
      height: widget.adSize.height?.toDouble() ?? 50,
      alignment: Alignment.center,
      child: const Text(
        'Ad Space',
        style: TextStyle(color: Colors.grey, fontSize: 12),
      ),
    );
  }

  /// Constrói o widget de loading
  Widget _buildLoading() {
    return Container(
      height: widget.adSize.height?.toDouble() ?? 50,
      alignment: Alignment.center,
      child: const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    );
  }

  /// Constrói o widget de erro
  Widget _buildError() {
    return Container(
      height: widget.adSize.height?.toDouble() ?? 50,
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, color: Colors.grey, size: 16),
          const SizedBox(height: 4),
          Text(
            'Ad unavailable',
            style: TextStyle(color: Colors.grey, fontSize: 10),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    // Se houve erro, mostra fallback
    if (_hasError) {
      return Container(
        margin: widget.margin,
        decoration: widget.decoration,
        child: _buildFallback(),
      );
    }

    // Se está carregando, mostra loading
    if (_isLoading) {
      return Container(
        margin: widget.margin,
        decoration: widget.decoration,
        child: _buildLoading(),
      );
    }

    // Se o banner está disponível, mostra-o
    if (_bannerAd != null) {
      return Container(
        margin: widget.margin,
        decoration: widget.decoration,
        child: SizedBox(
          width: widget.adSize.width?.toDouble(),
          height: widget.adSize.height?.toDouble(),
          child: gma.AdWidget(ad: _bannerAd!),
        ),
      );
    }

    // Caso contrário, mostra fallback
    return Container(
      margin: widget.margin,
      decoration: widget.decoration,
      child: _buildFallback(),
    );
  }
}
