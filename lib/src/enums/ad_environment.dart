/// Enum que define os ambientes de execução dos anúncios
enum AdEnvironment {
  /// Ambiente de teste (usa IDs de teste do AdMob)
  test,

  /// Ambiente de produção (usa IDs reais)
  production;

  /// Verifica se está em ambiente de teste
  bool get isTest => this == AdEnvironment.test;

  /// Verifica se está em ambiente de produção
  bool get isProduction => this == AdEnvironment.production;

  /// Obtém a descrição do ambiente
  String get description {
    switch (this) {
      case AdEnvironment.test:
        return 'Teste';
      case AdEnvironment.production:
        return 'Produção';
    }
  }

  @override
  String toString() => name;
}
