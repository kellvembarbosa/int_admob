import 'dart:async';
import 'ad_error.dart';
import 'reward_item.dart';

/// Classe que define os callbacks para eventos de anúncios
class AdCallback {
  /// Callback executado quando o anúncio é carregado com sucesso
  final void Function()? onAdLoaded;

  /// Callback executado quando ocorre falha no carregamento do anúncio
  final void Function(AdError error)? onAdFailedToLoad;

  /// Callback executado quando o anúncio é aberto
  final void Function()? onAdOpened;

  /// Callback executado quando o anúncio é fechado
  final void Function()? onAdClosed;

  /// Callback executado quando o anúncio é dispensado (dismissed)
  final void Function()? onAdDismissed;

  /// Callback executado quando o anúncio registra uma impressão
  final void Function()? onAdImpression;

  /// Callback executado quando o usuário recebe uma recompensa (anúncios premiado)
  final void Function(RewardItem reward)? onRewarded;

  /// Callback executado quando não há anúncio disponível (fallback)
  final void Function()? onFallback;

  const AdCallback({
    this.onAdLoaded,
    this.onAdFailedToLoad,
    this.onAdOpened,
    this.onAdClosed,
    this.onAdDismissed,
    this.onAdImpression,
    this.onRewarded,
    this.onFallback,
  });

  /// Cria um AdCallback apenas com callbacks de carregamento
  factory AdCallback.loading({
    void Function()? onAdLoaded,
    void Function(AdError error)? onAdFailedToLoad,
  }) {
    return AdCallback(
      onAdLoaded: onAdLoaded,
      onAdFailedToLoad: onAdFailedToLoad,
    );
  }

  /// Cria um AdCallback apenas com callbacks de exibição
  factory AdCallback.display({
    void Function()? onAdOpened,
    void Function()? onAdClosed,
    void Function()? onAdDismissed,
    void Function()? onAdImpression,
  }) {
    return AdCallback(
      onAdOpened: onAdOpened,
      onAdClosed: onAdClosed,
      onAdDismissed: onAdDismissed,
      onAdImpression: onAdImpression,
    );
  }

  /// Cria um AdCallback para anúncios premiado
  factory AdCallback.rewarded({
    void Function(RewardItem reward)? onRewarded,
    void Function()? onAdDismissed,
    void Function(AdError error)? onAdFailedToLoad,
  }) {
    return AdCallback(
      onRewarded: onRewarded,
      onAdDismissed: onAdDismissed,
      onAdFailedToLoad: onAdFailedToLoad,
    );
  }

  /// Cria um AdCallback para fallback
  factory AdCallback.fallback({
    void Function()? onFallback,
    void Function(AdError error)? onAdFailedToLoad,
  }) {
    return AdCallback(
      onFallback: onFallback,
      onAdFailedToLoad: onAdFailedToLoad,
    );
  }

  /// Verifica se tem algum callback configurado
  bool get hasAnyCallback =>
      onAdLoaded != null ||
      onAdFailedToLoad != null ||
      onAdOpened != null ||
      onAdClosed != null ||
      onAdDismissed != null ||
      onAdImpression != null ||
      onRewarded != null ||
      onFallback != null;

  /// Verifica se tem callbacks de carregamento
  bool get hasLoadingCallbacks =>
      onAdLoaded != null || onAdFailedToLoad != null;

  /// Verifica se tem callbacks de exibição
  bool get hasDisplayCallbacks =>
      onAdOpened != null ||
      onAdClosed != null ||
      onAdDismissed != null ||
      onAdImpression != null;

  /// Verifica se tem callbacks de recompensa
  bool get hasRewardCallbacks => onRewarded != null;

  /// Verifica se tem callbacks de fallback
  bool get hasFallbackCallbacks => onFallback != null;

  /// Executa o callback de carregamento bem-sucedido
  void callOnAdLoaded() {
    onAdLoaded?.call();
  }

  /// Executa o callback de falha no carregamento
  void callOnAdFailedToLoad(AdError error) {
    onAdFailedToLoad?.call(error);
  }

  /// Executa o callback de abertura do anúncio
  void callOnAdOpened() {
    onAdOpened?.call();
  }

  /// Executa o callback de fechamento do anúncio
  void callOnAdClosed() {
    onAdClosed?.call();
  }

  /// Executa o callback de dispensa do anúncio
  void callOnAdDismissed() {
    onAdDismissed?.call();
  }

  /// Executa o callback de impressão do anúncio
  void callOnAdImpression() {
    onAdImpression?.call();
  }

  /// Executa o callback de recompensa
  void callOnRewarded(RewardItem reward) {
    onRewarded?.call(reward);
  }

  /// Executa o callback de fallback
  void callOnFallback() {
    onFallback?.call();
  }

  /// Cria uma cópia deste AdCallback com alguns callbacks substituídos
  AdCallback copyWith({
    void Function()? onAdLoaded,
    void Function(AdError error)? onAdFailedToLoad,
    void Function()? onAdOpened,
    void Function()? onAdClosed,
    void Function()? onAdDismissed,
    void Function()? onAdImpression,
    void Function(RewardItem reward)? onRewarded,
    void Function()? onFallback,
  }) {
    return AdCallback(
      onAdLoaded: onAdLoaded ?? this.onAdLoaded,
      onAdFailedToLoad: onAdFailedToLoad ?? this.onAdFailedToLoad,
      onAdOpened: onAdOpened ?? this.onAdOpened,
      onAdClosed: onAdClosed ?? this.onAdClosed,
      onAdDismissed: onAdDismissed ?? this.onAdDismissed,
      onAdImpression: onAdImpression ?? this.onAdImpression,
      onRewarded: onRewarded ?? this.onRewarded,
      onFallback: onFallback ?? this.onFallback,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AdCallback &&
        other.onAdLoaded == onAdLoaded &&
        other.onAdFailedToLoad == onAdFailedToLoad &&
        other.onAdOpened == onAdOpened &&
        other.onAdClosed == onAdClosed &&
        other.onAdDismissed == onAdDismissed &&
        other.onAdImpression == onAdImpression &&
        other.onRewarded == onRewarded &&
        other.onFallback == onFallback;
  }

  @override
  int get hashCode {
    return onAdLoaded.hashCode ^
        onAdFailedToLoad.hashCode ^
        onAdOpened.hashCode ^
        onAdClosed.hashCode ^
        onAdDismissed.hashCode ^
        onAdImpression.hashCode ^
        onRewarded.hashCode ^
        onFallback.hashCode;
  }
}
