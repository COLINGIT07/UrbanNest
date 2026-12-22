enum VoucherType {
  percentage,
  fixed,
  freeShipping,
  service,
}

class VoucherModel {
  static const List<String> tierRewardCodes = [
    'SEEKER10', 'BDAYFREE', 'EXPLORER20', 'BDAY50', 'SHIPFREE',
    'PIONEER50', 'BDAYCOLLECTION', 'PIONEERSHIP', 'MASTER80',
    'MASTERFREE', 'MASTER100',
  ];

  static bool isTierRewardCode(String code) => tierRewardCodes.contains(code.toUpperCase());

  static int requiredPurchasedItems(String code) {
    final normalized = code.toUpperCase();
    if (['MASTER80', 'MASTERFREE', 'MASTER100'].contains(normalized)) return 30;
    if (['PIONEER50', 'BDAYCOLLECTION', 'PIONEERSHIP'].contains(normalized)) return 15;
    if (['EXPLORER20', 'BDAY50', 'SHIPFREE'].contains(normalized)) return 5;
    return 0;
  }

  static List<Map<String, dynamic>> withBuiltInOffers(List<Map<String, dynamic>> databaseOffers) {
    final offers = databaseOffers.isNotEmpty
        ? List<Map<String, dynamic>>.from(databaseOffers)
        : <Map<String, dynamic>>[
            {'code': 'WELCOME10', 'discount_type': 'fixed', 'discount_value': 10.0, 'min_spend': 100.0},
            {'code': 'NESTMEMBER', 'discount_type': 'fixed', 'discount_value': 30.0, 'min_spend': 200.0},
            {'code': 'FREESHIP', 'discount_type': 'free_shipping', 'discount_value': 50.0, 'min_spend': 150.0},
          ];
    const rewards = <Map<String, dynamic>>[
      {'code': 'SEEKER10', 'discount_type': 'fixed', 'discount_value': 10.0, 'min_spend': 0.0},
      {'code': 'BDAYFREE', 'discount_type': 'fixed', 'discount_value': 15.0, 'min_spend': 0.0},
      {'code': 'EXPLORER20', 'discount_type': 'percentage', 'discount_value': 20.0, 'min_spend': 0.0},
      {'code': 'BDAY50', 'discount_type': 'fixed', 'discount_value': 50.0, 'min_spend': 0.0},
      {'code': 'SHIPFREE', 'discount_type': 'free_shipping', 'discount_value': 50.0, 'min_spend': 0.0},
      {'code': 'PIONEER50', 'discount_type': 'percentage', 'discount_value': 50.0, 'min_spend': 0.0},
      {'code': 'BDAYCOLLECTION', 'discount_type': 'fixed', 'discount_value': 80.0, 'min_spend': 0.0},
      {'code': 'PIONEERSHIP', 'discount_type': 'free_shipping', 'discount_value': 50.0, 'min_spend': 0.0},
      {'code': 'MASTER80', 'discount_type': 'percentage', 'discount_value': 80.0, 'min_spend': 0.0},
      {'code': 'MASTERFREE', 'discount_type': 'percentage', 'discount_value': 100.0, 'min_spend': 0.0},
      {'code': 'MASTER100', 'discount_type': 'fixed', 'discount_value': 100.0, 'min_spend': 0.0},
    ];
    for (final reward in rewards) {
      if (!offers.any((offer) => offer['code'] == reward['code'])) {
        offers.add(Map<String, dynamic>.from(reward));
      }
    }
    return offers;
  }

  final int? id;
  final String code;
  final VoucherType discountType;
  final double discountValue; // numeric e.g. 50.0 for RM50, 10.0 for 10%
  final double minSpend;      // numeric e.g. 100.0 for RM100
  final bool isActive;
  final String? description;

  VoucherModel({
    this.id,
    required this.code,
    required this.discountType,
    required this.discountValue,
    required this.minSpend,
    this.isActive = true,
    this.description,
  });

