/// Enum que representa o status de um anúncio em seu ciclo de vida
enum AdStatus {
  /// Anúncio não foi inicializado ainda
  uninitialized,

  /// Anúncio está sendo inicializado
  initializing,

  /// Anúncio está sendo carregado
  loading,

  /// Anúncio foi carregado e está pronto para exibição
  ready,

  /// Anúncio está sendo exibido atualmente
  showing,

  /// Falha no carregamento ou exibição do anúncio
  failed,

  /// Anúncio foi fechado pelo usuário
  dismissed;

  /// Verifica se o anúncio está em um estado ativo
  bool get isActive {
    switch (this) {
      case AdStatus.initializing:
      case AdStatus.loading:
      case AdStatus.ready:
      case AdStatus.showing:
        return true;
      case AdStatus.uninitialized:
      case AdStatus.failed:
      case AdStatus.dismissed:
        return false;
    }
  }

  /// Verifica se o anúncio pode ser exibido
  bool get canShow => this == AdStatus.ready;

  /// Verifica se o anúncio está em processo de carregamento
  bool get isLoading {
    switch (this) {
      case AdStatus.initializing:
      case AdStatus.loading:
        return true;
      case AdStatus.uninitialized:
      case AdStatus.ready:
      case AdStatus.showing:
      case AdStatus.failed:
      case AdStatus.dismissed:
        return false;
    }
  }

  /// Verifica se o anúncio está em estado finalizado
  bool get isFinal {
    switch (this) {
      case AdStatus.failed:
      case AdStatus.dismissed:
        return true;
      case AdStatus.uninitialized:
      case AdStatus.initializing:
      case AdStatus.loading:
      case AdStatus.ready:
      case AdStatus.showing:
        return false;
    }
  }

  /// Obtém a descrição do status
  String get description {
    switch (this) {
      case AdStatus.uninitialized:
        return 'Não inicializado';
      case AdStatus.initializing:
        return 'Inicializando';
      case AdStatus.loading:
        return 'Carregando';
      case AdStatus.ready:
        return 'Pronto';
      case AdStatus.showing:
        return 'Exibindo';
      case AdStatus.failed:
        return 'Falhou';
      case AdStatus.dismissed:
        return 'Fechado';
    }
  }

  @override
  String toString() => name;
}
