class NegotiationDecision {
  const NegotiationDecision(this.status, this.amount, this.reason);
  final String status;
  final double amount;
  final String reason;
}

class SmartNegotiationEngine {
  static NegotiationDecision evaluate({
    required double listPrice,
    required double costBasis,
    required double offer,
    int quantity = 1,
    bool returningCustomer = false,
  }) {
    if (listPrice <= 0 || costBasis < 0 || offer <= 0 || quantity < 1 || costBasis > listPrice) {
      throw ArgumentError('Valores comerciais inválidos.');
    }
    final minimum = costBasis *
        (returningCustomer ? 1.05 : 1.10) *
        (quantity >= 5 ? .97 : 1.0);
    if (offer >= minimum) return NegotiationDecision('accepted', offer, 'Oferta dentro do limite comercial.');
    return NegotiationDecision('counter', minimum.clamp(0, listPrice).toDouble(), 'Contraproposta baseada em custo e quantidade.');
  }
}

class ProductTechnicalProfile {
  const ProductTechnicalProfile({required this.materials, required this.weightGrams, required this.durabilityScore, required this.price});
  final String materials;
  final double weightGrams;
  final double durabilityScore;
  final double price;
  double get valueIndex => price <= 0 || durabilityScore < 0 ? 0 : durabilityScore / price * 100;
}

class PriceCapsule {
  const PriceCapsule({required this.productId, required this.referencePrice, required this.targetPrice, required this.createdAt, this.triggerAt});
  final String productId;
  final double referencePrice;
  final double targetPrice;
  final DateTime createdAt;
  final DateTime? triggerAt;
  bool isTriggered(double currentPrice, DateTime now) => currentPrice <= targetPrice || (triggerAt != null && !now.isBefore(triggerAt!));
}
