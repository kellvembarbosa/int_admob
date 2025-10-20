/// Enum que define os níveis de log para o sistema de logging
enum LogLevel {
  /// Logs detalhados para debugging (inclui todas as informações)
  debug(0),

  /// Logs informativos sobre eventos importantes
  info(1),

  /// Logs de alerta para problemas não críticos
  warning(2),

  /// Logs de erros que afetam a funcionalidade
  error(3),

  /// Desabilita todos os logs
  none(4);

  const LogLevel(this.value);

  /// Valor numérico do nível de log
  final int value;

  /// Verifica se este nível deve ser logado com base no nível configurado
  bool shouldLog(LogLevel configuredLevel) => value >= configuredLevel.value;

  /// Obtém a descrição do nível de log
  String get description {
    switch (this) {
      case LogLevel.debug:
        return 'DEBUG';
      case LogLevel.info:
        return 'INFO';
      case LogLevel.warning:
        return 'WARNING';
      case LogLevel.error:
        return 'ERROR';
      case LogLevel.none:
        return 'NONE';
    }
  }

  /// Obtém a cor para exibição no console (se suportado)
  String get colorCode {
    switch (this) {
      case LogLevel.debug:
        return '\x1B[36m'; // Ciano
      case LogLevel.info:
        return '\x1B[32m'; // Verde
      case LogLevel.warning:
        return '\x1B[33m'; // Amarelo
      case LogLevel.error:
        return '\x1B[31m'; // Vermelho
      case LogLevel.none:
        return '\x1B[0m'; // Reset
    }
  }

  @override
  String toString() => name;
}
