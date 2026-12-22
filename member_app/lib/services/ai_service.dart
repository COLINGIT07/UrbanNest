import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AIService with ChangeNotifier {
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  final List<Map<String, String>> _messages = [];
  List<Map<String, String>> get messages => List.unmodifiable(_messages);

  static const _ignoredWords = {
    'price', 'cost', 'how', 'much', 'what', 'where', 'find', 'show', 'the',
    'for', 'is', 'are', 'a', 'an', 'of', 'me', 'please', 'recommend',
    'looking', 'want', 'need', 'modern',
  };

  List<Map<String, dynamic>> _rankProducts(
    List<dynamic> products,
    String prompt,
  ) {
    final query = prompt.toLowerCase();
    final terms = RegExp(r'[a-z0-9]+')
        .allMatches(query)
        .map((match) => match.group(0)!)
        .where((word) => word.length > 2 && !_ignoredWords.contains(word))
        .toSet();

    if (query.contains('沙发') || query.contains('sofa')) terms.add('sofa');
    if (query.contains('灯') || query.contains('灯具') || query.contains('lampu')) terms.add('lamp');
    if (query.contains('椅') || query.contains('kerusi')) terms.add('chair');
    if (query.contains('桌') || query.contains('meja')) terms.add('table');
    if (query.contains('床') || query.contains('katil')) terms.add('bed');
    if (query.contains('almari')) terms.add('wardrobe');
    if (terms.isEmpty) return [];

    final ranked = <({int score, Map<String, dynamic> product})>[];
    for (final raw in products) {
      if (raw is! Map) continue;
      final product = Map<String, dynamic>.from(raw);
      final name = (product['name'] ?? '').toString().toLowerCase();
      final description = (product['description'] ?? '').toString().toLowerCase();
      final searchable = '$name $description';
      var score = 0;
      for (final term in terms) {
        if (name.contains(term)) {
          score += 3;
        } else if (searchable.contains(term)) {
          score += 1;
        }
      }
      if (score > 0) ranked.add((score: score, product: product));
    }
    ranked.sort((a, b) => b.score.compareTo(a.score));
    return ranked.take(5).map((entry) => entry.product).toList();
  }

  Future<String> sendMessage(
    String userPrompt,
    String localeCode, {
    required String matchesLabel,
    required String noMatchesMessage,
    required String catalogueUnavailableMessage,
    required String priceNote,
  }) async {
    final prompt = userPrompt.trim();
    if (prompt.isEmpty) return '';

    _isLoading = true;
    _messages.add({'role': 'user', 'content': prompt});
    notifyListeners();

    String reply;
    try {
      final products = await Supabase.instance.client
          .from('products')
          .select('id, name, price, description, is_active')
          .eq('is_active', true)
          .limit(100);
      final matches = _rankProducts(products, prompt);
      if (matches.isEmpty) {
        reply = noMatchesMessage;
      } else {
        final lines = matches.map((product) {
          final price = (product['price'] as num?)?.toDouble() ?? 0;
          return '• ${product['name'] ?? ''} — RM ${price.toStringAsFixed(2)}';
        }).join('\n');
        reply = '$matchesLabel\n$lines\n\n$priceNote';
      }
    } catch (error) {
      debugPrint('Catalogue assistant failed: $error');
      reply = catalogueUnavailableMessage;
    }

    _messages.add({'role': 'assistant', 'content': reply});
    _isLoading = false;
    notifyListeners();
    return reply;
  }

  void clearChat() {
    _messages.clear();
    notifyListeners();
  }
}
