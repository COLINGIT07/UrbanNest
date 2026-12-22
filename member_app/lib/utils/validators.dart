class AppValidators {
  static String normalizeMalaysiaPhone(String? value) {
    var digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('60')) digits = digits.substring(2);
    if (digits.startsWith('0')) digits = digits.substring(1);
    return digits;
  }

  static bool isValidMalaysiaPhone(String? value) =>
      RegExp(r'^[1-9][0-9]{8,9}$').hasMatch(normalizeMalaysiaPhone(value));

  static String? validateMalaysiaPhone(String? value) =>
      isValidMalaysiaPhone(value) ? null : 'Enter 9 or 10 digits after +60';

  static String? validateRecipientName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) {
      return 'Recipient name is required';
    }
    if (v.length < 2) {
      return 'Name must be at least 2 characters';
    }
    return null;
  }

  static String? validateAddressLine(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) {
      return 'Address line is required';
    }
    if (v.length < 5) {
      return 'Address line must be at least 5 characters';
    }
    if (RegExp(r'^(.)\1+$').hasMatch(v)) {
      return 'Please enter a valid street address';
    }
    return null;
  }

  static String? validatePostcode(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) {
      return 'Postcode is required';
    }
    if (!RegExp(r'^\d{5}$').hasMatch(v)) {
      return 'Postcode must be exactly 5 digits';
    }
    return null;
  }

  static String? validateProductName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) {
      return 'Product name is required';
    }
    return null;
  }

  static String? validateProductDescription(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) {
      return 'Product description is required';
    }
    if (v.length < 10) {
      return 'Description must be at least 10 characters';
    }
    return null;
  }

  static String? validatePrice(String? value, {bool isRewardGift = false}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) {
      return 'Price is required';
    }
    final numVal = double.tryParse(v);
    if (numVal == null) {
      return 'Price must be a valid number';
    }
    if (numVal <= 0) {
      return 'Price must be greater than 0';
    }
    if (v.contains('.')) {
      final decimalPart = v.split('.')[1];
      if (decimalPart.length > 2) {
        return 'Maximum 2 decimal places allowed';
      }
    }
    return null;
  }

  static String? validateStock(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) {
      return 'Stock quantity is required';
    }
    final numVal = int.tryParse(v);
    if (numVal == null) {
      return 'Stock must be an integer';
    }
    if (numVal < 0) {
      return 'Stock cannot be negative';
    }
    return null;
  }

  static String? validateDimension(String? value, String name, {double max = 1000.0}) {
    final v = value?.trim().replaceAll(RegExp(r'[^\d.]'), '') ?? '';
    if (v.isEmpty) {
      return '$name is required';
    }
    final numVal = double.tryParse(v);
    if (numVal == null) {
      return '$name must be a valid number';
    }
    if (numVal <= 0) {
      return '$name must be greater than 0';
    }
    if (numVal > max) {
      return '$name cannot exceed ${max.toInt()}';
    }
    return null;
  }

  static String? validateGlbUrl(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) {
      return '3D Model GLB URL is required';
    }
    if (!v.toLowerCase().startsWith('https://')) {
      return 'GLB link must be a secure https:// URL';
    }
    if (!v.toLowerCase().endsWith('.glb')) {
      return 'GLB link must end in .glb';
    }
    return null;
  }
}
