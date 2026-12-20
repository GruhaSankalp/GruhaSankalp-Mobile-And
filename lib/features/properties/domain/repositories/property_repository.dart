import 'package:equatable/equatable.dart';
import '../entities/property_entity.dart';

class PropertyFilterCriteria extends Equatable {
  final String? query;
  final String? city;
  final String? locality;
  final String? propertyType;
  final String? purpose;
  final String? category;
  final int? bedrooms;
  final int? minBhk;
  final num? minPrice;
  final num? maxPrice;
  final String? furnishing;
  final bool? verifiedOnly;
  final bool? dealsOnly;
  final String? sort; // newest | price-low | price-high | area
  final int? page;
  final int? pageSize;
  final String? pgGender;
  final String? pgRoomSharing;
  final bool? pgFoodIncluded;
  final String? pgPreferredTenants;

  // Client-side extras (when backend doesn't expose dedicated query param)
  final int? minCadastralScore;
  final bool? reraOnly;
  final bool? directOwnerOnly;

  const PropertyFilterCriteria({
    this.query,
    this.city,
    this.locality,
    this.propertyType,
    this.purpose,
    this.category,
    this.bedrooms,
    this.minBhk,
    this.minPrice,
    this.maxPrice,
    this.furnishing,
    this.verifiedOnly,
    this.dealsOnly,
    this.sort,
    this.page,
    this.pageSize,
    this.pgGender,
    this.pgRoomSharing,
    this.pgFoodIncluded,
    this.pgPreferredTenants,
    this.minCadastralScore,
    this.reraOnly,
    this.directOwnerOnly,
  });

  PropertyFilterCriteria copyWith({
    String? query,
    String? city,
    String? locality,
    String? propertyType,
    String? purpose,
    String? category,
    int? bedrooms,
    int? minBhk,
    num? minPrice,
    num? maxPrice,
    String? furnishing,
    bool? verifiedOnly,
    bool? dealsOnly,
    String? sort,
    int? page,
    int? pageSize,
    String? pgGender,
    String? pgRoomSharing,
    bool? pgFoodIncluded,
    String? pgPreferredTenants,
    int? minCadastralScore,
    bool? reraOnly,
    bool? directOwnerOnly,
    bool clearQuery = false,
    bool clearCity = false,
    bool clearLocality = false,
    bool clearPropertyType = false,
    bool clearPurpose = false,
    bool clearCategory = false,
    bool clearBedrooms = false,
    bool clearMinBhk = false,
    bool clearPrice = false,
    bool clearFurnishing = false,
    bool clearVerifiedOnly = false,
    bool clearDealsOnly = false,
    bool clearSort = false,
    bool clearPg = false,
    bool clearScore = false,
    bool clearRera = false,
    bool clearDirectOwner = false,
  }) {
    return PropertyFilterCriteria(
      query: clearQuery ? null : (query ?? this.query),
      city: clearCity ? null : (city ?? this.city),
      locality: clearLocality ? null : (locality ?? this.locality),
      propertyType:
          clearPropertyType ? null : (propertyType ?? this.propertyType),
      purpose: clearPurpose ? null : (purpose ?? this.purpose),
      category: clearCategory ? null : (category ?? this.category),
      bedrooms: clearBedrooms ? null : (bedrooms ?? this.bedrooms),
      minBhk: clearMinBhk ? null : (minBhk ?? this.minBhk),
      minPrice: clearPrice ? null : (minPrice ?? this.minPrice),
      maxPrice: clearPrice ? null : (maxPrice ?? this.maxPrice),
      furnishing: clearFurnishing ? null : (furnishing ?? this.furnishing),
      verifiedOnly:
          clearVerifiedOnly ? null : (verifiedOnly ?? this.verifiedOnly),
      dealsOnly: clearDealsOnly ? null : (dealsOnly ?? this.dealsOnly),
      sort: clearSort ? null : (sort ?? this.sort),
      page: page ?? this.page,
      pageSize: pageSize ?? this.pageSize,
      pgGender: clearPg ? null : (pgGender ?? this.pgGender),
      pgRoomSharing: clearPg ? null : (pgRoomSharing ?? this.pgRoomSharing),
      pgFoodIncluded: clearPg ? null : (pgFoodIncluded ?? this.pgFoodIncluded),
      pgPreferredTenants:
          clearPg ? null : (pgPreferredTenants ?? this.pgPreferredTenants),
      minCadastralScore:
          clearScore ? null : (minCadastralScore ?? this.minCadastralScore),
      reraOnly: clearRera ? null : (reraOnly ?? this.reraOnly),
      directOwnerOnly:
          clearDirectOwner ? null : (directOwnerOnly ?? this.directOwnerOnly),
    );
  }

  int get activeFilterCount {
    var count = 0;
    if (city != null && city!.isNotEmpty && city != 'All') count++;
    if (locality != null && locality!.isNotEmpty && locality != 'All') count++;
    if (propertyType != null && propertyType!.isNotEmpty) count++;
    if (purpose != null && purpose!.isNotEmpty) count++;
    if (category != null && category!.isNotEmpty) count++;
    if (bedrooms != null || minBhk != null) count++;
    if (minPrice != null || maxPrice != null) count++;
    if (furnishing != null && furnishing!.isNotEmpty) count++;
    if (verifiedOnly == true) count++;
    if (dealsOnly == true) count++;
    if (pgGender != null && pgGender!.isNotEmpty) count++;
    if (pgRoomSharing != null && pgRoomSharing!.isNotEmpty) count++;
    if (pgFoodIncluded == true) count++;
    if (pgPreferredTenants != null && pgPreferredTenants!.isNotEmpty) count++;
    if (minCadastralScore != null && minCadastralScore! > 0) count++;
    if (reraOnly == true) count++;
    if (directOwnerOnly == true) count++;
    return count;
  }

  bool get hasAnyFilter =>
      (query != null && query!.trim().isNotEmpty) || activeFilterCount > 0;

  @override
  List<Object?> get props => [
        query,
        city,
        locality,
        propertyType,
        purpose,
        category,
        bedrooms,
        minBhk,
        minPrice,
        maxPrice,
        furnishing,
        verifiedOnly,
        dealsOnly,
        sort,
        page,
        pageSize,
        pgGender,
        pgRoomSharing,
        pgFoodIncluded,
        pgPreferredTenants,
        minCadastralScore,
        reraOnly,
        directOwnerOnly,
      ];
}

class PropertySearchPage {
  final List<PropertyEntity> items;
  final int page;
  final int pageSize;
  final int total;
  final int totalPages;

  const PropertySearchPage({
    required this.items,
    this.page = 1,
    this.pageSize = 12,
    this.total = 0,
    this.totalPages = 0,
  });

  bool get hasMore => page < totalPages;
}

abstract class PropertyRepository {
  Future<PropertySearchPage> searchProperties({PropertyFilterCriteria? filter});
  Future<List<PropertyEntity>> getProperties({PropertyFilterCriteria? filter});
  Future<PropertyEntity> getPropertyById(String id);
  Future<List<PropertyEntity>> getSimilarProperties(String id, {int limit = 4});
  Future<({String phone, String email})?> getOwnerContact(String id);
  Future<PropertyEntity> createProperty(Map<String, dynamic> payload);
  Future<void> updateProperty(String id, Map<String, dynamic> payload);
  Future<void> deleteProperty(String id);
  Future<List<PropertyEntity>> getTrendingCorridorProperties(String corridor);
}
