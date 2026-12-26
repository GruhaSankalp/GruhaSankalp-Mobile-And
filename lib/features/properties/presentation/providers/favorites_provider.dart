import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/datasources/property_remote_datasource.dart';
import '../../domain/entities/property_entity.dart';
import 'property_provider.dart';

class FavoritesNotifier extends StateNotifier<Set<String>> {
  final SecureStorageService _storage;
  final PropertyRemoteDataSource _remote;
  bool _isAuthenticated;
  bool _didInitialMerge = false;

  FavoritesNotifier(
    this._storage,
    this._remote, {
    required bool isAuthenticated,
  })  : _isAuthenticated = isAuthenticated,
        super(<String>{}) {
    _init();
  }

  void setAuthenticated(bool authed) {
    if (_isAuthenticated == authed) return;
    _isAuthenticated = authed;
    if (authed) {
      // Guest -> authenticated transition: push guest saves once, then trust server.
      syncWithServer(pushLocalFirst: true);
    } else {
      _didInitialMerge = false;
      state = <String>{}; // the stored copy is removed with the session
    }
  }

  Future<void> _init() async {
    final ids = await _storage.readStringSet(AppConstants.keyFavorites);
    if (!mounted) return;
    state = ids;
    if (_isAuthenticated) {
      await syncWithServer(pushLocalFirst: !_didInitialMerge);
    }
  }

  /// Cross-device saved sync: only pushes local IDs on first login merge;
  /// subsequent refreshes treat the server list as source of truth so items
  /// removed on web/another device are never resurrected.
  Future<void> syncWithServer({bool pushLocalFirst = false}) async {
    if (!_isAuthenticated) return;
    try {
      if (pushLocalFirst && state.isNotEmpty) {
        final local = Set<String>.from(state);
        await Future.wait(
          local.map((id) async {
            try {
              await _remote.setSaved(id, save: true);
            } catch (_) {}
          }),
        );
      }
      final serverIds = (await _remote.getSavedPropertyIds()).toSet();
      if (!mounted || !_isAuthenticated) return; // signed out meanwhile
      _didInitialMerge = true;
      state = serverIds;
      await _storage.writeStringSet(AppConstants.keyFavorites, serverIds);
    } catch (_) {
      // Keep cached set while offline.
    }
  }

  bool isFavorite(String id) => state.contains(id);

  /// Returns `true` when updated successfully, `false` if server rejected and
  /// state was reverted.
  Future<bool> toggle(String id) async {
    final wasSaved = state.contains(id);
    final next = {...state};
    if (wasSaved) {
      next.remove(id);
    } else {
      next.add(id);
    }
    state = next;
    await _storage.writeStringSet(AppConstants.keyFavorites, next);

    if (_isAuthenticated) {
      try {
        await _remote.setSaved(id, save: !wasSaved);
      } catch (_) {
        final reverted = {...state};
        if (wasSaved) {
          reverted.add(id);
        } else {
          reverted.remove(id);
        }
        if (mounted) state = reverted;
        await _storage.writeStringSet(AppConstants.keyFavorites, reverted);
        return false;
      }
    }
    return true;
  }

  Future<void> clear() async {
    final previous = Set<String>.from(state);
    state = <String>{};
    await _storage.writeStringSet(AppConstants.keyFavorites, <String>{});
    if (_isAuthenticated && previous.isNotEmpty) {
      await Future.wait(
        previous.map((id) async {
          try {
            await _remote.setSaved(id, save: false);
          } catch (_) {}
        }),
      );
    }
  }
}

final favoritesProvider =
    StateNotifierProvider<FavoritesNotifier, Set<String>>((ref) {
  final storage = ref.watch(secureStorageServiceProvider);
  final remote = ref.watch(propertyRemoteDataSourceProvider);
  final initialAuthed = ref.read(authNotifierProvider).isAuthenticated;
  final notifier = FavoritesNotifier(
    storage,
    remote,
    isAuthenticated: initialAuthed,
  );
  ref.listen<bool>(
    authNotifierProvider.select((s) => s.isAuthenticated),
    (_, next) => notifier.setAuthenticated(next),
  );
  return notifier;
});

