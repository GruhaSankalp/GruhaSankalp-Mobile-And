import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/localities.dart';
import '../../../../core/network/api_client.dart';
import '../../../engagement/data/engagement_service.dart';
import '../../data/datasources/property_remote_datasource.dart';
import '../../data/models/property_model.dart';
import '../../data/repositories/property_repository_impl.dart';
import '../../domain/entities/property_entity.dart';
import '../../domain/repositories/property_repository.dart';
import 'app_prefs_provider.dart';

final propertyRemoteDataSourceProvider =
    Provider<PropertyRemoteDataSource>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return PropertyRemoteDataSourceImpl(apiClient: apiClient);
});

final propertyRepositoryProvider = Provider<PropertyRepository>((ref) {
  final remote = ref.watch(propertyRemoteDataSourceProvider);
  return PropertyRepositoryImpl(remoteDataSource: remote);
});

final lookupMapsProvider = FutureProvider<PropertyLookupMaps>((ref) async {
  return ref.watch(propertyRemoteDataSourceProvider).getLookupMaps();
});

// Separate Home Feed filter vs Search screen filter so filtering in Search
// never silently mutates the Home Feed.
final homeFilterProvider = StateProvider<PropertyFilterCriteria>(
  (ref) => const PropertyFilterCriteria(),
);

final homePropertiesPageProvider =
    FutureProvider.autoDispose<PropertySearchPage>((ref) async {
  final repo = ref.watch(propertyRepositoryProvider);
  final city = ref.watch(appPrefsProvider.select((p) => p.selectedCity));
  final filter = ref.watch(homeFilterProvider);
  final merged = filter.copyWith(
    city: (filter.city != null && filter.city!.isNotEmpty) ? filter.city : city,
    page: filter.page ?? 1,
    pageSize: filter.pageSize ?? 12,
  );
  return repo.searchProperties(filter: merged);
});

// Search screen filter state
final propertyFilterProvider = StateProvider<PropertyFilterCriteria>(
  (ref) => const PropertyFilterCriteria(),
);

// Server-side paginated search provider
final propertySearchPageProvider =
    FutureProvider.autoDispose<PropertySearchPage>((ref) async {
  final repo = ref.watch(propertyRepositoryProvider);
  final filter = ref.watch(propertyFilterProvider);
  return repo.searchProperties(filter: filter);
});

// Convenience list for search screen consumers
final propertiesListProvider =
    FutureProvider.autoDispose<List<PropertyEntity>>((ref) async {
  final page = await ref.watch(propertySearchPageProvider.future);
  return page.items;
});

// Single property detail provider
final propertyDetailProvider =
    FutureProvider.autoDispose.family<PropertyEntity, String>((ref, id) async {
  final repo = ref.watch(propertyRepositoryProvider);
  return repo.getPropertyById(id);
});

// Similar properties provider
final similarPropertiesProvider =
    FutureProvider.autoDispose.family<List<PropertyEntity>, String>(
  (ref, id) async {
    final repo = ref.watch(propertyRepositoryProvider);
    return repo.getSimilarProperties(id, limit: 4);
  },
);

// Selected corridor chip for home feed
final selectedCorridorProvider = StateProvider<String>((ref) => 'All');

// Home feed aggregate (featured + deals from /v1/home scoped to selected city)
final homeFeedProvider = FutureProvider.autoDispose<
    ({List<PropertyEntity> featured, List<PropertyEntity> deals})>((ref) async {
  final remote = ref.watch(propertyRemoteDataSourceProvider);
  final city = ref.watch(appPrefsProvider.select((p) => p.selectedCity));
  return remote.getHomeFeed(
    featuredLimit: 8,
    dealsLimit: 8,
    city: city == 'All' ? null : city,
  );
});

// Selected featured city tab on Home (independent from top location picker)
final featuredCityProvider = StateProvider<String>((ref) => 'Hyderabad');

final featuredByCityProvider =
    FutureProvider.autoDispose<List<PropertyEntity>>((ref) async {
  final remote = ref.watch(propertyRemoteDataSourceProvider);
  final city = ref.watch(featuredCityProvider);
  final res = await remote.getHomeFeed(
    featuredLimit: 6,
    dealsLimit: 1,
    city: city,
  );
  return res.featured;
});

// Cities & Localities master lists from backend
final citiesProvider = FutureProvider<List<String>>((ref) async {
  try {
    final list = await ref.watch(engagementServiceProvider).getCities();
    if (list.isNotEmpty) return list;
  } catch (_) {}
  return const ['Hyderabad'];
});

final localitiesProvider =
    FutureProvider.family<List<String>, String>((ref, cityName) async {
  if (cityName.trim().isEmpty || cityName == 'All') return const [];
  final known = cityName == 'Hyderabad' ? hyderabadLocalities : const <String>[];
  try {
    final live = await ref.watch(engagementServiceProvider).getLocalities(cityName);
    return {...known, ...live.map(knownLocality)}.toList();
  } catch (_) {
    return known;
  }
});
