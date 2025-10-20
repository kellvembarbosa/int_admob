/// Classe que representa uma recompensa de anúncio premiado
class RewardItem {
  /// Quantidade de recompensa
  final int amount;

  /// Tipo da recompensa (ex: "coins", "gems", "lives")
  final String type;

  const RewardItem({required this.amount, required this.type});

  /// Cria um RewardItem a partir de um RewardedItem do Google Mobile Ads
  factory RewardItem.fromGoogleRewardedItem(dynamic rewardedItem) {
    return RewardItem(amount: rewardedItem.amount, type: rewardedItem.type);
  }

  /// Verifica se a recompensa é válida
  bool get isValid => amount > 0 && type.isNotEmpty;

  /// Obtém a descrição formatada da recompensa
  String get description => '$amount $type';

  /// Obtém uma descrição mais amigável
  String get friendlyDescription {
    if (amount == 1) {
      return '1 $type';
    }
    return '$amount ${type}s';
  }

  @override
  String toString() => 'RewardItem($amount $type)';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RewardItem && other.amount == amount && other.type == type;
  }

  @override
  int get hashCode => amount.hashCode ^ type.hashCode;
}
