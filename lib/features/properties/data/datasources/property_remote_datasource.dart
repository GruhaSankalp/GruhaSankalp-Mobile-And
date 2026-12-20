import '../../../../core/config/env_config.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/repositories/property_repository.dart';
import '../models/property_model.dart';

abstract class PropertyRemoteDataSource {
  Future<PropertyLookupMaps> getLookupMaps();
  Future<PropertySearchPage> searchProperties({PropertyFilterCriteria? filter});
  Future<List<PropertyModel>> getProperties({PropertyFilterCriteria? filter});
  Future<PropertyModel> getPropertyById(String id);
  Future<List<PropertyModel>> getSimilarProperties(String id, {int limit = 4});
  Future<({String phone, String email})?> getOwnerContact(String id);
  Future<PropertyModel> createProperty(Map<String, dynamic> payload);
  Future<void> updateProperty(String id, Map<String, dynamic> payload);
  Future<void> deleteProperty(String id);

  // Saved homes (backend-synced favorites)
  Future<List<String>> getSavedPropertyIds();
  Future<void> setSaved(String propertyId, {required bool save});

  // Home aggregate
  Future<({List<PropertyModel> featured, List<PropertyModel> deals})>
      getHomeFeed({int featuredLimit = 8, int dealsLimit = 6, String? city});

  // Batch fetch by IDs (for saved/recently viewed/seller resolution)
  Future<List<PropertyModel>> batchGetProperties(List<String> ids);
}

class PropertyRemoteDataSourceImpl implements PropertyRemoteDataSource {
  final ApiClient _apiClient;
  PropertyLookupMaps? _cachedMaps;

  PropertyRemoteDataSourceImpl({required ApiClient apiClient})
      : _apiClient = apiClient;

  /// Fetches and caches `/v1/lookups/maps` so UUIDs decode to readable labels.
  @override
  Future<PropertyLookupMaps> getLookupMaps() async {
    if (_cachedMaps != null) return _cachedMaps!;
    try {
      final res = await _apiClient.get('/v1/lookups/maps');
      final raw = res.data is Map ? (res.data['data'] ?? res.data) : null;
      if (raw is Map) {
        _cachedMaps =
            PropertyLookupMaps.fromJson(Map<String, dynamic>.from(raw));
        return _cachedMaps!;
      }
    } catch (_) {
      // Missing lookup maps degrade gracefully without crashing list screens.
    }
    return const PropertyLookupMaps();
  }

