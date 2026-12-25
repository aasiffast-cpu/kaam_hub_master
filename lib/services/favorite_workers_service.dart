import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists a customer's saved/favorite workers locally for quick "Book again"
/// access across app restarts.
class FavoriteWorkersService extends ChangeNotifier {
  static final FavoriteWorkersService _instance =
      FavoriteWorkersService._internal();
  factory FavoriteWorkersService() => _instance;
  FavoriteWorkersService._internal();

  static const String _prefKey = 'kaamhub_favorite_worker_ids';

  final Set<String> _favoriteIds = {};
  bool _loaded = false;

  Set<String> get favoriteIds => Set.unmodifiable(_favoriteIds);

  bool isFavorite(String workerId) => _favoriteIds.contains(workerId);

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_prefKey) ?? const [];
    _favoriteIds
      ..clear()
      ..addAll(saved);
    _loaded = true;
    notifyListeners();
  }

  /// Toggles a worker in favorites and returns the new favorite state.
  Future<bool> toggleFavorite(String workerId) async {
    await ensureLoaded();
    final added = _favoriteIds.add(workerId);
    if (!added) {
      _favoriteIds.remove(workerId);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_prefKey, _favoriteIds.toList());
    notifyListeners();
    return added;
  }
}
