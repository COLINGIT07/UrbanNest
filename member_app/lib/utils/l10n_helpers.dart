import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../l10n/l10n_extension.dart';

String localizedUiText(BuildContext context, String en, String zh, String ms) {
  switch (Localizations.localeOf(context).languageCode.toLowerCase()) {
    case 'zh': return zh;
    case 'ms': return ms;
    default: return en;
  }
}

String localizedTierName(int index, BuildContext context) {
  const en = ['Urban Seeker', 'Urban Explorer', 'Urban Pioneer', 'Urban Master'];
  const zh = ['城市寻家者', '城市探索者', '城市先锋', '城市大师'];
  const ms = ['Urban Pencari', 'Urban Peneroka', 'Urban Perintis', 'Urban Master'];
  final names = switch (Localizations.localeOf(context).languageCode.toLowerCase()) {
    'zh' => zh,
    'ms' => ms,
    _ => en,
  };
  final safeIndex = index < 0 ? 0 : (index >= names.length ? names.length - 1 : index);
  return names[safeIndex];
}

String localizedRewardTitle(String code, BuildContext context) {
  final lang = Localizations.localeOf(context).languageCode.toLowerCase();
  final key = code.toUpperCase();
  final translations = <String, List<String>>{
    'SEEKER10': ['RM10 OFF Furniture Voucher', '家具 RM10 折扣券', 'Baucar diskaun perabot RM10'],
    'EXPLORER20': ['20% OFF Entire Furniture Order', '全场家具 20% 折扣券', 'Diskaun 20% untuk semua perabot'],
    'SHIPFREE': ['Free Express Delivery Voucher', '免费快速送货券', 'Baucar penghantaran ekspres percuma'],
    'PIONEER50': ['50% OFF Single Item Voucher', '单件商品 50% 折扣券', 'Baucar diskaun 50% untuk satu item'],
    'PIONEERSHIP': ['Free Installation & Assembly', '免费安装与组装', 'Pemasangan dan pemasangan percuma'],
    'MASTER80': ['80% OFF Master VIP Voucher', 'Master VIP 80% 折扣券', 'Baucar VIP Master diskaun 80%'],
    'MASTER100': ['RM100 OFF Merchandise Voucher', '商品 RM100 折扣券', 'Baucar barangan diskaun RM100'],
  };
  final values = translations[key];
  if (values == null) return code;
  return values[lang == 'zh' ? 1 : (lang == 'ms' ? 2 : 0)];
}

/// SQL Migration snippet for database localization columns:
/// ```sql
/// ALTER TABLE categories ADD COLUMN IF NOT EXISTS name_zh TEXT;
/// ALTER TABLE categories ADD COLUMN IF NOT EXISTS name_ms TEXT;
/// ALTER TABLE products ADD COLUMN IF NOT EXISTS name_zh TEXT;
/// ALTER TABLE products ADD COLUMN IF NOT EXISTS name_ms TEXT;
/// ```

String getLocalizedCategoryName(dynamic category, BuildContext context) {
  if (category == null) return '';
  final localeCode = Localizations.localeOf(context).languageCode;

  if (category is Map) {
    if (localeCode == 'zh' && category['name_zh'] != null && category['name_zh'].toString().trim().isNotEmpty) {
      return category['name_zh'].toString();
    }
    if (localeCode == 'ms' && category['name_ms'] != null && category['name_ms'].toString().trim().isNotEmpty) {
      return category['name_ms'].toString();
    }
    final rawName = (category['name'] ?? '').toString();
    return _translateCategoryRaw(rawName, context);
  } else if (category is String) {
    return _translateCategoryRaw(category, context);
  }
  return category.toString();
}

String _translateCategoryRaw(String rawName, BuildContext context) {
  final l10n = context.l10n;
  final nameLower = rawName.trim().toLowerCase();
  if (nameLower.contains('chair')) return l10n.catChairs;
  if (nameLower.contains('table')) return l10n.catTables;
  if (nameLower.contains('sofa')) return l10n.catSofas;
  if (nameLower.contains('bed')) return l10n.catBeds;
  if (nameLower.contains('lighting') || nameLower.contains('lamp')) return l10n.catLighting;
  if (nameLower.contains('decor')) return l10n.catDecor;
  if (nameLower.contains('storage') || nameLower.contains('cabinet')) return l10n.catStorage;
  if (nameLower.contains('outdoor')) return l10n.catOutdoor;
  if (nameLower.contains('tv') || nameLower.contains('stand')) return l10n.catTvStands;
  if (nameLower.contains('bookshelf') || nameLower.contains('shelf') || nameLower.contains('book')) return l10n.catBookshelves;
  return rawName;
}

String getLocalizedProductName(dynamic product, BuildContext context) {
  if (product == null) return '';
  final localeCode = Localizations.localeOf(context).languageCode;
  if (product is Map) {
    if (localeCode == 'zh' && product['name_zh'] != null && product['name_zh'].toString().trim().isNotEmpty) {
      return product['name_zh'].toString();
    }
    if (localeCode == 'ms' && product['name_ms'] != null && product['name_ms'].toString().trim().isNotEmpty) {
      return product['name_ms'].toString();
    }
    final rawName = product['name']?.toString() ?? product['title']?.toString() ?? '';
    return _localizeKnownProductName(rawName, localeCode);
  }
  return product.toString();
}

