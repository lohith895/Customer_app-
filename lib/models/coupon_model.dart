class CouponOffer {
  final String id;
  final String businessId;
  final String storeName;
  final String businessType;
  final String eyebrow;
  final String value;
  final String subtitle;
  final String? code;
  final int rank;
  final Map<String, dynamic>? rawBusiness;

  CouponOffer({
    required this.id,
    required this.businessId,
    required this.storeName,
    required this.businessType,
    required this.eyebrow,
    required this.value,
    required this.subtitle,
    this.code,
    required this.rank,
    this.rawBusiness,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'businessId': businessId,
      'storeName': storeName,
      'businessType': businessType,
      'eyebrow': eyebrow,
      'value': value,
      'subtitle': subtitle,
      'code': code,
      'rank': rank,
    };
  }
}