  List<Map<String, dynamic>> _extractList(dynamic body) {
    final raw = (body is List)
        ? body
        : (body is Map ? (body['data'] as List? ?? const []) : const []);
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Map<String, dynamic> _buildQueryParams(PropertyFilterCriteria? filter) {
    if (filter == null) return const {};
    return {
      if (filter.query != null && filter.query!.trim().isNotEmpty)
        'q': filter.query!.trim(),
      if (filter.city != null &&
          filter.city!.trim().isNotEmpty &&
          filter.city != 'All')
        'city': filter.city!.trim(),
      if (filter.locality != null &&
          filter.locality!.trim().isNotEmpty &&
          filter.locality != 'All')
        'locality': filter.locality!.trim(),
      if (filter.propertyType != null && filter.propertyType!.trim().isNotEmpty)
        'type': filter.propertyType!.trim(),
      if (filter.purpose != null && filter.purpose!.trim().isNotEmpty)
        'purpose': filter.purpose!.trim(),
      if (filter.category != null && filter.category!.trim().isNotEmpty)
        'category': filter.category!.trim(),
      if (filter.bedrooms != null) 'bedrooms': filter.bedrooms,
      if (filter.minBhk != null) 'minBedrooms': filter.minBhk,
      if (filter.minPrice != null) 'minPrice': filter.minPrice,
      if (filter.maxPrice != null) 'maxPrice': filter.maxPrice,
      if (filter.furnishing != null && filter.furnishing!.trim().isNotEmpty)
        'furnishing': filter.furnishing!.trim(),
      if (filter.verifiedOnly == true) 'verifiedOnly': true,
      if (filter.dealsOnly == true) 'dealsOnly': true,
      if (filter.sort != null && filter.sort!.trim().isNotEmpty)
        'sort': filter.sort!.trim(),
      if (filter.page != null) 'page': filter.page,
      if (filter.pageSize != null) 'pageSize': filter.pageSize,
      if (filter.pgGender != null && filter.pgGender!.trim().isNotEmpty)
        'pgGender': filter.pgGender!.trim(),
      if (filter.pgRoomSharing != null &&
          filter.pgRoomSharing!.trim().isNotEmpty)
        'pgRoomSharing': filter.pgRoomSharing!.trim(),
      if (filter.pgFoodIncluded == true) 'pgFoodIncluded': true,
      if (filter.pgPreferredTenants != null &&
          filter.pgPreferredTenants!.trim().isNotEmpty)
        'pgPreferredTenants': filter.pgPreferredTenants!.trim(),
    };
  }

  List<PropertyModel> _applyClientExtras(
    List<PropertyModel> items,
    PropertyFilterCriteria? filter,
  ) {
    if (filter == null) return items;
    return items.where((p) {
      if (filter.minCadastralScore != null &&
          p.legalTrustScore < filter.minCadastralScore!) {
        return false;
      }
      if (filter.reraOnly == true && p.reraNumber.isEmpty) {
        return false;
      }
      if (filter.directOwnerOnly == true && !p.isDirectOwner) {
        return false;
      }
      return true;
    }).toList();
  }

  @override
  Future<PropertySearchPage> searchProperties({
    PropertyFilterCriteria? filter,
  }) async {
    try {
      final maps = await getLookupMaps();
      final response = await _apiClient.get(
        '/v1/properties',
        queryParameters: _buildQueryParams(filter),
      );

      final rawItems = _extractList(response.data)
          .map((e) => PropertyModel.fromJson(e, maps: maps))
          .toList();
      final hasExtras = filter != null &&
          ((filter.minCadastralScore != null && filter.minCadastralScore! > 0) ||
              filter.reraOnly == true ||
              filter.directOwnerOnly == true);
      final items = _applyClientExtras(rawItems, filter);

      final meta = response.data is Map ? response.data['meta'] : null;
      final page = (meta is Map ? (meta['page'] as num?)?.toInt() : null) ??
          filter?.page ??
          1;
      final pageSize =
          (meta is Map ? (meta['pageSize'] as num?)?.toInt() : null) ??
              filter?.pageSize ??
              12;
      final serverTotal = (meta is Map ? (meta['total'] as num?)?.toInt() : null) ??
          items.length;
      final total = hasExtras ? items.length : serverTotal;
      final totalPages = hasExtras
          ? (meta is Map ? (meta['totalPages'] as num?)?.toInt() : null) ?? 1
          : (meta is Map ? (meta['totalPages'] as num?)?.toInt() : null) ??
              (total == 0 ? 0 : (total / pageSize).ceil());

      return PropertySearchPage(
        items: items,
        page: page,
        pageSize: pageSize,
        total: total,
        totalPages: totalPages,
      );
    } catch (_) {
      if (!EnvConfig.current.fallbackToLocalData) rethrow;
      return const PropertySearchPage(items: []);
    }
  }

  @override
  Future<List<PropertyModel>> getProperties({
    PropertyFilterCriteria? filter,
  }) async {
    final result = await searchProperties(filter: filter);
    return result.items.cast<PropertyModel>();
  }

  @override
  Future<PropertyModel> getPropertyById(String id) async {
    final maps = await getLookupMaps();
    final response = await _apiClient.get(
      '/v1/properties/${Uri.encodeComponent(id)}',
    );
    final raw = response.data is Map
        ? (response.data['data'] ?? response.data)
        : response.data;
    if (raw is Map) {
      return PropertyModel.fromJson(
        Map<String, dynamic>.from(raw),
        maps: maps,
      );
    }
    throw Exception('Invalid property response');
  }

  @override
  Future<List<PropertyModel>> getSimilarProperties(
    String id, {
    int limit = 4,
  }) async {
    try {
      final maps = await getLookupMaps();
      final response = await _apiClient.get(
        '/v1/properties/${Uri.encodeComponent(id)}/similar',
        queryParameters: {'limit': limit},
      );
      return _extractList(response.data)
          .map((e) => PropertyModel.fromJson(e, maps: maps))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<({String phone, String email})?> getOwnerContact(String id) async {
    final response = await _apiClient.get(
      '/v1/properties/${Uri.encodeComponent(id)}/contact',
    );
    final raw = response.data is Map
        ? (response.data['data'] ?? response.data)
        : null;
    if (raw is Map) {
      return (
        phone: raw['phone']?.toString() ?? '',
        email: raw['email']?.toString() ?? '',
      );
    }
    return null;
  }

  @override
  Future<PropertyModel> createProperty(Map<String, dynamic> payload) async {
    final maps = await getLookupMaps();

    final body = Map<String, dynamic>.from(payload);
    final typeId =
        PropertyLookupMaps.findId(maps.types, body['type']?.toString());
    if (typeId != null) body['typeId'] = typeId;
    final purposeId =
        PropertyLookupMaps.findId(maps.purposes, body['purpose']?.toString());
    if (purposeId != null) body['purposeId'] = purposeId;
    final categoryId = PropertyLookupMaps.findId(
      maps.categories,
      body['category']?.toString(),
    );
    if (categoryId != null) body['categoryId'] = categoryId;
    final posId = PropertyLookupMaps.findId(
      maps.possession,
      body['possessionStatus']?.toString(),
    );
    if (posId != null) {
      body['possessionStatusId'] = posId;
    }

    final response = await _apiClient.post('/v1/properties', data: body);
    final raw = response.data is Map
        ? (response.data['data'] ?? response.data)
        : response.data;
    if (raw is Map) {
      return PropertyModel.fromJson(
        Map<String, dynamic>.from(raw),
        maps: maps,
      );
    }
    throw Exception('Unexpected response while creating property');
  }

  @override
  Future<void> updateProperty(String id, Map<String, dynamic> payload) async {
    await _apiClient.patch(
      '/v1/properties/${Uri.encodeComponent(id)}',
      data: payload,
    );
  }

  @override
  Future<void> deleteProperty(String id) async {
    await _apiClient.delete('/v1/properties/${Uri.encodeComponent(id)}');
  }

  // ── Saved homes ──────────────────────────────────────────────────────

  @override
  Future<List<String>> getSavedPropertyIds() async {
    final res = await _apiClient.get('/v1/users/me/saved');
    final list =
        (res.data is Map ? res.data['data'] as List? : res.data as List?) ?? [];
    return list
        .whereType<Map>()
        .map((e) => e['propertyId']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toList();
  }

  @override
  Future<void> setSaved(String propertyId, {required bool save}) async {
    final encoded = Uri.encodeComponent(propertyId);
    if (save) {
      await _apiClient.post('/v1/users/me/saved/$encoded', data: const {});
    } else {
      await _apiClient.delete('/v1/users/me/saved/$encoded');
    }
  }

  // ── Home aggregate ──────────────────────────────────────────────────

  @override
  Future<({List<PropertyModel> featured, List<PropertyModel> deals})>
      getHomeFeed({
    int featuredLimit = 8,
    int dealsLimit = 6,
    String? city,
  }) async {
    final maps = await getLookupMaps();
    final res = await _apiClient.get('/v1/home', queryParameters: {
      'featuredLimit': featuredLimit,
      'dealsLimit': dealsLimit,
      if (city != null && city.isNotEmpty && city != 'All') 'city': city,
    });
    final body = res.data is Map ? (res.data['data'] ?? res.data) : {};
    final featured = _extractList(body is Map ? body['featured'] : null)
        .map((e) => PropertyModel.fromJson(e, maps: maps))
        .toList();
    final deals = _extractList(body is Map ? body['deals'] : null)
        .map((e) => PropertyModel.fromJson(e, maps: maps))
        .toList();
    return (featured: featured, deals: deals);
  }

  // ── Batch fetch ─────────────────────────────────────────────────────

  @override
  Future<List<PropertyModel>> batchGetProperties(List<String> ids) async {
    if (ids.isEmpty) return [];
    final maps = await getLookupMaps();
    final res = await _apiClient.post('/v1/properties/batch', data: {
      'ids': ids,
    });
    return _extractList(res.data)
        .map((e) => PropertyModel.fromJson(e, maps: maps))
        .toList();
  }
}
