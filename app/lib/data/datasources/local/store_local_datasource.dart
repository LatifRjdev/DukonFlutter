import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../domain/entities/store.dart';

/// The stores as last seen, so the app can start without a network.
///
/// Kept together with the account they belong to: the next person to sign in
/// on this phone must not be shown someone else's stores.
class StoreLocalDatasource {
  static const _key = 'store.list.v1';

  final SharedPreferences _prefs;

  StoreLocalDatasource(this._prefs);

  Future<void> save(String userId, List<Store> stores) => _prefs.setString(
        _key,
        jsonEncode({
          'userId': userId,
          'stores': [
            for (final store in stores)
              {
                'id': store.id,
                'ownerId': store.ownerId,
                'name': store.name,
                'category': store.category,
                'currency': store.currency,
                'address': store.address,
                'phone': store.phone,
                'logoUrl': store.logoUrl,
                'settings': store.settings,
                'isActive': store.isActive,
                'createdAt': store.createdAt.toUtc().toIso8601String(),
                'permissions': store.permissions,
              },
          ],
        }),
      );

  /// Null when nothing is known for [userId].
  List<Store>? read(String userId) {
    final raw = _prefs.getString(_key);
    if (raw == null) return null;
    final saved = jsonDecode(raw) as Map<String, dynamic>;
    if (saved['userId'] != userId) return null;
    return [
      for (final json in (saved['stores'] as List).cast<Map<String, dynamic>>())
        Store(
          id: json['id'] as String,
          ownerId: json['ownerId'] as String,
          name: json['name'] as String,
          category: json['category'] as String,
          currency: json['currency'] as String,
          address: json['address'] as String?,
          phone: json['phone'] as String?,
          logoUrl: json['logoUrl'] as String?,
          settings: json['settings'] as Map<String, dynamic>,
          isActive: json['isActive'] as bool,
          createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
          permissions: (json['permissions'] as List?)?.cast<String>(),
        ),
    ];
  }
}