  /// Parse from raw map (handles Supabase DB strings, numbers, legacy formats)
  factory VoucherModel.fromMap(Map<String, dynamic> map) {
    final rawCode = map['code']?.toString().trim().toUpperCase() ?? '';

    // Determine type
    final rawType = map['discount_type']?.toString().trim().toLowerCase() ?? '';
    VoucherType type;
    if (rawCode == 'PIONEERSHIP' || rawType.contains('installation') || rawType.contains('service')) {
      type = VoucherType.service;
    } else if (rawType.contains('shipping') || rawType.contains('delivery') || rawType == 'free_shipping') {
      type = VoucherType.freeShipping;
    } else if (rawType.contains('%') || rawType.contains('percent') || rawType == 'percentage') {
      type = VoucherType.percentage;
    } else {
      type = VoucherType.fixed;
    }

    // Determine discount value
    double val = 0.0;
    if (map['value'] != null) {
      final valueStr = map['value'].toString();
      val = double.tryParse(valueStr.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0.0;
    }
    if (val == 0.0 && map['discount_value'] != null && map['discount_value'] is num) {
      val = (map['discount_value'] as num).toDouble();
    }

    // Determine min spend
    double minSp = 0.0;
    if (map['min_spend'] != null) {
      final minSpendStr = map['min_spend'].toString();
      minSp = double.tryParse(minSpendStr.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0.0;
    }
    if (minSp == 0.0 && map['min_spend_val'] != null && map['min_spend_val'] is num) {
      minSp = (map['min_spend_val'] as num).toDouble();
    }

    // Determine is_active
    final active = map['is_active'] == true || map['is_active'] == 1 || map['is_active'] == 'true' || map['is_active'] == null;

    int? parsedId;
    if (map['id'] is num) {
      parsedId = (map['id'] as num).toInt();
    } else if (map['id'] != null) {
      parsedId = int.tryParse(map['id'].toString());
    }

    return VoucherModel(
      id: parsedId,
      code: rawCode,
      discountType: type,
      discountValue: val,
      minSpend: minSp,
      isActive: active,
      description: map['description']?.toString(),
    );
  }

  /// Calculates the discount amount given the eligible product subtotal and base delivery fee
  double calculateDiscount(double subtotal, double baseDeliveryFee) {
    if (!isActive) return 0.0;
    if (subtotal < minSpend) return 0.0;

    switch (discountType) {
      case VoucherType.percentage:
        final rawDiscount = subtotal * (discountValue / 100.0);
        return rawDiscount > subtotal ? subtotal : rawDiscount;
      case VoucherType.fixed:
        return discountValue > subtotal ? subtotal : discountValue;
      case VoucherType.freeShipping:
        return baseDeliveryFee;
      case VoucherType.service:
        return 0.0;
    }
  }

  /// Calculates effective delivery fee (0 if free shipping, else base delivery fee)
  double calculateEffectiveDeliveryFee(double baseDeliveryFee) {
    if (!isActive) return baseDeliveryFee;
    if (discountType == VoucherType.freeShipping) {
      return 0.0;
    }
    return baseDeliveryFee;
  }

  /// Converts to Map for Supabase DB persistence
  Map<String, dynamic> toDbMap() {
    String typeStr;
    String valStr;
    switch (discountType) {
      case VoucherType.percentage:
        typeStr = '% Off';
        valStr = '${_formatNum(discountValue)}%';
        break;
      case VoucherType.fixed:
        typeStr = 'RM Off';
        valStr = 'RM ${_formatNum(discountValue)}';
        break;
      case VoucherType.freeShipping:
        typeStr = 'Free delivery';
        valStr = 'Free';
        break;
      case VoucherType.service:
        typeStr = 'Free installation';
        valStr = 'Included';
        break;
    }

    return {
      'code': code,
      'discount_type': typeStr,
      'value': valStr,
      'min_spend': 'RM ${_formatNum(minSpend)}',
      'is_active': isActive,
    };
  }

  /// Map format used across local UI state
  Map<String, dynamic> toMap() {
    String typeStr;
    String displayVal;
    switch (discountType) {
      case VoucherType.percentage:
        typeStr = 'percentage';
        displayVal = '${_formatNum(discountValue)}%';
        break;
      case VoucherType.fixed:
        typeStr = 'fixed';
        displayVal = 'RM ${_formatNum(discountValue)}';
        break;
      case VoucherType.freeShipping:
        typeStr = 'free_shipping';
        displayVal = 'Free Delivery';
        break;
      case VoucherType.service:
        typeStr = 'service';
        displayVal = 'Free Installation & Assembly';
        break;
    }

    return {
      'id': id,
      'code': code,
      'discount_type': typeStr,
      'discount_value': discountValue,
      'min_spend': minSpend,
      'is_active': isActive,
      'value': displayVal,
      'description': description ?? getFormattedDescription(),
    };
  }

  String getFormattedDescription() {
    if (description != null && description!.isNotEmpty) return description!;
    final minSpendText = minSpend > 0 ? ' (Min spend RM ${_formatNum(minSpend)})' : '';
    switch (discountType) {
      case VoucherType.percentage:
        return '${_formatNum(discountValue)}% OFF Voucher ($code)$minSpendText';
      case VoucherType.fixed:
        return 'RM ${_formatNum(discountValue)} OFF Voucher ($code)$minSpendText';
      case VoucherType.freeShipping:
        return 'Free Delivery Voucher ($code)$minSpendText';
      case VoucherType.service:
        return 'Free Installation & Assembly ($code)$minSpendText';
    }
  }

  String getFormattedValueText() {
    switch (discountType) {
      case VoucherType.percentage:
        return '${_formatNum(discountValue)}% OFF';
      case VoucherType.fixed:
        return 'RM ${_formatNum(discountValue)} OFF';
      case VoucherType.freeShipping:
        return 'Free Delivery';
      case VoucherType.service:
        return 'Free Installation & Assembly';
    }
  }

  static String _formatNum(double num) {
    if (num == num.truncateToDouble()) {
      return num.toInt().toString();
    }
    return num.toStringAsFixed(2);
  }
}
