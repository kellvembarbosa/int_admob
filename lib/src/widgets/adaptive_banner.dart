import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart' as gma;
import '../core/ad_logger.dart';
import '../core/ad_manager.dart';
import '../enums/ad_unit_type.dart';
import '../models/ad_callback.dart';
import '../models/ad_error.dart';
import '../services/banner_service.dart';

/// Widget para exibir anúncios banner adaptativos
class AdaptiveBanner extends StatefulWidget {
  /// Largura máxima do banner
  final double maxWidth;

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

  /// Altura máxima do banner (opcional)
  final double? maxHeight;

  /// Altura mínima do banner (opcional)
  final double? minHeight;

  /// Proporção do banner (largura/altura) para fallback
  final double fallbackAspectRatio;

  /// Chave customizada para o banner (usada para cache)
  final String? customKey;

  const AdaptiveBanner({
    Key? key,
    this.maxWidth = double.infinity,
    this.adUnitId,
    this.fallbackWidget,
    this.onFallback,
    this.onAdFailedToLoad,
    this.onAdLoaded,
    this.keepAlive = true,
    this.margin,
    this.decoration,
    this.maxHeight,
    this.minHeight,
    this.fallbackAspectRatio = 6.5, // Proporção típica de banner
    this.customKey,
  }) : super(key: key);

  @override
  State<AdaptiveBanner> createState() => _AdaptiveBannerState();
}

class _AdaptiveBannerState extends State<AdaptiveBanner>
    with AutomaticKeepAliveClientMixin {
  final AdLogger _logger = AdLogger.instance;
  final BannerService _bannerService = BannerService.instance;

  gma.BannerAd? _bannerAd;
  bool _isLoading = true;
  bool _hasError = false;
  AdError? _lastError;
  String? _adUnitId;
  double? _bannerHeight;
  String? _bannerKey;

  @override
  bool get wantKeepAlive => widget.keepAlive;

  @override
  void initState() {
    super.initState();
    _initializeAd();
  }

  @override
  void didUpdateWidget(AdaptiveBanner oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Recarrega se as propriedades importantes mudaram
    if (oldWidget.adUnitId != widget.adUnitId ||
        oldWidget.maxWidth != widget.maxWidth ||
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
      _bannerHeight = null;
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

      // Cria uma chave única para este banner
      _bannerKey =
          widget.customKey ?? 'adaptive_${widget.maxWidth.toInt()}_$_adUnitId';

      // Determina as restrições de layout
      final maxWidth =
          widget.maxWidth == double.infinity
              ? MediaQuery.of(context).size.width
              : widget.maxWidth;

      // Carrega o banner adaptativo
      final response = await _bannerService.loadAdaptiveBanner(
        adUnitId: _adUnitId!,
        constraints: BoxConstraints(
          maxWidth: maxWidth,
          maxHeight: widget.maxHeight ?? double.infinity,
          minHeight: widget.minHeight ?? 0,
        ),
        customKey: _bannerKey,
        callback: AdCallback(
          onAdLoaded: () {
            if (mounted) {
              // Obtém o banner carregado para extrair suas dimensões
              final loadedBanner = _bannerService.getBanner(_bannerKey!);
              if (loadedBanner != null) {
                _bannerAd = loadedBanner;
                _bannerHeight = loadedBanner.size.height.toDouble();
              }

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
        _bannerHeight = response.ad?.size.height.toDouble();
      } else if (response.error != null) {
        _showError(response.error!);
      }
    } catch (e, stackTrace) {
      _logger.logException(
        'AdaptiveBanner._initializeAd',
        e as Exception,
        stackTrace,
      );
      _showError(
        AdError.fromException(
          e as Exception,
          adType: AdType.banner,
          stackTrace: stackTrace,
        ),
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
    if (_bannerKey != null) {
      _bannerService.disposeBanner(_bannerKey!);
    }
    _bannerAd = null;
  }

  /// Calcula a altura do fallback
  double _getFallbackHeight() {
    final width =
        widget.maxWidth == double.infinity
            ? MediaQuery.of(context).size.width
            : widget.maxWidth;

    return width / widget.fallbackAspectRatio;
  }

  /// Constrói o widget de fallback
  Widget _buildFallback() {
    if (widget.fallbackWidget != null) {
      return widget.fallbackWidget!;
    }

    // Fallback padrão com proporção adequada
    final height = _bannerHeight ?? _getFallbackHeight();

    return Container(
      height: height,
      alignment: Alignment.center,
      child: const Text(
        'Ad Space',
        style: TextStyle(color: Colors.grey, fontSize: 12),
      ),
    );
  }

  /// Constrói o widget de loading
  Widget _buildLoading() {
    final height = _bannerHeight ?? _getFallbackHeight();

    return Container(
      height: height,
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
    final height = _bannerHeight ?? _getFallbackHeight();

    return Container(
      height: height,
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
          width: widget.maxWidth == double.infinity ? null : widget.maxWidth,
          height: _bannerHeight,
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
