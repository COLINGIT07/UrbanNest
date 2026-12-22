import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../utils/constants.dart';

class CartProvider with ChangeNotifier {
  final SupabaseClient _client = Supabase.instance.client;

  List<Map<String, dynamic>> _cartItems = [];
  Set<dynamic> _selectedCartIds = {};
  bool _isLoading = false;
  bool _hasError = false;
  String? _errorMessage;
  int? _currentUserId;

  List<Map<String, dynamic>> get cartItems => _cartItems;
  Set<dynamic> get selectedCartIds => _selectedCartIds;
  bool get isLoading => _isLoading;
  bool get hasError => _hasError;
  String? get errorMessage => _errorMessage;

  int get itemCount => _cartItems.length;

  int get cartCount {
    int total = 0;
    for (var item in _cartItems) {
      total += (item['quantity'] as num?)?.toInt() ?? 1;
    }
    return total;
  }

  bool get isEmpty => _cartItems.isEmpty;

  double get selectedSubtotal {
    double total = 0;
    for (var item in _cartItems) {
      if (_selectedCartIds.contains(item['id'])) {
        final price = (item['price'] as num?)?.toDouble() ?? 0.0;
        final qty = (item['quantity'] as num?)?.toInt() ?? 1;
        total += price * qty;
      }
    }
    return total;
  }

  void setUser(int? userId) {
    if (_currentUserId == userId) return;
    _currentUserId = userId;
    if (userId != null && userId > 0) {
      fetchCart(userId);
    } else {
      clearLocal();
    }
  }

  void clearLocal() {
    _cartItems = [];
    _selectedCartIds = {};
    _isLoading = false;
    _hasError = false;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> fetchCart([int? userId]) async {
    final uid = userId ?? _currentUserId;
    if (uid == null || uid <= 0) {
      clearLocal();
      return;
    }

    _isLoading = true;
    _hasError = false;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await _client
          .from('cart')
          .select('*, products(name, image, price, stock, description, dimensions, is_reward_gift, status)')
          .eq('user_id', uid);

      List<Map<String, dynamic>> items = [];
      if (res is List) {
        for (var item in res) {
          final p = item['products'] is Map ? item['products'] as Map<String, dynamic> : <String, dynamic>{};
          final double price = (p['price'] as num?)?.toDouble() ?? (item['price'] as num?)?.toDouble() ?? 0.0;
          final String status = (p['status'] ?? 'active').toString().toLowerCase();

          // If product explicitly deleted by admin, skip
          if (status == 'deleted') {
            continue;
          }

          items.add({
            'id': item['id'],
            'product_id': item['product_id'],
            'quantity': (item['quantity'] as num?)?.toInt() ?? 1,
            'color': item['color'],
            'name': p['name'] ?? item['name'] ?? 'Furniture Product',
            'image': p['image'] ?? item['image'] ?? 'https://images.unsplash.com/photo-1567538096630-e0c55bd6374c?w=600',
            'price': price,
            'stock': (p['stock'] as num?)?.toInt() ?? 10,
          });
        }
      }

      _cartItems = items;
      _selectedCartIds = items.map((e) => e['id']).toSet();
      _hasError = false;
      _errorMessage = null;
    } catch (e, stack) {
      debugPrint('Error fetching cart in CartProvider: $e\n$stack');
      _hasError = true;
      _errorMessage = 'Failed to load shopping cart: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void toggleItemSelection(dynamic cartId) {
    if (_selectedCartIds.contains(cartId)) {
      _selectedCartIds.remove(cartId);
    } else {
      _selectedCartIds.add(cartId);
    }
    notifyListeners();
  }

  void selectAll() {
    _selectedCartIds = _cartItems.map((e) => e['id']).toSet();
    notifyListeners();
  }

  void clearSelection() {
    _selectedCartIds.clear();
    notifyListeners();
  }

  Future<Map<String, dynamic>> addToCart({
    required int userId,
    required int productId,
    int quantity = 1,
    String? color,
  }) async {
    try {
      var query = _client.from('cart').select().eq('user_id', userId).eq('product_id', productId);
      if (color != null) {
        query = query.eq('color', color);
      }
      final existing = await query.maybeSingle();

      if (existing != null) {
        final currentQty = (existing['quantity'] as num?)?.toInt() ?? 0;
        await _client.from('cart').update({'quantity': currentQty + quantity}).eq('id', existing['id']);
      } else {
        await _client.from('cart').insert({
          'user_id': userId,
          'product_id': productId,
          'quantity': quantity,
          'color': color,
        });
      }

      await fetchCart(userId);
      return {'success': true};
    } catch (e) {
      debugPrint('Error adding to cart in CartProvider: $e');
      return {'success': false, 'message': 'Failed to add item to cart: $e'};
    }
  }

  Future<Map<String, dynamic>> updateQuantity({
    required int userId,
    required dynamic cartId,
    required int newQuantity,
  }) async {
    try {
      if (newQuantity <= 0) {
        return await removeItem(userId: userId, cartId: cartId);
      }

      await _client.from('cart').update({'quantity': newQuantity}).eq('id', cartId).eq('user_id', userId);
      await fetchCart(userId);
      return {'success': true};
    } catch (e) {
      debugPrint('Error updating quantity in CartProvider: $e');
      return {'success': false, 'message': 'Failed to update quantity: $e'};
    }
  }

  Future<Map<String, dynamic>> removeItem({
    required int userId,
    required dynamic cartId,
  }) async {
    try {
      final deletedRows = await _client
          .from('cart')
          .delete()
          .eq('id', cartId)
          .eq('user_id', userId)
          .select('id');
      if (deletedRows is! List || deletedRows.isEmpty) {
        return {
          'success': false,
          'message': 'The cart item was not removed. It may no longer exist or the database denied the delete.',
        };
      }
      await fetchCart(userId);
      return {'success': true};
    } catch (e) {
      debugPrint('Error removing item in CartProvider: $e');
      return {'success': false, 'message': 'Failed to remove item: $e'};
    }
  }

  Future<void> clearCart(int userId) async {
    try {
      await _client.from('cart').delete().eq('user_id', userId);
      await fetchCart(userId);
    } catch (e) {
      debugPrint('Error clearing cart in CartProvider: $e');
    }
  }
}
