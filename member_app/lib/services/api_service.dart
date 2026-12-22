import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ApiService {
  final _client = Supabase.instance.client;

  static final Map<String, dynamic> defaultChairProduct = {
    'id': 1,
    'name': 'Ergonomic Armchair',
    'category_id': 2,
    'price': 199.00,
    'stock': 20,
    'image': 'https://images.unsplash.com/photo-1567538096630-e0c55bd6374c?w=600',
    'description': 'Modern ergonomic lounge armchair with velvet upholstery, gold metal legs, interactive color switcher, and 3D 360 preview support.',
    'colors': [
      {'name': 'Ruby Red', 'image': 'https://images.unsplash.com/photo-1567538096630-e0c55bd6374c?w=600', 'glb_url': 'https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models/SheenChair/glTF-Binary/SheenChair.glb'},
      {'name': 'Emerald Green', 'image': 'https://images.unsplash.com/photo-1586023492125-27b2c045efd7?w=600', 'glb_url': 'https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models/SheenChair/glTF-Binary/SheenChair.glb'},
      {'name': 'Royal Blue', 'image': 'https://images.unsplash.com/photo-1555041469-a586c61ea9bc?w=600', 'glb_url': 'https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models/SheenChair/glTF-Binary/SheenChair.glb'},
      {'name': 'Charcoal Black', 'image': 'https://images.unsplash.com/photo-1580481072645-022f9a6d8310?w=600', 'glb_url': 'https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models/SheenChair/glTF-Binary/SheenChair.glb'},
      {'name': 'Velvet Mustard', 'image': 'https://images.unsplash.com/photo-1567538096630-e0c55bd6374c?w=600', 'glb_url': 'https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models/SheenChair/glTF-Binary/SheenChair.glb'}
    ],
    'dimensions': {'width': '78 cm', 'height': '82 cm', 'depth': '75 cm', 'weight': '12.5 kg'},
    'model_3d': 'https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models/SheenChair/glTF-Binary/SheenChair.glb',
    'ar_model': 'https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models/SheenChair/glTF-Binary/SheenChair.glb',
    'is_360_enabled': true,
    'is_featured': true,
    'status': 'active',
    'rating': 4.9,
    'reviews_count': 18,
    'categories': {'name': 'Sofas & Armchairs'}
  };

  Future<List> getProducts({bool featured = false, int? categoryId, String? search}) async {
    try {
      var query = _client.from('shop_products').select('*, categories(name)');

      if (featured) {
        query = query.eq('is_featured', true);
      }
      if (categoryId != null) {
        query = query.eq('category_id', categoryId);
      }
      if (search != null && search.isNotEmpty) {
        query = query.ilike('name', '%$search%');
      }

      final res = await query.order('created_at', ascending: false);
      if (res is List) {
        return res.where((p) => p['is_reward_gift'] != true && ((p['price'] as num?) ?? 0) > 0).toList();
      }
      return [];
    } catch (e) {
      // Fallback query if shop_products view doesn't exist in Supabase yet
      try {
        var query = _client.from('products').select('*, categories(name)').eq('status', 'active');
        if (featured) query = query.eq('is_featured', true);
        if (categoryId != null) query = query.eq('category_id', categoryId);
        if (search != null && search.isNotEmpty) query = query.ilike('name', '%$search%');
        final res = await query.order('created_at', ascending: false);
        if (res is List) {
          return res.where((p) => p['is_reward_gift'] != true && ((p['price'] as num?) ?? 0) > 0).toList();
        }
      } catch (_) {}
      return [];
    }
  }

  Future<List> getTrendingProducts([int limit = 8]) async {
    try {
      final res = await _client.rpc('get_trending_products', params: {'limit_count': limit});
      if (res is List && res.isNotEmpty) {
        return res.where((p) => p['is_reward_gift'] != true && ((p['price'] as num?) ?? 0) > 0).toList();
      }
      return await getProducts(featured: true);
    } catch (_) {
      return await getProducts(featured: true);
    }
  }

  Future<Map?> getProduct(int id) async {
    try {
      final res = await _client.from('products').select('*, categories(name)').eq('id', id).single();
      return res;
    } catch (e) {
      return null;
    }
  }

  Future<List> getCategories() async {
    try {
      final res = await _client.from('categories').select().order('id');
      if (res is List && res.isNotEmpty) {
        return res;
      }
      return [
        {'id': 1, 'name': 'Chairs', 'icon': 'chair'},
        {'id': 2, 'name': 'Tables', 'icon': 'table_restaurant'},
        {'id': 3, 'name': 'Sofas', 'icon': 'weekend'},
        {'id': 4, 'name': 'Beds', 'icon': 'bed'},
        {'id': 5, 'name': 'Wardrobes', 'icon': 'wardrobe'},
        {'id': 6, 'name': 'Cabinets', 'icon': 'cabinet'},
        {'id': 7, 'name': 'Desks', 'icon': 'desk'},
        {'id': 8, 'name': 'Bookshelves', 'icon': 'bookshelf'},
        {'id': 9, 'name': 'TV Stands', 'icon': 'tv_stand'},
        {'id': 10, 'name': 'Outdoor Furniture', 'icon': 'deck'},
      ];
    } catch (e) {
      return [
        {'id': 1, 'name': 'Chairs', 'icon': 'chair'},
        {'id': 2, 'name': 'Tables', 'icon': 'table_restaurant'},
        {'id': 3, 'name': 'Sofas', 'icon': 'weekend'},
        {'id': 4, 'name': 'Beds', 'icon': 'bed'},
        {'id': 5, 'name': 'Wardrobes', 'icon': 'wardrobe'},
        {'id': 6, 'name': 'Cabinets', 'icon': 'cabinet'},
        {'id': 7, 'name': 'Desks', 'icon': 'desk'},
        {'id': 8, 'name': 'Bookshelves', 'icon': 'bookshelf'},
        {'id': 9, 'name': 'TV Stands', 'icon': 'tv_stand'},
        {'id': 10, 'name': 'Outdoor Furniture', 'icon': 'deck'},
      ];
    }
  }

  Future<Map> checkDelivery(String postcode) async {
    try {
      return {'success': true, 'delivery_fee': 50.0, 'message': 'Delivery available'};
    } catch (e) {
      return {'success': false, 'message': 'Unable to check delivery location.'};
    }
  }

  Future<List> getCart(int userId) async {
    try {
      final res = await _client.from('cart').select('*, products(name, image, price, stock, description, dimensions, is_reward_gift, status)').eq('user_id', userId);
      List items = [];
      List<int> cartIdsToRemove = [];
      for (var item in res) {
        final p = item['products'] ?? {};
        final bool isGift = p['is_reward_gift'] == true;
        final double price = (p['price'] as num?)?.toDouble() ?? 0.0;
        final String status = (p['status'] ?? 'active').toString().toLowerCase();

        // Skip and silently remove any row whose product is a gift or has price <= 0 or is deleted
        if (isGift || price <= 0 || status == 'deleted') {
          final cId = (item['id'] as num?)?.toInt();
          if (cId != null) cartIdsToRemove.add(cId);
          continue;
        }

        items.add({
          'id': item['id'],
          'product_id': item['product_id'],
          'quantity': item['quantity'],
          'color': item['color'],
          'name': p['name'] ?? 'Ergonomic Armchair',
          'image': p['image'] ?? defaultChairProduct['image'],
          'price': price,
          'stock': p['stock'] ?? 0,
        });
      }

      if (cartIdsToRemove.isNotEmpty) {
        await _client.from('cart').delete().inFilter('id', cartIdsToRemove);
      }

      return items;
    } catch (e) {
      return [];
    }
  }

  Future<Map> addToCart(int userId, int productId, {int quantity = 1, String? color}) async {
    try {
      final prodRes = await _client.from('products').select('stock, name, is_reward_gift, price, status').eq('id', productId).single();
      final bool isGift = prodRes['is_reward_gift'] == true;
      final double price = (prodRes['price'] as num?)?.toDouble() ?? 0.0;
      final String status = (prodRes['status'] ?? 'active').toString().toLowerCase();

      if (isGift || price <= 0) {
        return {'success': false, 'message': 'Gift items cannot be added to the cart'};
      }
      if (status != 'active') {
        return {'success': false, 'message': 'This item is not available for purchase'};
      }

      final stock = (prodRes['stock'] as num?)?.toInt() ?? 0;
      final prodName = prodRes['name'] ?? 'Product';

      var query = _client.from('cart').select().eq('user_id', userId).eq('product_id', productId);
      if (color != null) {
        query = query.eq('color', color);
      }
      final existing = await query.maybeSingle();

      final currentCartQty = existing != null ? (existing['quantity'] as int) : 0;
      final newQty = currentCartQty + quantity;

      if (newQty > stock) {
        return {'success': false, 'message': 'Not enough stock available for "$prodName" (Only $stock left in stock).'};
      }

      if (existing != null) {
        await _client.from('cart').update({'quantity': newQty}).eq('id', existing['id']);
      } else {
        await _client.from('cart').insert({
          'user_id': userId,
          'product_id': productId,
          'quantity': quantity,
          'color': color,
        });
      }
      return {'success': true, 'message': 'Added to cart successfully!'};
    } catch (e) {
      final errStr = e.toString();
      if (errStr.contains('Gift items cannot be added to the cart') || errStr.contains('is_reward_gift') || errStr.contains('products_price_rule')) {
        return {'success': false, 'message': 'Gift items cannot be added to the cart'};
      }
      if (errStr.contains('This item is not available for purchase')) {
        return {'success': false, 'message': 'This item is not available for purchase'};
      }
      return {'success': false, 'message': 'Failed to add item to cart.'};
    }
  }

  Future<Map> updateCartQuantity(int cartItemId, int quantity) async {
    try {
      if (quantity <= 0) {
        return await removeFromCart(cartItemId);
      }
      final cartItem = await _client.from('cart').select('product_id').eq('id', cartItemId).single();
      final productId = cartItem['product_id'];
      final prodRes = await _client.from('products').select('stock, name').eq('id', productId).single();
      final stock = (prodRes['stock'] as num?)?.toInt() ?? 0;
      final prodName = prodRes['name'] ?? 'Product';

      if (quantity > stock) {
        return {'success': false, 'message': 'Cannot set quantity to $quantity. "$prodName" has only $stock left in stock.'};
      }

      await _client.from('cart').update({'quantity': quantity}).eq('id', cartItemId);
      return {'success': true, 'message': 'Cart updated'};
    } catch (e) {
      return {'success': false, 'message': 'Failed to update cart.'};
    }
  }

  Future<Map> removeFromCart(int cartItemId) async {
    try {
      await _client.from('cart').delete().eq('id', cartItemId);
      return {'success': true, 'message': 'Item removed from cart'};
    } catch (e) {
      return {'success': false, 'message': 'Failed to remove item.'};
    }
  }

  Future<Map> removeFromCartByProduct(int userId, int productId, {String? color}) async {
    try {
      var query = _client.from('cart').delete().eq('user_id', userId).eq('product_id', productId);
      if (color != null && color.isNotEmpty) {
        query = query.eq('color', color);
      }
      await query;
      return {'success': true, 'message': 'Item removed from cart'};
    } catch (e) {
      return {'success': false, 'message': 'Failed to remove item.'};
    }
  }

  Future<Map> updateCartQuantityByProduct(int userId, int productId, int quantity, {String? color}) async {
    try {
      if (quantity <= 0) {
        return await removeFromCartByProduct(userId, productId, color: color);
      }
      var query = _client.from('cart').select().eq('user_id', userId).eq('product_id', productId);
      if (color != null && color.isNotEmpty) {
        query = query.eq('color', color);
      }
      final existing = await query.maybeSingle();
      if (existing != null) {
        await _client.from('cart').update({'quantity': quantity}).eq('id', existing['id']);
        return {'success': true, 'message': 'Cart updated'};
      } else {
        return await addToCart(userId, productId, quantity: quantity, color: color);
      }
    } catch (e) {
      return {'success': false, 'message': 'Failed to update cart quantity.'};
    }
  }

  Future<int> getUserPurchasedItemCount(int userId) async {
    try {
      final orders = await _client
          .from('orders')
          .select('id, status, order_type')
          .eq('user_id', userId)
          .neq('status', 'cancelled');

      int totalItems = 0;
      for (var o in orders) {
        if ((o['order_type'] ?? '').toString() == 'gift') continue;
        final items = await _client
            .from('order_items')
            .select('quantity, is_gift')
            .eq('order_id', o['id']);
        for (var item in items) {
          if (item['is_gift'] == true) continue;
          totalItems += (item['quantity'] as num).toInt();
        }
      }
      return totalItems;
    } catch (e) {
      return 0;
    }
  }

  Future<List<String>> getUsedVouchers(int userId) async {
    try {
      final orders = await _client
          .from('orders')
          .select('id, voucher_code, status')
          .eq('user_id', userId)
          .neq('status', 'cancelled');

      Set<String> used = {};
      for (var o in orders) {
        final code = o['voucher_code']?.toString();
        if (code != null && code.trim().isNotEmpty) {
          used.add(code.trim().toUpperCase());
        }
        final tracking = await _client
            .from('order_tracking')
            .select('description')
            .eq('order_id', o['id']);
        for (var t in tracking) {
          final desc = t['description']?.toString() ?? '';
          if (desc.contains('(Voucher ') && desc.contains(' applied')) {
            final parts = desc.split('(Voucher ');
            if (parts.length > 1) {
              final vCode = parts[1].split(' ').first;
              if (vCode.isNotEmpty) {
                used.add(vCode.trim().toUpperCase());
              }
            }
          }
        }
      }
      return used.toList();
    } catch (e) {
      return [];
    }
  }

  Future<Map> placeOrder(Map<String, dynamic> orderData) async {
    try {
      final userId = orderData['user_id'];
      final items = orderData['items'] as List;
      final cartItemIds = (orderData['cart_item_ids'] as List?)?.cast<int>() ?? [];
      final discount = (orderData['discount'] as num?)?.toDouble() ?? 0.0;
      final voucherCode = orderData['voucher_code'] as String?;

      if (items.isEmpty) {
        return {'success': false, 'message': 'Please select at least one item to checkout'};
      }

      // Verify stock availability for all items before placing order
      for (var item in items) {
        final prodRes = await _client.from('products').select('stock, name, image, dimensions').eq('id', item['product_id']).single();
        final currentStock = (prodRes['stock'] as num?)?.toInt() ?? 0;
        final reqQty = (item['quantity'] as num?)?.toInt() ?? 1;
        if (currentStock < reqQty) {
          final prodName = prodRes['name'] ?? 'Product';
          return {'success': false, 'message': 'Out of stock: "$prodName" has only $currentStock left (you requested $reqQty).'};
        }
      }

      final shippingAddress = orderData['shipping_address'] ?? '';
      final postcode = orderData['postcode'] ?? '';
      final deliveryFee = (orderData['delivery_fee'] as num?)?.toDouble() ?? 50.0;

      double itemsTotal = 0.0;
      for (var item in items) {
        itemsTotal += (item['price'] as num) * (item['quantity'] as num);
      }
      double total = (itemsTotal + deliveryFee) - discount;
      if (total < 0) total = 0;

      final orderNumber = 'ORD${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}';

      final paymentMethod = orderData['payment_method'] ?? 'Cash on Delivery';

      final Map<String, dynamic> orderPayload = {
        'order_number': orderNumber,
        'user_id': userId,
        'total_amount': total,
        'delivery_fee': deliveryFee,
        'discount_amount': discount,
        'voucher_code': (voucherCode != null && voucherCode.trim().isNotEmpty) ? voucherCode.trim() : null,
        'payment_method': paymentMethod,
        'shipping_address': shippingAddress,
        'postcode': postcode,
        'status': 'pending',
      };

      dynamic orderRes;
      try {
        orderRes = await _client.from('orders').insert(orderPayload).select().single();
      } catch (dbErr) {
        final errText = dbErr.toString().toLowerCase();
        if (errText.contains('voucher_code') || errText.contains('discount_amount') || errText.contains('payment_method')) {
          final fallbackPayload = Map<String, dynamic>.from(orderPayload)
            ..remove('voucher_code')
            ..remove('discount_amount')
            ..remove('payment_method');
          orderRes = await _client.from('orders').insert(fallbackPayload).select().single();
        } else {
          rethrow;
        }
      }
      final orderId = orderRes['id'];

      // Keep a newly placed order unread so the Orders tab badge appears
      // immediately. Base this on the server-created timestamp to avoid
      // device clock differences.
      try {
        final createdAt = DateTime.tryParse(orderRes['created_at']?.toString() ?? '');
        if (createdAt != null) {
          await _client
              .from('orders')
              .update({'member_seen_at': createdAt.subtract(const Duration(seconds: 1)).toIso8601String()})
              .eq('id', orderId);
        }
      } catch (e) {
        debugPrint('Could not mark new order unseen: $e');
      }

      for (var item in items) {
        final prodRes = await _client.from('products').select('stock, name, image, dimensions').eq('id', item['product_id']).single();
        final snapshot = {
          'order_id': orderId,
          'product_id': item['product_id'],
          'quantity': item['quantity'],
          'price': item['price'],
          'color': item['color'],
          'name': item['name'] ?? item['product_name'] ?? prodRes['name'],
          'image': item['image'] ?? item['image_url'] ?? prodRes['image'],
          'specification': (item['specification'] ?? item['dimensions'] ?? item['color'] ?? item['selected_color'] ?? prodRes['dimensions'])?.toString(),
        };
        try {
          await _client.from('order_items').insert(snapshot);
        } catch (e) {
          // Keep checkout compatible with deployments that have not applied
          // the snapshot-column migration yet.
          final message = e.toString().toLowerCase();
          if (message.contains('name') || message.contains('image') || message.contains('specification')) {
            snapshot.remove('name');
            snapshot.remove('image');
            snapshot.remove('specification');
            await _client.from('order_items').insert(snapshot);
          } else {
            rethrow;
          }
        }

        // Stock is deducted by the database trigger on order_items so direct
        // purchase and cart checkout use the same atomic stock rule.
      }

      final descText = (voucherCode != null && voucherCode.isNotEmpty)
          ? 'Order received (Voucher $voucherCode applied - saved RM ${discount.toStringAsFixed(2)})'
          : 'Your order has been received';

      await _client.from('order_tracking').insert({
        'order_id': orderId,
        'status': 'Order Placed',
        'description': descText,
      });

      if (cartItemIds.isNotEmpty) {
        await _client.from('cart').delete().inFilter('id', cartItemIds);
      } else {
        await _client.from('cart').delete().eq('user_id', userId);
      }

      return {'success': true, 'message': 'Order placed successfully', 'order_number': orderNumber, 'order_id': orderId};
    } catch (e) {
      return {'success': false, 'message': 'Failed to place order. Please try again.'};
    }
  }

  Future<List> getOrders(int userId) async {
    try {
      final res = await _client
          .from('orders')
          .select('*, order_items(*, products(name, image))')
          .eq('user_id', userId)
          .order('created_at', ascending: false);
      return res as List;
    } catch (e) {
      debugPrint('getOrders error: $e');
      return [];
    }
  }

  Future<Map?> getOrderDetail(int orderId) async {
    try {
      final order = await _client.from('orders').select('*, users(name, email, phone)').eq('id', orderId).single();
      final items = await _client.from('order_items').select('*, products(name, image, price, description)').eq('order_id', orderId);
      final tracking = await _client.from('order_tracking').select().eq('order_id', orderId).order('created_at');

      order['items'] = items;
      order['tracking'] = tracking;
      order['customer_name'] = order['users']?['name'];
      order['customer_email'] = order['users']?['email'];
      order['customer_phone'] = order['users']?['phone'] ?? '011-1234 5678';

      String? voucherUsed;
      double? voucherDiscount;
      for (var t in tracking) {
        final desc = t['description']?.toString() ?? '';
        if (desc.contains('(Voucher ') && desc.contains(' applied')) {
          final parts = desc.split('(Voucher ');
          if (parts.length > 1) {
            voucherUsed = parts[1].split(' ').first;
            if (desc.contains('saved RM ')) {
              final discPart = desc.split('saved RM ').last.replaceAll(')', '').trim();
              voucherDiscount = double.tryParse(discPart);
            }
          }
        }
      }
      if (order['voucher_code'] == null || order['voucher_code'].toString().isEmpty) {
        order['voucher_code'] = voucherUsed;
      }
      if (order['discount_amount'] == null || (order['discount_amount'] as num) == 0) {
        order['discount_amount'] = voucherDiscount;
        order['voucher_discount'] = voucherDiscount;
      }

      return order;
    } catch (e) {
      return null;
    }
  }

  Future<List<String>> getClaimedRewards(int userId) async {
    if (userId <= 0) return [];
    try {
      final res = await _client.from('claimed_rewards').select('reward_code').eq('user_id', userId);
      return (res as List).map((r) => r['reward_code'].toString()).toList();
    } catch (e) {
      debugPrint('Error fetching claimed rewards: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>> claimReward(int userId, String rewardCode) async {
    if (userId <= 0) {
      return {'success': false, 'message': 'Invalid user session. Please re-login.'};
    }
    try {
      final result = await _client.rpc('claim_reward_voucher', params: {
        'p_user_id': userId,
        'p_reward_code': rewardCode,
      });
      if (result is Map) {
        return Map<String, dynamic>.from(result);
      }
      return {'success': false, 'message': 'Unexpected response while claiming reward.'};
    } catch (e) {
      final errStr = e.toString().toLowerCase();
      if (errStr.contains('unique') || errStr.contains('duplicate') || errStr.contains('already')) {
        return {'success': true, 'message': 'Already claimed'};
      }
      if (errStr.contains('could not find the function') &&
          errStr.contains('claim_reward_voucher')) {
        return {
          'success': false,
          'message': 'Reward claiming is not set up on the server yet. Apply the latest Supabase migration, then try again.',
        };
      }
      debugPrint('Claim reward error: $e');
      return {'success': false, 'message': 'Failed to claim reward: $e'};
    }
  }

  Future<List> getRewardGifts() async {
    try {
      final res = await _client
          .from('products')
          .select('*, categories(name)')
          .eq('status', 'active')
          .eq('is_reward_gift', true)
          .order('gift_tier_rank', ascending: true);
      if (res is List) {
        return res;
      }
      return [];
    } catch (e) {
      debugPrint('Error fetching reward gifts: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getClaimedTierGifts(int userId) async {
    if (userId <= 0) return [];
    try {
      final res = await _client
          .from('claimed_rewards')
          .select('*, orders(*)')
          .eq('user_id', userId);
      if (res is List) {
        return List<Map<String, dynamic>>.from(res);
      }
      return [];
    } catch (e) {
      debugPrint('Error fetching claimed tier gifts: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>> claimTierGift(
    int userId,
    int tierRank,
    int productId, {
    dynamic addressId,
  }) async {
    if (userId <= 0) {
      return {'success': false, 'code': 'UNAVAILABLE', 'message': 'Invalid user session. Please log in.'};
    }

    try {
      final rpcRes = await _client.rpc('claim_tier_gift', params: {
        'p_user_id': userId,
        'p_tier_rank': tierRank,
        'p_product_id': productId,
        'p_address_id': addressId?.toString(),
      });

      if (rpcRes is Map) {
        return Map<String, dynamic>.from(rpcRes);
      }
      return {'success': false, 'code': 'UNAVAILABLE', 'message': 'Invalid response from server.'};
    } catch (rpcErr) {
      debugPrint('RPC claim_tier_gift error: $rpcErr');
      final errStr = rpcErr.toString().replaceAll('PostgrestException(', '').replaceAll(')', '');
      return {'success': false, 'code': 'UNAVAILABLE', 'message': errStr};
    }
  }

  Future<List> getMessages(int user1, int user2) async {
    try {
      final res = await _client
          .from('messages')
          .select()
          .or('and(sender_id.eq.$user1,receiver_id.eq.$user2),and(sender_id.eq.$user2,receiver_id.eq.$user1)')
          .order('created_at', ascending: true);
      return res as List;
    } catch (e) {
      return [];
    }
  }

  Future<Map> sendMessage(int senderId, int receiverId, String message) async {
    try {
      await _client.from('messages').insert({
        'sender_id': senderId,
        'receiver_id': receiverId,
        'message': message,
      });
      return {'success': true, 'message': 'Sent'};
    } catch (e) {
      return {'success': false, 'message': 'Failed to send message.'};
    }
  }

  Future<List> getMessagesForThread(int threadUserId, {bool isStaff = false}) async {
    try {
      var query = _client
          .from('messages')
          .select('*, orders(id, order_number, total_amount, status)')
          .eq('thread_user_id', threadUserId);
      if (isStaff) {
        query = query.eq('hidden_for_staff', false);
      } else {
        query = query.eq('hidden_for_member', false);
      }
      final res = await query.order('created_at', ascending: true);
      return _signChatAttachments(res as List);
    } catch (_) {
      try {
        var query = _client
            .from('messages')
            .select()
            .eq('thread_user_id', threadUserId);
        if (isStaff) {
          query = query.eq('hidden_for_staff', false);
        } else {
          query = query.eq('hidden_for_member', false);
        }
        final res = await query.order('created_at', ascending: true);
        return _signChatAttachments(res as List);
      } catch (_) {
        return [];
      }
    }
  }

  Future<List<Map<String, dynamic>>> _signChatAttachments(List rows) async {
    return Future.wait(rows.map((row) async {
      final message = Map<String, dynamic>.from(row as Map);
      final path = message['image_url']?.toString() ?? '';
      if (path.isEmpty) return message;
      if (path.startsWith('http://') || path.startsWith('https://')) {
        message['_attachment_url'] = path;
        return message;
      }
      try {
        final signed = await _client.storage
            .from('chat-attachments')
            .createSignedUrl(path, 3600);
        message['_attachment_url'] = signed;
      } catch (e) {
        debugPrint('Could not sign chat attachment: $e');
      }
      return message;
    }).toList());
  }

  Future<Map<String, dynamic>> deleteMessage({
    required int messageId,
    required int userId,
    required String mode,
  }) async {
    try {
      final res = await _client.rpc('delete_message', params: {
        'p_message_id': messageId,
        'p_user_id': userId,
        'p_mode': mode,
      });
      if (res is Map) {
        return Map<String, dynamic>.from(res);
      }
      return {'success': false, 'message': 'Invalid response from server'};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map> sendMessageForThread({
    required int senderId,
    required int threadUserId,
    required String message,
    String senderRole = 'member',
    int? orderId,
    String? imageUrl,
  }) async {
    try {
      final adminRes = await _client.from('users').select('id').or('role.eq.admin,role.eq.owner,email.eq.admin@urbannest.com').limit(1).maybeSingle();
      final receiverId = adminRes != null ? (adminRes['id'] as num).toInt() : 1;

      final payload = <String, dynamic>{
        'sender_id': senderId,
        'receiver_id': senderRole == 'member' ? receiverId : threadUserId,
        'thread_user_id': threadUserId,
        'message': message,
        'sender_role': senderRole,
        'is_read': false,
      };
      if (orderId != null) {
        payload['order_id'] = orderId;
      }
      if (imageUrl != null && imageUrl.isNotEmpty) {
        payload['image_url'] = imageUrl;
      }

      await _client.from('messages').insert(payload);
      return {'success': true, 'message': 'Sent'};
    } catch (e) {
      return {'success': false, 'message': 'Failed to send message: $e'};
    }
  }

  Future<List<Map<String, dynamic>>> getAdminConversations() async {
    try {
      // Avoid relying on a particular FK constraint name: older schema snapshots
      // may not have messages_thread_user_id_fkey.
      final rawMessages = await _client
          .from('messages')
          .select('*')
          .order('created_at', ascending: false);
      final messages = List<Map<String, dynamic>>.from(rawMessages as List);

      final threadIds = <int>{};
      final unreadThreadIds = <int>{};
      for (final message in messages) {
        if (message['hidden_for_staff'] == true) continue;
        final role = (message['sender_role'] ?? 'member').toString().toLowerCase();
        final rawId = message['thread_user_id'] ??
            (role == 'staff' ? message['receiver_id'] : message['sender_id']);
        final id = rawId is num ? rawId.toInt() : int.tryParse(rawId?.toString() ?? '');
        if (id != null && id > 0) {
          threadIds.add(id);
          if (role == 'member' && message['is_read'] != true && message['deleted_for_everyone'] != true) {
            unreadThreadIds.add(id);
          }
        }
      }

      final usersById = <int, Map<String, dynamic>>{};
      if (threadIds.isNotEmpty) {
        try {
          final rawUsers = await _client
              .from('users')
              .select('id, name, email')
              .inFilter('id', threadIds.toList());
          for (final rawUser in (rawUsers as List)) {
            final user = Map<String, dynamic>.from(rawUser);
            final rawId = user['id'];
            final id = rawId is num ? rawId.toInt() : int.tryParse(rawId?.toString() ?? '');
            if (id != null) usersById[id] = user;
          }
        } catch (error) {
          debugPrint('Admin conversation member lookup failed: $error');
        }
      }

      final conversations = <int, Map<String, dynamic>>{};
      for (final message in messages) {
        if (message['hidden_for_staff'] == true) continue;
        final role = (message['sender_role'] ?? 'member').toString().toLowerCase();
        final rawId = message['thread_user_id'] ??
            (role == 'staff' ? message['receiver_id'] : message['sender_id']);
        final threadUserId = rawId is num ? rawId.toInt() : int.tryParse(rawId?.toString() ?? '');
        if (threadUserId == null || threadUserId <= 0 || conversations.containsKey(threadUserId)) continue;

        final user = usersById[threadUserId] ?? const <String, dynamic>{};
        conversations[threadUserId] = {
          'thread_user_id': threadUserId,
          'name': user['name'] ?? user['email'] ?? 'Member #$threadUserId',
          'email': user['email'] ?? '',
          'last_message': message['deleted_for_everyone'] == true
              ? 'Message deleted'
              : (message['message'] ?? (message['image_url'] != null ? '[Photo]' : '')),
          'created_at': message['created_at'],
          'is_read': message['is_read'] == true,
          'sender_role': role,
          'has_unread_member_message': unreadThreadIds.contains(threadUserId),
        };
      }
      return conversations.values.toList();
    } catch (error) {
      debugPrint('Admin conversation fetch failed: $error');
      return [];
    }
  }

  // ==================== REALTIME CALLING & USER HELPERS ====================
  Future<int?> getAdminUserId() async {
    try {
      final res = await _client
          .from('users')
          .select('id')
          .eq('role', 'admin')
          .limit(1)
          .maybeSingle();
      if (res != null && res['id'] != null) {
        return (res['id'] as num).toInt();
      }
    } catch (e) {
      debugPrint('[ApiService] ERROR getting admin user ID: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> createCallRecord({
    required int callerId,
    required int calleeId,
    required String type,
  }) async {
    try {
      final res = await _client
          .from('calls')
          .insert({
            'caller_id': callerId,
            'callee_id': calleeId,
            'type': type,
            'status': 'ringing',
          })
          .select('*, caller:users!caller_id(name, email), callee:users!callee_id(name, email)')
          .single();
      return res;
    } catch (e) {
      debugPrint('[ApiService] ERROR creating call record: $e');
      return null;
    }
  }

  Future<void> updateCallRecordStatus(
    String callId,
    String status, {
    bool setStartedAt = false,
    bool setEndedAt = false,
  }) async {
    final Map<String, dynamic> updateData = {'status': status};
    if (setStartedAt) {
      updateData['started_at'] = DateTime.now().toUtc().toIso8601String();
    }
    if (setEndedAt) {
      updateData['ended_at'] = DateTime.now().toUtc().toIso8601String();
    }
    try {
      await _client.from('calls').update(updateData).eq('id', callId);
    } catch (e) {
      debugPrint('[ApiService] ERROR updating call record status: $e');
    }
  }

  Future<Map<String, dynamic>?> checkIncomingCall(int myUserId) async {
    try {
      final res = await _client
          .from('calls')
          .select('*, caller:users!caller_id(name, email)')
          .eq('callee_id', myUserId)
          .eq('status', 'ringing')
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();

      if (res != null) {
        final createdAtStr = res['created_at']?.toString() ?? '';
        if (createdAtStr.isNotEmpty) {
          final dt = DateTime.parse(createdAtStr).toLocal();
          final diff = DateTime.now().difference(dt).inSeconds;
          if (diff < 35) {
            final callerInfo = res['caller'] ?? {};
            return {
              'call_id': res['id'].toString(),
              'caller_id': (res['caller_id'] as num).toInt(),
              'callee_id': (res['callee_id'] as num).toInt(),
              'caller_name': callerInfo['name'] ?? callerInfo['email'] ?? 'User',
              'type': res['type'] ?? 'voice',
              'is_video': res['type'] == 'video',
              'status': res['status'],
            };
          }
        }
      }
    } catch (e) {
      debugPrint('[ApiService] ERROR checking incoming call: $e');
    }
    return null;
  }

  // ==================== WISHLIST METHODS ====================
  Future<bool> isProductWishlisted(int userId, int productId, {String? userEmail}) async {
    try {
      int validUserId = userId;
      if (validUserId <= 0 && userEmail != null && userEmail.isNotEmpty) {
        final u = await _client.from('users').select('id').eq('email', userEmail).maybeSingle();
        if (u != null && u['id'] != null) validUserId = (u['id'] as num).toInt();
      }
      if (validUserId <= 0) return false;

      final res = await _client
          .from('wishlist')
          .select()
          .eq('user_id', validUserId)
          .eq('product_id', productId)
          .maybeSingle();
      return res != null;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>> toggleWishlist(int userId, int productId, {String? userEmail}) async {
    try {
      int validUserId = userId;
      if (validUserId <= 0) {
        try {
          if (userEmail != null && userEmail.isNotEmpty) {
            final u = await _client.from('users').select('id').eq('email', userEmail).maybeSingle();
            if (u != null && u['id'] != null) {
              validUserId = (u['id'] as num).toInt();
            }
          }
          if (validUserId <= 0) {
            final u = await _client.from('users').select('id').limit(1).maybeSingle();
            if (u != null && u['id'] != null) {
              validUserId = (u['id'] as num).toInt();
            }
          }
        } catch (_) {}
      }

      if (validUserId <= 0) {
        return {'success': false, 'isWishlisted': false, 'message': 'Please login to update wishlist'};
      }

      final existing = await _client
          .from('wishlist')
          .select()
          .eq('user_id', validUserId)
          .eq('product_id', productId)
          .maybeSingle();

      if (existing != null) {
        await _client.from('wishlist').delete().eq('id', existing['id']);
        return {'success': true, 'isWishlisted': false, 'message': 'Removed from Wishlist'};
      } else {
        await _client.from('wishlist').insert({
          'user_id': validUserId,
          'product_id': productId,
        });
        return {'success': true, 'isWishlisted': true, 'message': 'Added to Wishlist!'};
      }
    } catch (e) {
      final errText = e.toString();
      if (errText.contains('wishlist') && (errText.contains('relation') || errText.contains('42P01') || errText.contains('does not exist'))) {
        return {'success': false, 'isWishlisted': false, 'message': 'Please run SQL script in Supabase to create wishlist table.'};
      }
      return {'success': false, 'isWishlisted': false, 'message': 'Failed to update wishlist: $e'};
    }
  }

  Future<List> getWishlist(int userId) async {
    try {
      final res = await _client
          .from('wishlist')
          .select('*, products(*, categories(name))')
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      if (res is List) {
        final List<int> wishlistIdsToRemove = [];
        final filtered = res.where((item) {
          final p = item['products'];
          if (p == null) {
            final wId = (item['id'] as num?)?.toInt();
            if (wId != null) wishlistIdsToRemove.add(wId);
            return false;
          }
          if (p['status'] == 'deleted') {
            final wId = (item['id'] as num?)?.toInt();
            if (wId != null) wishlistIdsToRemove.add(wId);
            return false;
          }
          return true;
        }).toList();

        if (wishlistIdsToRemove.isNotEmpty) {
          _client.from('wishlist').delete().inFilter('id', wishlistIdsToRemove);
        }

        return filtered;
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  // ==================== PRODUCT REVIEWS METHODS ====================
  /// Single dedicated function checking if a user has purchased a product.
  /// NOTE: To change policy to 'Delivered only', change neq('status', 'Cancelled') to eq('status', 'Delivered').
  Future<bool> hasUserPurchasedProduct(dynamic userId, int productId) async {
    try {
      final authUser = _client.auth.currentUser;
      if (authUser == null && (userId == null || userId == 0 || userId == '')) {
        return false;
      }

      // 1. Query orders for this user that are not cancelled
      var query = _client.from('orders').select('id, status');
      if (userId != null && userId != 0 && userId != '') {
        query = query.eq('user_id', userId);
      } else if (authUser != null) {
        query = query.eq('user_id', authUser.id);
      }

      final orders = await query;
      if (orders is! List || orders.isEmpty) return false;

      final activeOrderIds = orders
          .where((o) => (o['status'] ?? '').toString().trim().toLowerCase() != 'cancelled')
          .map((o) => o['id'])
          .toList();

      if (activeOrderIds.isEmpty) return false;

      // 2. Query order_items for matching productId
      final items = await _client
          .from('order_items')
          .select('id')
          .inFilter('order_id', activeOrderIds)
          .eq('product_id', productId)
          .limit(1);

      return items is List && items.isNotEmpty;
    } catch (e) {
      debugPrint('hasUserPurchasedProduct error: ${e.toString()}');
      return false;
    }
  }

  Future<List> getProductReviews(int productId) async {
    try {
      final res = await _client
          .from('reviews')
          .select('*')
          .eq('product_id', productId)
          .order('created_at', ascending: false);
      return res as List;
    } catch (e) {
      debugPrint('getProductReviews from reviews table error: $e, trying fallback product_reviews');
      try {
        final fallbackRes = await _client
            .from('product_reviews')
            .select('*, users(name, role)')
            .eq('product_id', productId)
            .order('created_at', ascending: false);
        return fallbackRes as List;
      } catch (_) {
        return [];
      }
    }
  }

  Future<Map<String, dynamic>> submitOrUpdateReview({
    required int productId,
    required String userId,
    required String username,
    required int rating,
    required String comment,
    String? existingReviewId,
  }) async {
    try {
      final Map<String, dynamic> payload = {
        'product_id': productId,
        'user_id': userId,
        'username': username,
        'rating': rating,
        'comment': comment.trim(),
      };

      if (existingReviewId != null && existingReviewId.isNotEmpty) {
        payload['id'] = existingReviewId;
      }

      // Try upsert in 'reviews' table
      try {
        await _client.from('reviews').upsert(
          payload,
          onConflict: 'product_id,user_id',
        );
      } catch (upsertErr) {
        debugPrint('Supabase reviews table upsert error: ${upsertErr.toString()}');
        // If upsert fails or table missing, try insert/update or fallback
        final errStr = upsertErr.toString();
        if (errStr.contains('relation') || errStr.contains('42P01') || errStr.contains('does not exist')) {
          // Fallback to product_reviews
          final fallbackPayload = {
            'product_id': productId,
            'rating': rating,
            'comment': comment.trim(),
            'title': '',
            'helpful_count': 0,
          };
          if (int.tryParse(userId) != null) {
            fallbackPayload['user_id'] = int.parse(userId);
          }
          await _client.from('product_reviews').insert(fallbackPayload);
        } else {
          rethrow;
        }
      }

      // Recalculate product average rating & review count
      try {
        final allReviews = await _client
            .from('reviews')
            .select('rating')
            .eq('product_id', productId);

        if (allReviews is List && allReviews.isNotEmpty) {
          double sum = 0;
          for (var r in allReviews) {
            sum += (r['rating'] as num).toDouble();
          }
          final avg = (sum / allReviews.length);
          final double roundedAvg = double.parse(avg.toStringAsFixed(1));

          await _client.from('products').update({
            'rating': roundedAvg,
            'reviews_count': allReviews.length,
          }).eq('id', productId);
        }
      } catch (avgErr) {
        debugPrint('Error updating product avg rating: $avgErr');
      }

      return {'success': true, 'message': 'Review submitted successfully!'};
    } catch (e) {
      debugPrint('submitOrUpdateReview error: ${e.toString()}');
      return {'success': false, 'message': 'Failed to submit review: ${e.toString()}'};
    }
  }

  Future<Map<String, dynamic>> deleteReview({
    required String reviewId,
    required int productId,
  }) async {
    try {
      try {
        await _client.from('reviews').delete().eq('id', reviewId);
      } catch (delErr) {
        debugPrint('Delete from reviews error: $delErr, trying fallback product_reviews');
        await _client.from('product_reviews').delete().eq('id', reviewId);
      }

      // Recalculate product rating
      try {
        final allReviews = await _client
            .from('reviews')
            .select('rating')
            .eq('product_id', productId);

        if (allReviews is List) {
          if (allReviews.isNotEmpty) {
            double sum = 0;
            for (var r in allReviews) {
              sum += (r['rating'] as num).toDouble();
            }
            final avg = (sum / allReviews.length);
            final double roundedAvg = double.parse(avg.toStringAsFixed(1));

            await _client.from('products').update({
              'rating': roundedAvg,
              'reviews_count': allReviews.length,
            }).eq('id', productId);
          } else {
            await _client.from('products').update({
              'rating': 0.0,
              'reviews_count': 0,
            }).eq('id', productId);
          }
        }
      } catch (_) {}

      return {'success': true, 'message': 'Review deleted successfully!'};
    } catch (e) {
      debugPrint('deleteReview error: ${e.toString()}');
      return {'success': false, 'message': 'Failed to delete review: ${e.toString()}'};
    }
  }

  Future<bool> markReviewHelpful(int reviewId, int currentCount) async {
    try {
      await _client
          .from('product_reviews')
          .update({'helpful_count': currentCount + 1})
          .eq('id', reviewId);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<Map> cancelOrderAndRefund(int orderId) async {
    try {
      // 1. Try Supabase RPC first for atomic transaction
      try {
        final rpcRes = await _client.rpc('cancel_order_and_restore_stock', params: {'p_order_id': orderId});
        if (rpcRes != null && rpcRes['success'] == true) {
          return {
            'success': true,
            'message': rpcRes['message'] ?? 'Order cancelled successfully and stock restored.',
            'payment_status': rpcRes['payment_status'],
          };
        }
      } catch (_) {
        // Fallback to direct queries if RPC is not deployed yet
      }

      final orderRes = await _client.from('orders').select().eq('id', orderId).single();
      final currentStatus = orderRes['status']?.toString().toLowerCase() ?? '';
      if (currentStatus == 'cancelled') {
        return {'success': false, 'message': 'Order is already cancelled'};
      }
      if (currentStatus == 'delivered') {
        return {'success': false, 'message': 'Delivered orders cannot be cancelled'};
      }

      final orderNumber = orderRes['order_number'] ?? orderId.toString();
      final paymentStatus = (orderRes['payment_status'] ?? 'paid').toString().toLowerCase();
      final orderType = (orderRes['order_type'] ?? '').toString().toLowerCase();

      final items = await _client.from('order_items').select().eq('order_id', orderId);

      // Restore product stock
      for (var item in items) {
        final productId = item['product_id'];
        final qty = (item['quantity'] as num?)?.toInt() ?? 0;
        if (productId != null && qty > 0) {
          final prodRes = await _client.from('products').select('stock').eq('id', productId).single();
          final currentStock = (prodRes['stock'] as num?)?.toInt() ?? 0;
          final restoredStock = currentStock + qty;
          await _client.from('products').update({'stock': restoredStock}).eq('id', productId);
        }
      }

      if (orderType == 'gift' || paymentStatus == 'free') {
        try {
          await _client.from('claimed_rewards').delete().eq('redeemed_order_id', orderId);
        } catch (_) {}

        await _client.from('orders').update({
          'status': 'cancelled',
          'payment_status': 'free',
        }).eq('id', orderId);

        try {
          await _client.from('order_tracking').insert({
            'order_id': orderId,
            'status': 'Cancelled',
            'description': 'Gift order cancelled. Stock restored and claim freed.',
          });
        } catch (_) {}

        return {
          'success': true,
          'message': 'Your gift order was cancelled. You can claim it again.',
          'payment_status': 'free',
        };
      }

      final paymentMethod = (orderRes['payment_method'] ?? '').toString().toLowerCase();
      final double totalAmount = (orderRes['total_amount'] as num?)?.toDouble() ?? 0.0;
      final int? userId = (orderRes['user_id'] as num?)?.toInt();

      final newPaymentStatus = (paymentStatus == 'paid') ? 'refund_required' : paymentStatus;

      // Update order status to cancelled and payment status to refund_required if paid
      final updatedOrder = await _client
          .from('orders')
          .update({
            'status': 'cancelled',
            'payment_status': newPaymentStatus,
          })
          .eq('id', orderId)
          .select('id, payment_status')
          .maybeSingle();

      if (updatedOrder == null) {
        return {
          'success': false,
          'message': 'Permission denied or order not found.',
        };
      }

      String finalPaymentStatus =
          (updatedOrder['payment_status'] ?? newPaymentStatus).toString().toLowerCase();

      // Auto-refund to wallet if payment method was Wallet and trigger didn't already refund
      if (paymentMethod.contains('wallet') &&
          userId != null &&
          totalAmount > 0 &&
          finalPaymentStatus != 'refunded') {
        try {
          final walletRes = await _client.rpc('wallet_apply', params: {
            'p_user_id': userId,
            'p_amount': totalAmount,
            'p_type': 'refund',
            'p_description': 'Refund for cancelled order #$orderNumber',
            'p_order_id': orderId,
            'p_reference': 'refund-order-$orderId',
          });
          if (walletRes is Map && walletRes['success'] == true) {
            await _client
                .from('orders')
                .update({'payment_status': 'refunded'})
                .eq('id', orderId);
            finalPaymentStatus = 'refunded';
          }
        } catch (e) {
          debugPrint('Error auto-refunding to wallet on cancellation: $e');
        }
      }

      // Record order status history
      try {
        await _client.from('order_status_history').insert({
          'order_id': orderId,
          'old_status': currentStatus,
          'new_status': 'cancelled',
          'changed_by': 'admin',
          'created_at': DateTime.now().toIso8601String(),
        });
      } catch (_) {}

      // Add order tracking
      try {
        await _client.from('order_tracking').insert({
          'order_id': orderId,
          'status': 'Cancelled',
          'description': 'Order cancelled by admin. Stock restored automatically.',
        });
      } catch (_) {}

      return {
        'success': true,
        'message': 'Order #$orderNumber cancelled and stock restored successfully.',
        'payment_status': finalPaymentStatus,
      };
    } catch (e) {
      return {'success': false, 'message': 'Failed to cancel order: $e'};
    }
  }

  Future<Map> markOrderAsRefunded(int orderId) async {
    try {
      try {
        final rpcRes = await _client.rpc('mark_order_refunded', params: {'p_order_id': orderId});
        if (rpcRes != null && rpcRes['success'] == true) {
          return {'success': true, 'message': 'Order payment marked as Refunded.'};
        }
      } catch (_) {}

      final orderRes = await _client.from('orders').select().eq('id', orderId).single();
      final paymentMethod = (orderRes['payment_method'] ?? '').toString().toLowerCase();
      final double totalAmount = (orderRes['total_amount'] as num?)?.toDouble() ?? 0.0;
      final int? userId = (orderRes['user_id'] as num?)?.toInt();
      final String orderNumber = orderRes['order_number'] ?? orderId.toString();

      await _client.from('orders').update({
        'payment_status': 'refunded',
        'refunded_at': DateTime.now().toIso8601String(),
      }).eq('id', orderId);

      // Execute wallet refund if paid via wallet
      if (paymentMethod.contains('wallet') && userId != null && totalAmount > 0) {
        try {
          await _client.rpc('wallet_apply', params: {
            'p_user_id': userId,
            'p_amount': totalAmount,
            'p_type': 'refund',
            'p_description': 'Refund for order #$orderNumber',
            'p_order_id': orderId,
            'p_reference': 'refund-order-$orderId',
          });
        } catch (e) {
          debugPrint('Error auto-refunding to wallet: $e');
        }
      }

      try {
        await _client.from('order_tracking').insert({
          'order_id': orderId,
          'status': 'Refunded',
          'description': 'Order payment marked as Refunded by admin.',
        });
      } catch (_) {}

      return {'success': true, 'message': 'Order payment marked as Refunded.'};
    } catch (e) {
      return {'success': false, 'message': 'Failed to update refund status: $e'};
    }
  }

  Future<Map<String, dynamic>> updateOrderStatus(int orderId, String newStatus, {String oldStatus = 'pending'}) async {
    final cleanOld = oldStatus.trim().toLowerCase();
    final cleanNew = newStatus.trim().toLowerCase();

    // Do NOT update if status hasn't changed
    if (cleanOld == cleanNew) {
      return {
        'success': false,
        'message': 'Status is already ${cleanNew.toUpperCase()}'
      };
    }

    try {
      final rpcRes = await _client.rpc('update_order_status', params: {
        'p_order_id': orderId,
        'p_new_status': cleanNew,
        'p_changed_by': 'admin',
      });

      if (rpcRes is Map) {
        final resMap = Map<String, dynamic>.from(rpcRes);
        if (resMap['success'] == true) {
          return {
            'success': true,
            'message': resMap['message'] ?? 'Order status updated to ${cleanNew.toUpperCase()}',
          };
        } else {
          return {
            'success': false,
            'message': resMap['message'] ?? 'Failed to update order status',
          };
        }
      }
      return {'success': false, 'message': 'Invalid response from server'};
    } catch (e) {
      final errStr = e.toString().replaceAll('PostgrestException(', '').replaceAll(')', '');
      final isMissingRpc = (e is PostgrestException && e.code == 'PGRST202') ||
          errStr.contains('Could not find the function public.update_order_status');
      if (!isMissingRpc) {
        return {'success': false, 'message': errStr};
      }

      // Fallback when the update_order_status RPC migration hasn't been run yet
      try {
        if (!const {'pending', 'processing', 'shipped', 'delivered'}.contains(cleanNew)) {
          return {'success': false, 'message': 'Invalid order status: $cleanNew'};
        }

        final updated = await _client
            .from('orders')
            .update({'status': cleanNew})
            .eq('id', orderId)
            .select('id')
            .maybeSingle();

        if (updated == null) {
          return {
            'success': false,
            'message': 'Order not found or permission denied. Please apply the update_order_status SQL migration.',
          };
        }

        try {
          await _client.from('order_status_history').insert({
            'order_id': orderId,
            'old_status': cleanOld,
            'new_status': cleanNew,
            'changed_by': 'admin',
            'created_at': DateTime.now().toIso8601String(),
          });
        } catch (_) {}

        try {
          final trackingStatus = '${cleanNew[0].toUpperCase()}${cleanNew.substring(1)}';
          await _client.from('order_tracking').insert({
            'order_id': orderId,
            'status': trackingStatus,
            'description': 'Order status updated to ${cleanNew.toUpperCase()} by admin.',
          });
        } catch (_) {}

        return {
          'success': true,
          'message': 'Order status updated to ${cleanNew.toUpperCase()}',
        };
      } catch (fallbackErr) {
        final fallbackStr = fallbackErr.toString().replaceAll('PostgrestException(', '').replaceAll(')', '');
        return {'success': false, 'message': fallbackStr};
      }
    }
  }
}
