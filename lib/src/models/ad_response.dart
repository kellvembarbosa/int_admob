import 'ad_error.dart';

/// Classe que representa a resposta de uma operação com anúncios
class AdResponse<T> {
  /// Indica se a operação foi bem-sucedida
  final bool success;

  /// O anúncio carregado (se sucesso)
  final T? ad;

  /// Erro ocorrido (se falha)
  final AdError? error;

  /// Timestamp de quando a resposta foi criada
  final DateTime timestamp;

  const AdResponse._({
    required this.success,
    this.ad,
    this.error,
    required this.timestamp,
  });

  /// Cria uma resposta de sucesso
  factory AdResponse.success(T ad) {
    return AdResponse._(success: true, ad: ad, timestamp: DateTime.now());
  }

  /// Cria uma resposta de falha
  factory AdResponse.failure(AdError error) {
    return AdResponse._(
      success: false,
      error: error,
      timestamp: DateTime.now(),
    );
  }

  /// Verifica se a resposta foi bem-sucedida
  bool get isSuccess => success;

  /// Verifica se a resposta foi uma falha
  bool get isFailure => !success;

  /// Obtém o anúncio se sucesso, null caso contrário
  T? get data => ad;

  /// Obtém o erro se falha, null caso contrário
  AdError? get errorData => error;

  /// Mapeia a resposta para outro tipo
  AdResponse<R> map<R>(R Function(T ad) mapper) {
    if (isSuccess && ad != null) {
      try {
        return AdResponse.success(mapper(ad as T));
      } catch (e, stackTrace) {
        return AdResponse.failure(
          AdError.fromException(e as Exception, stackTrace: stackTrace),
        );
      }
    }
    return AdResponse.failure(error!);
  }

  /// Executa uma ação se sucesso
  AdResponse<T> onSuccess(void Function(T ad) action) {
    if (isSuccess && ad != null) {
      try {
        action(ad as T);
      } catch (e, stackTrace) {
        return AdResponse.failure(
          AdError.fromException(e as Exception, stackTrace: stackTrace),
        );
      }
    }
    return this;
  }

  /// Executa uma ação se falha
  AdResponse<T> onFailure(void Function(AdError error) action) {
    if (isFailure && error != null) {
      action(error!);
    }
    return this;
  }

  /// Obtém o valor ou um valor padrão
  T getOrElse(T defaultValue) {
    return isSuccess && ad != null ? ad as T : defaultValue;
  }

  /// Obtém o valor ou executa uma função
  T getOrElseFn(T Function() defaultValueFn) {
    return isSuccess && ad != null ? ad as T : defaultValueFn();
  }

  /// Obtém a descrição formatada da resposta
  String get description {
    final buffer = StringBuffer();
    buffer.writeln('AdResponse:');
    buffer.writeln('  Success: $success');
    buffer.writeln('  Timestamp: $timestamp');

    if (isSuccess) {
      buffer.writeln('  Ad Type: ${ad.runtimeType}');
    } else {
      buffer.writeln('  Error: ${error?.description}');
    }

    return buffer.toString();
  }

  @override
  String toString() {
    return isSuccess ? 'AdResponse.success($ad)' : 'AdResponse.failure($error)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AdResponse<T> &&
        other.success == success &&
        other.ad == ad &&
        other.error == error;
  }

  @override
  int get hashCode {
    return success.hashCode ^ ad.hashCode ^ error.hashCode;
  }
}