String _localizeKnownProductName(String name, String localeCode) {
  final normalized = name.trim().toLowerCase();
  if (localeCode == 'zh') {
    const names = {
      'classic barn lamp': '经典谷仓灯',
      'glass vase with flowers': '鲜花玻璃花瓶',
      'toy car': '玩具车',
      'barn lamps': '谷仓灯',
      'silk pouf': '丝绒脚凳',
      'sheen chair': 'Sheen 椅',
      'modern chair': '现代椅',
      'classic sofa': '经典沙发',
      'modern lamp': '现代灯',
    };
    return names[normalized] ?? name;
  }
  if (localeCode == 'ms') {
    const names = {
      'classic barn lamp': 'Lampu Barn Klasik',
      'glass vase with flowers': 'Pasu kaca dengan bunga',
      'toy car': 'Kereta mainan',
      'barn lamps': 'Lampu Barn',
      'silk pouf': 'Bangku Pouf Sutera',
      'sheen chair': 'Kerusi Sheen',
      'modern chair': 'Kerusi Moden',
      'classic sofa': 'Sofa Klasik',
      'modern lamp': 'Lampu Moden',
    };
    return names[normalized] ?? name;
  }
  return name;
}

String getLocalizedColorName(dynamic color, BuildContext context) {
  final raw = (color ?? '').toString().trim();
  if (raw.isEmpty) return '';
  if (raw.toLowerCase() == 'standard color') return context.l10n.standardColor;
  const zh = {'red': '红色', 'ruby red': '红宝石红', 'blue': '蓝色', 'royal blue': '皇家蓝', 'black': '黑色', 'charcoal black': '炭黑色', 'white': '白色', 'grey': '灰色', 'gray': '灰色', 'iron': '铁灰色', 'walnut': '胡桃木色', 'beige': '米色', 'emerald green': '祖母绿', 'velvet mustard': '天鹅绒芥末黄'};
  const ms = {'red': 'Merah', 'ruby red': 'Merah Delima', 'blue': 'Biru', 'royal blue': 'Biru Diraja', 'black': 'Hitam', 'charcoal black': 'Hitam Arang', 'white': 'Putih', 'grey': 'Kelabu', 'gray': 'Kelabu', 'iron': 'Besi', 'walnut': 'Walnut', 'beige': 'Beige', 'emerald green': 'Hijau Zamrud', 'velvet mustard': 'Kuning Mustard Baldu'};
  final locale = Localizations.localeOf(context).languageCode;
  if (locale == 'zh') return zh[raw.toLowerCase()] ?? raw;
  if (locale == 'ms') return ms[raw.toLowerCase()] ?? raw;
  return raw;
}

String getLocalizedVoucherDiscountLabel(Map<dynamic, dynamic> voucher, BuildContext context) {
  final value = (voucher['discount_value'] as num?)?.toDouble() ?? 0;
  final formattedValue = value.toStringAsFixed(value == value.roundToDouble() ? 0 : 2);
  final type = voucher['discount_type']?.toString().toLowerCase();
  if ((voucher['code']?.toString().toUpperCase() == 'PIONEERSHIP') || type == 'service' || type == 'installation') {
    return switch (Localizations.localeOf(context).languageCode) {
      'zh' => '免费安装与组装',
      'ms' => 'Pemasangan dan pemasangan percuma',
      _ => 'Free Installation & Assembly',
    };
  }
  if (type == 'free_shipping') return context.l10n.voucherFreeShipping;
  if (type == 'percentage') return context.l10n.voucherPercentDiscount(formattedValue);
  return context.l10n.voucherFixedDiscount(formattedValue);
}

double parseVoucherMinSpend(Map<dynamic, dynamic> voucher) {
  for (final raw in [voucher['min_spend_val'], voucher['min_spend']]) {
    if (raw is num) return raw.toDouble();
    final text = (raw ?? '').toString().replaceAll(RegExp(r'[^0-9.]'), '');
    final parsed = double.tryParse(text);
    if (parsed != null) return parsed;
  }
  return 0;
}

String getLocalizedVoucherDescription(Map<dynamic, dynamic> voucher, BuildContext context) {
  final minSpend = parseVoucherMinSpend(voucher);
  final discount = getLocalizedVoucherDiscountLabel(voucher, context);
  if (minSpend <= 0) return discount;
  return '$discount · ${context.l10n.voucherMinimumSpend(minSpend.toStringAsFixed(0))}';
}

String getLocalizedOrderStatus(String? status, BuildContext context) {
  if (status == null || status.isEmpty) return 'N/A';
  final l10n = context.l10n;
  final s = status.toLowerCase().trim();
  if (s == 'pending') return l10n.statusPending;
  if (s == 'processing') return l10n.statusProcessing;
  if (s == 'confirmed') return l10n.statusConfirmed;
  if (s == 'shipped' || s == 'delivering' || s == 'out_for_delivery') return l10n.statusShipped;
  if (s == 'delivered' || s == 'completed') return l10n.statusDelivered;
  if (s == 'cancelled') return l10n.statusCancelled;
  if (s == 'rejected' || s == 'suspended') return l10n.statusRejected;
  if (s == 'refunded') return l10n.statusRefunded;
  return status;
}
