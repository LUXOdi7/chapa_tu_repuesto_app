import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// ponytail: local-only favorites, same storage as CartStore.
/// No backend endpoint — purely client-side convenience.
class FavoritesStore extends ChangeNotifier {
  static const _key = 'ctr_favorites';

  final _storage = const FlutterSecureStorage();
  Set<int> _ids = {};

  Set<int> get ids => _ids;

  bool isFavorite(int productId) => _ids.contains(productId);

  Future<void> load() async {
    try {
      final raw = await _storage.read(key: _key);
      if (raw != null) {
        _ids = (jsonDecode(raw) as List).cast<int>().toSet();
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> toggle(int productId) async {
    _ids.contains(productId) ? _ids.remove(productId) : _ids.add(productId);
    notifyListeners();
    await _storage.write(key: _key, value: jsonEncode(_ids.toList()));
  }
}