final savedPropertiesProvider =
    FutureProvider.autoDispose<List<PropertyEntity>>((ref) async {
  final ids = ref.watch(favoritesProvider).toList();
  if (ids.isEmpty) return const [];
  final remote = ref.watch(propertyRemoteDataSourceProvider);
  return remote.batchGetProperties(ids);
});

/// Runs [clear] when the signed-in person leaves this phone's session.
void _onSignOut(Ref ref, Future<void> Function() clear) {
  ref.listen<bool>(
    authNotifierProvider.select((s) => s.isAuthenticated),
    (was, now) {
      if (was == true && !now) clear();
    },
  );
}

class CompareSetNotifier extends StateNotifier<Set<String>> {
  static const int maxCompare = 3;
  final SecureStorageService _storage;

  CompareSetNotifier(this._storage) : super(<String>{}) {
    _load();
  }

  Future<void> _load() async {
    final ids = await _storage.readStringSet(AppConstants.keyCompareSet);
    if (mounted) state = ids;
  }

  Future<bool> toggle(String id) async {
    final next = {...state};
    bool added;
    if (next.contains(id)) {
      next.remove(id);
      added = false;
    } else {
      if (next.length >= maxCompare) {
        next.remove(next.first);
      }
      next.add(id);
      added = true;
    }
    state = next;
    await _storage.writeStringSet(AppConstants.keyCompareSet, next);
    return added;
  }

  Future<void> remove(String id) async {
    if (!state.contains(id)) return;
    final next = {...state}..remove(id);
    state = next;
    await _storage.writeStringSet(AppConstants.keyCompareSet, next);
  }

  Future<void> clear() async {
    state = <String>{};
    await _storage.writeStringSet(AppConstants.keyCompareSet, <String>{});
  }
}

final compareSetProvider =
    StateNotifierProvider<CompareSetNotifier, Set<String>>((ref) {
  final storage = ref.watch(secureStorageServiceProvider);
  final notifier = CompareSetNotifier(storage);
  _onSignOut(ref, notifier.clear);
  return notifier;
});

final comparePropertiesProvider =
    FutureProvider.autoDispose<List<PropertyEntity>>((ref) async {
  final ids = ref.watch(compareSetProvider).toList();
  if (ids.isEmpty) return const [];
  final remote = ref.watch(propertyRemoteDataSourceProvider);
  return remote.batchGetProperties(ids);
});

class RecentSearchesNotifier extends StateNotifier<List<String>> {
  static const int maxEntries = 8;
  final SecureStorageService _storage;

  RecentSearchesNotifier(this._storage) : super(const []) {
    _load();
  }

  Future<void> _load() async {
    final raw = await _storage.readString(AppConstants.keyRecentSearches);
    if (raw == null || raw.isEmpty) return;
    final parts = raw.split('\u0001').where((e) => e.isNotEmpty).toList();
    if (mounted) state = parts;
  }

  Future<void> push(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;
    final next = [q, ...state.where((e) => e.toLowerCase() != q.toLowerCase())];
    if (next.length > maxEntries) {
      next.removeRange(maxEntries, next.length);
    }
    state = next;
    await _storage.writeString(
      AppConstants.keyRecentSearches,
      next.join('\u0001'),
    );
  }

  Future<void> clear() async {
    state = const [];
    await _storage.writeString(AppConstants.keyRecentSearches, '');
  }
}

final recentSearchesProvider =
    StateNotifierProvider<RecentSearchesNotifier, List<String>>((ref) {
  final storage = ref.watch(secureStorageServiceProvider);
  final notifier = RecentSearchesNotifier(storage);
  _onSignOut(ref, notifier.clear);
  return notifier;
});
