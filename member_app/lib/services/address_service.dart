import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../utils/network_error_message.dart';

class AddressService with ChangeNotifier {
  static const addressSchemaUpdateRequired = 'ADDRESS_SCHEMA_UPDATE_REQUIRED';

  String _addressFailureMessage(Object error) {
    final message = error.toString().toLowerCase();
    if (message.contains('pgrst204') ||
        message.contains('schema cache') ||
        message.contains("could not find the 'city' column")) {
      return addressSchemaUpdateRequired;
    }
    return NetworkErrorMessage.sanitizeEnglish(error);
  }

  List<Map<String, dynamic>> _addresses = [];
  bool _isLoading = false;
  String? _error;

  List<Map<String, dynamic>> get addresses => _addresses;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Map<String, dynamic>? get defaultAddress {
    if (_addresses.isEmpty) return null;
    try {
      return _addresses.firstWhere(
        (a) => a['is_default'] == true,
        orElse: () => _addresses.first,
      );
    } catch (_) {
      return _addresses.first;
    }
  }

  Future<List<Map<String, dynamic>>> fetchAddresses() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) {
        _addresses = [];
        _isLoading = false;
        notifyListeners();
        return _addresses;
      }

      // Filter by user_id so members only see their own addresses
      // Order by is_default first, then by created_at descending (newest addresses at the top)
      final res = await Supabase.instance.client
          .from('addresses')
          .select()
          .eq('user_id', user.id)
          .order('is_default', ascending: false)
          .order('created_at', ascending: false);

      _addresses = List<Map<String, dynamic>>.from(res).map((item) {
        final map = Map<String, dynamic>.from(item);
        map['street'] = map['address_line'] ?? map['street'] ?? '';
        return map;
      }).toList();
    } catch (e) {
      debugPrint('Error fetching addresses: $e');
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
    return _addresses;
  }

  Future<Map<String, dynamic>> addAddress({
    String? label,
    required String recipientName,
    required String phone,
    required String addressLine,
    required String city,
    required String state,
    required String postcode,
  }) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      return {'success': false, 'message': 'User not authenticated'};
    }

    try {
      final isFirst = _addresses.isEmpty;
      final newAddress = {
        'user_id': user.id,
        'label': (label != null && label.trim().isNotEmpty) ? label.trim() : null,
        'recipient_name': recipientName.trim(),
        'phone': phone.trim(),
        'address_line': addressLine.trim(),
        'city': city.trim(),
        'state': state.trim(),
        'postcode': postcode.trim(),
        'is_default': isFirst,
      };

      final inserted = await Supabase.instance.client
          .from('addresses')
          .insert(newAddress)
          .select()
          .single();

      final insertedMap = Map<String, dynamic>.from(inserted);
      insertedMap['street'] = insertedMap['address_line'] ?? insertedMap['street'] ?? '';

      await fetchAddresses();

      if (isFirst && insertedMap['id'] != null) {
        await setDefault(insertedMap['id'].toString());
      }

      return {'success': true, 'data': insertedMap};
    } catch (e) {
      debugPrint('Error adding address: $e');
      final errStr = e.toString();
      if (errStr.contains('MAX_3_ADDRESSES')) {
        return {
          'success': false,
          'message': 'Maximum 3 addresses reached. Please delete an address first.'
        };
      }
      final message = _addressFailureMessage(e);
      return {
        'success': false,
        'message': message == addressSchemaUpdateRequired
            ? message
            : 'Failed to add address: $message',
      };
    }
  }

  Future<Map<String, dynamic>> updateAddress(
    String id, {
    String? label,
    required String recipientName,
    required String phone,
    required String addressLine,
    required String city,
    required String state,
    required String postcode,
  }) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      return {'success': false, 'message': 'User not authenticated'};
    }

    try {
      final updateData = {
        'label': (label != null && label.trim().isNotEmpty) ? label.trim() : null,
        'recipient_name': recipientName.trim(),
        'phone': phone.trim(),
        'address_line': addressLine.trim(),
        'city': city.trim(),
        'state': state.trim(),
        'postcode': postcode.trim(),
      };

      final updated = await Supabase.instance.client
          .from('addresses')
          .update(updateData)
          .eq('id', id)
          .eq('user_id', user.id)
          .select()
          .single();

      final updatedMap = Map<String, dynamic>.from(updated);
      updatedMap['street'] = updatedMap['address_line'] ?? updatedMap['street'] ?? '';

      await fetchAddresses();
      return {'success': true, 'data': updatedMap};
    } catch (e) {
      debugPrint('Error updating address: $e');
      final message = _addressFailureMessage(e);
      return {
        'success': false,
        'message': message == addressSchemaUpdateRequired
            ? message
            : 'Failed to update address: $message',
      };
    }
  }

  Future<Map<String, dynamic>> deleteAddress(String id) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      return {'success': false, 'message': 'User not authenticated'};
    }

    try {
      final target = _addresses.firstWhere(
        (a) => a['id'].toString() == id.toString(),
        orElse: () => {},
      );
      final wasDefault = target['is_default'] == true;

      await Supabase.instance.client
          .from('addresses')
          .delete()
          .eq('id', id)
          .eq('user_id', user.id);

      await fetchAddresses();

      if (wasDefault && _addresses.isNotEmpty) {
        final remaining = List<Map<String, dynamic>>.from(_addresses);
        remaining.sort((a, b) {
          final tA = DateTime.tryParse(a['created_at']?.toString() ?? '') ?? DateTime.now();
          final tB = DateTime.tryParse(b['created_at']?.toString() ?? '') ?? DateTime.now();
          return tA.compareTo(tB);
        });
        final oldestId = remaining.first['id'].toString();
        await setDefault(oldestId);
      }

      return {'success': true};
    } catch (e) {
      debugPrint('Error deleting address: $e');
      return {'success': false, 'message': 'Failed to delete address: $e'};
    }
  }

  Future<Map<String, dynamic>> setDefault(String id) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      return {'success': false, 'message': 'User not authenticated'};
    }

    try {
      // Unset all current user's main addresses first to ensure per-user main flag isolation
      await Supabase.instance.client
          .from('addresses')
          .update({'is_default': false})
          .eq('user_id', user.id);

      // Set chosen address as main for this user
      await Supabase.instance.client
          .from('addresses')
          .update({'is_default': true})
          .eq('id', id)
          .eq('user_id', user.id);

      await fetchAddresses();
      return {'success': true};
    } catch (e) {
      debugPrint('Error setting default address: $e');
      return {'success': false, 'message': 'Failed to set main address: $e'};
    }
  }

  /// Migration helper for legacy addresses that do not have a user_id
  Future<void> migrateLegacyAddressesWithoutUserId(String targetUserId) async {
    try {
      final legacy = await Supabase.instance.client
          .from('addresses')
          .select()
          .filter('user_id', 'is', null);

      for (var item in List<Map<String, dynamic>>.from(legacy)) {
        await Supabase.instance.client
            .from('addresses')
            .update({'user_id': targetUserId})
            .eq('id', item['id']);
      }
    } catch (e) {
      debugPrint('Migration note: Failed to update legacy addresses without user_id: $e');
    }
  }
}
