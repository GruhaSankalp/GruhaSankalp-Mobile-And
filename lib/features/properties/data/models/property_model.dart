import '../../../../core/utils/text_cleaner.dart';
import '../../../../core/config/env_config.dart';
import '../../domain/entities/property_entity.dart';

/// Holds lookup UUID/roleId → display name maps fetched from `/v1/lookups/maps`.
class PropertyLookupMaps {
  final Map<String, String> types;
  final Map<String, String> purposes;
  final Map<String, String> categories;
  final Map<String, String> statuses;
  final Map<String, String> possession;
  final Map<String, String> leadStages;
  final Map<int, String> roles;

  const PropertyLookupMaps({
    this.types = const {},
    this.purposes = const {},
    this.categories = const {},
    this.statuses = const {},
    this.possession = const {},
    this.leadStages = const {},
    this.roles = const {},
  });

  /// Finds the UUID key matching [name] (case-insensitive, ignoring spaces/hyphens).
  static String? findId(Map<String, String> map, String? name) {
    if (name == null || name.trim().isEmpty) return null;
    final target = name.toLowerCase().replaceAll(RegExp(r'[\s\-_]+'), '');
    for (final entry in map.entries) {
      final candidate =
          entry.value.toLowerCase().replaceAll(RegExp(r'[\s\-_]+'), '');
      if (candidate == target) return entry.key;
    }
    return null;
  }

  factory PropertyLookupMaps.fromJson(Map<String, dynamic> json) {
    Map<String, String> parseMap(String key) {
      final list = json[key] as List<dynamic>? ?? [];
      final out = <String, String>{};
      for (final item in list) {
        if (item is Map) {
          final id = item['id']?.toString().toLowerCase();
          final name = item['name']?.toString();
          if (id != null && name != null && name.isNotEmpty) {
            out[id] = name;
          }
        }
      }
      return out;
    }

    final rolesOut = <int, String>{};
    final rolesList = json['roles'] as List<dynamic>? ?? [];
    for (final item in rolesList) {
      if (item is Map) {
        final rawId = item['id'];
        final id = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
        final name = item['name']?.toString();
        if (id != null && name != null && name.isNotEmpty) {
          rolesOut[id] = name;
        }
      }
    }

    return PropertyLookupMaps(
      types: parseMap('propertyTypes'),
      purposes: parseMap('listingPurposes'),
      categories: parseMap('listingCategories'),
      statuses: parseMap('listingStatuses'),
      possession: parseMap('possessionStatuses'),
      leadStages: parseMap('leadStages'),
      roles: rolesOut,
    );
  }
}

class PropertyModel extends PropertyEntity {
  const PropertyModel({
    required super.id,
    required super.title,
    required super.slug,
    required super.price,
    required super.pricePerSqFt,
    super.dealPrice,
    super.dealTag,
    super.isDeal,
    super.featured,
    required super.carpetArea,
    required super.superBuiltUpArea,
    required super.bhk,
    super.bathrooms,
    super.balconies,
    super.extraRooms,
    required super.propertyType,
    super.purpose,
    super.category,
    required super.facing,
    super.furnishing,
    super.floor,
    super.totalFloors,
    super.parking,
    super.twoWheelerParking,
    super.flooringType,
    super.ageOfProperty,
    super.ownershipType,
    super.waterSupply,
    super.gatedSecurity,
    super.maintenanceFee,
    super.maintenanceInterval,
    super.securityDeposit,
    super.availableFrom,
    super.projectName,
    required super.locality,
    required super.city,
    super.address,
    super.latitude,
    super.longitude,
    super.viewCount,
    super.aiMatch,
    required super.legalTrustScore,
    required super.verificationState,
    super.verified,
    required super.reraNumber,
    required super.sroDeedNumber,
    required super.ptinNumber,
    required super.possessionStatus,
    required super.coverImageUrl,
    required super.galleryImages,
    required super.amenities,
    required super.ownerName,
    super.ownerId,
    super.ownerType,
    super.ownerVerified,
    super.ownerRating,
    super.ownerPhone,
    super.ownerEmail,
    super.isDirectOwner,
    required super.description,
    super.thirtyYearEcStatus,
    super.plotLength,
    super.plotBreadth,
    super.boundaryWall,
    super.cornerPlot,
    super.openSides,
    super.roadWidth,
    super.approvalAuthority,
    super.commercialFitout,
    super.commercialSubtype,
    super.cabins,
    super.meetingRooms,
    super.pgRoomSharing,
    super.pgFoodIncluded,
    super.noticePeriod,
    super.pgGender,
    super.pgMealType,
    super.pgMealsPerDay,
    super.pgWeeklyMenu,
    super.pgCurfewTime,
    super.pgVisitorsAllowed,
    super.pgSmokingAllowed,
    super.pgPreferredTenants,
    super.nearbyHubs,
    super.pgRoomVariants,
    super.listingStatusId,
    super.listingStatusName,
    super.createdAt,
    super.documents,
    super.reviewHistory,
  });

  /// Normalizes backend image URLs (resolves `/uploads/...` against API host).
  static String normalizeImageUrl(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    final trimmed = raw.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    if (trimmed.startsWith('/uploads/') || trimmed.startsWith('uploads/')) {
      final path = trimmed.startsWith('/') ? trimmed : '/$trimmed';
      final apiRoot = EnvConfig.current.apiBaseUrl
          .replaceAll(RegExp(r'/api/?$'), '')
          .replaceAll(RegExp(r'/+$'), '');
      return '$apiRoot$path';
    }
    return trimmed;
  }

  static num? _asNum(dynamic v) {
    if (v == null) return null;
    if (v is num) return v;
    return num.tryParse(v.toString());
  }

  static int? _asInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.round();
    return int.tryParse(v.toString());
  }

  static double? _asDouble(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString());
  }

  static String _normType(String? raw) {
    final t = (raw ?? '').trim();
    if (t.isEmpty) return 'Apartment';
    final k = t.replaceAll(RegExp(r'\s+'), '');
    switch (k) {
      case 'BuilderFloor':
        return 'Builder Floor';
      case 'CoLiving':
        return 'Co-Living';
      case 'IndependentHouse':
        return 'Independent House';
      case 'SharedFlats':
        return 'Shared Flats';
      case 'Roommates':
      case 'Roommate':
        return 'Roommate';
      default:
        if (k.toLowerCase().contains('studio') ||
            k.toLowerCase().contains('1rk')) {
          return '1RK/Studio House';
        }
        return t;
    }
  }

  static String? _normFurnishing(String? raw) {
    switch (raw) {
      case 'FullyFurnished':
      case 'Fully Furnished':
        return 'Fully Furnished';
      case 'SemiFurnished':
      case 'Semi Furnished':
        return 'Semi Furnished';
      case 'Unfurnished':
        return 'Unfurnished';
      default:
        return (raw != null && raw.trim().isNotEmpty) ? raw.trim() : null;
    }
  }

  static String _normFacing(String? raw) {
    switch (raw) {
      case 'NorthEast':
        return 'North-East';
      case 'NorthWest':
        return 'North-West';
      case 'SouthEast':
        return 'South-East';
      case 'SouthWest':
        return 'South-West';
      default:
        return (raw != null && raw.trim().isNotEmpty) ? raw.trim() : 'East';
    }
  }

  static String _normPossession(String? raw) {
    switch (raw) {
      case 'ReadyToMove':
        return 'Ready to Move';
      case 'UnderConstruction':
        return 'Under Construction';
      case 'Immediate':
        return 'Immediate';
      default:
        return (raw != null && raw.trim().isNotEmpty)
            ? raw.trim()
            : 'Ready to Move';
    }
  }

  static String _normOwnerType(String? raw) {
    if (raw == 'Builder' || raw == 'Agent' || raw == 'Owner') return raw!;
    return 'Owner';
  }

  /// Parses BOTH the canonical .NET backend DTOs (`PropertyCardDto` /
  /// `PropertyDetailDto` with nested `specification` and `owner`) AND legacy
  /// mock/camelCase fields so nothing is ever lost.
  factory PropertyModel.fromJson(
    Map<String, dynamic> json, {
    PropertyLookupMaps maps = const PropertyLookupMaps(),
  }) {
    final spec = json['specification'] is Map
        ? Map<String, dynamic>.from(json['specification'] as Map)
        : null;
    final owner = json['owner'] is Map
        ? Map<String, dynamic>.from(json['owner'] as Map)
        : null;

    // Extra rooms from specification booleans
    final extraRooms = <String>[];
    if (spec != null) {
      if (spec['poojaRoom'] == true) extraRooms.add('Pooja Room');
      if (spec['servantRoom'] == true) extraRooms.add('Servant Room');
      if (spec['studyRoom'] == true) extraRooms.add('Study Room');
      if (spec['storeRoom'] == true) extraRooms.add('Store Room');
    }

    // Images: handle both `images` (backend detail) and `galleryImages` / `coverImage`
    final rawImages = (json['images'] as List<dynamic>?)
            ?.map((e) => normalizeImageUrl(e?.toString()))
            .where((u) => u.isNotEmpty)
            .toList() ??
        (json['galleryImages'] as List<dynamic>?)
            ?.map((e) => normalizeImageUrl(e?.toString()))
            .where((u) => u.isNotEmpty)
            .toList() ??
        <String>[];

    final rawCover = json['coverImage']?.toString() ??
        json['coverImageUrl']?.toString();
    final cover = rawCover != null && rawCover.trim().isNotEmpty
        ? normalizeImageUrl(rawCover)
        : (rawImages.isNotEmpty ? rawImages.first : '');

    final gallery = rawImages.isNotEmpty
        ? rawImages.where((url) => url != cover).toList()
        : <String>[];

    // Lookup decoding
    final typeId = json['typeId']?.toString().toLowerCase();
    final purposeId = json['purposeId']?.toString().toLowerCase();
    final categoryId = json['categoryId']?.toString().toLowerCase();
    final statusId = json['listingStatusId']?.toString().toLowerCase();
    final possessionId = json['possessionStatusId']?.toString().toLowerCase();

    final typeName = _normType(
      (typeId != null ? maps.types[typeId] : null) ??
          json['propertyType']?.toString() ??
          json['type']?.toString(),
    );

    final purposeName = (purposeId != null ? maps.purposes[purposeId] : null) ??
        json['purpose']?.toString() ??
        'Buy';
    final categoryName =
        (categoryId != null ? maps.categories[categoryId] : null) ??
            json['category']?.toString() ??
            (purposeName == 'Rent' ? 'Rent' : 'Buy');

    final statusName = statusId != null ? maps.statuses[statusId] : null;
    final verified = (json['verified'] as bool?) ??
        (statusName?.toLowerCase() == 'verified') ||
        (json['verificationState']?.toString().toLowerCase() == 'verified');

    final possessionName = _normPossession(
      (possessionId != null ? maps.possession[possessionId] : null) ??
          json['possessionStatus']?.toString(),
    );

    // Owner mapping
    final ownerRoleId = _asInt(owner?['roleId']);
    final ownerType = _normOwnerType(
      (ownerRoleId != null ? maps.roles[ownerRoleId] : null) ??
          owner?['type']?.toString() ??
          json['ownerType']?.toString(),
    );
    final ownerName = owner?['name']?.toString() ??
        json['ownerName']?.toString() ??
        'Verified Owner';
    final ownerVerified =
        (owner?['verified'] as bool?) ?? (json['ownerVerified'] as bool?) ?? false;
    final isDirectOwner = (json['isDirectOwner'] as bool?) ??
        (ownerType.toLowerCase() == 'owner');

    // Area & price math
    final price = _asNum(json['price']) ?? 0;
    final dealPrice = _asNum(json['dealPrice']);
    final isDeal = (json['isDeal'] as bool?) ??
        (dealPrice != null && dealPrice > 0 && dealPrice < price);
    final superArea =
        _asNum(json['area']) ?? _asNum(json['superBuiltUpArea']) ?? 0;
    final carpetArea =
        _asNum(spec?['carpetArea']) ?? _asNum(json['carpetArea']) ?? superArea;
    final effectivePrice =
        isDeal && dealPrice != null && dealPrice > 0 ? dealPrice : price;
    final pricePerSqFt = _asNum(json['pricePerSqFt']) ??
        (superArea > 0 ? (effectivePrice / superArea).round() : 0);

    // Scores (keep real backend score; 0 when backend hasn't computed one)
    final legalScore = _asInt(json['legalClearanceScore']) ??
        _asInt(json['legalTrustScore']) ??
        0;
    final aiMatch = _asInt(json['aiMatch']) ?? legalScore;

    // Coordinates (keep 0 when absent so UI never claims a fake verified pin)
    final rawLat = _asDouble(json['latitude']);
    final rawLng = _asDouble(json['longitude']);
    final lat = (rawLat != null && !rawLat.isNaN) ? rawLat : 0.0;
    final lng = (rawLng != null && !rawLng.isNaN) ? rawLng : 0.0;

    final locality = json['locality']?.toString() ?? '';
    final city = json['city']?.toString() ?? 'Hyderabad';
    final rawAddress = TextCleaner.address(json['address']?.toString() ?? '');
    final address = rawAddress.isNotEmpty
        ? rawAddress
        : (locality.isNotEmpty ? '$locality, $city' : city);

    return PropertyModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Verified Property',
      slug: json['slug']?.toString() ?? '',
      price: price,
      pricePerSqFt: pricePerSqFt,
      dealPrice: dealPrice,
      dealTag: json['dealTag']?.toString(),
      isDeal: isDeal,
      featured: json['featured'] as bool? ?? false,
      carpetArea: carpetArea,
      superBuiltUpArea: superArea > 0 ? superArea : carpetArea,
      bhk: _asInt(json['bedrooms']) ?? _asInt(json['bhk']) ?? 0,
      bathrooms: _asInt(json['bathrooms']),
      balconies: _asInt(spec?['balconies']) ?? _asInt(json['balconies']),
      extraRooms: extraRooms,
      propertyType: typeName,
      purpose: purposeName == 'Rent' ? 'Rent' : 'Buy',
      category: categoryName,
      facing: _normFacing(
        spec?['facing']?.toString() ?? json['facing']?.toString(),
      ),
      furnishing: _normFurnishing(json['furnishing']?.toString()),
      floor: spec?['propertyFloor']?.toString() ?? json['floor']?.toString(),
      totalFloors: _asInt(spec?['totalFloors']) ?? _asInt(json['totalFloors']),
      parking: _asInt(spec?['coveredParking']) ?? _asInt(json['parking']),
      twoWheelerParking: _asInt(spec?['twoWheelerParking']),
      flooringType: spec?['flooringType']?.toString(),
      ageOfProperty: spec?['ageOfProperty']?.toString(),
      ownershipType: spec?['ownershipType']?.toString(),
      waterSupply: spec?['waterSupply']?.toString(),
      gatedSecurity: spec?['gatedSecurity'] as bool?,
      maintenanceFee: _asNum(spec?['maintenanceFee']),
      maintenanceInterval: spec?['maintenanceInterval']?.toString(),
      securityDeposit: _asNum(spec?['securityDeposit']),
      availableFrom: spec?['availableFrom']?.toString(),
      projectName: json['projectName']?.toString(),
      locality: locality,
      city: city,
      address: address,
      latitude: lat,
      longitude: lng,
      viewCount: _asInt(json['viewCount']) ?? 0,
      aiMatch: aiMatch,
      legalTrustScore: legalScore,
      verificationState:
          json['verificationState']?.toString() ?? (verified ? 'Verified' : 'In Review'),
      verified: verified,
      reraNumber:
          json['reraId']?.toString() ?? json['reraNumber']?.toString() ?? '',
      sroDeedNumber: json['sroDeedNumber']?.toString() ?? '',
      ptinNumber: json['ptinNumber']?.toString() ?? '',
      possessionStatus: possessionName,
      coverImageUrl: cover,
      galleryImages: gallery,
      amenities: (json['amenities'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .where((e) => e.trim().isNotEmpty)
              .toList() ??
          const [],
      ownerName: ownerName,
      ownerId: owner?['id']?.toString(),
      ownerType: ownerType,
      ownerVerified: ownerVerified,
      ownerRating: _asDouble(owner?['rating']) ?? 0,
      ownerPhone: owner?['phone']?.toString(),
      ownerEmail: owner?['email']?.toString(),
      isDirectOwner: isDirectOwner,
      description: TextCleaner.plain(json['description']?.toString() ?? ''),
      thirtyYearEcStatus: _asInt(json['thirtyYearEcStatus']) ?? (verified ? 100 : 0),
      plotLength: _asNum(spec?['plotLength']),
      plotBreadth: _asNum(spec?['plotBreadth']),
      boundaryWall: spec?['boundaryWall'] as bool?,
      cornerPlot: spec?['cornerPlot'] as bool?,
      openSides: _asInt(spec?['openSides']),
      roadWidth: _asNum(spec?['roadWidth']),
      approvalAuthority: spec?['approvalAuthority']?.toString(),
      commercialFitout: spec?['commercialFitout']?.toString(),
      commercialSubtype: json['commercialSubtype']?.toString(),
      cabins: _asInt(spec?['cabins']),
      meetingRooms: _asInt(spec?['meetingRooms']),
      pgRoomSharing: spec?['pgRoomSharing']?.toString(),
      pgFoodIncluded: spec?['pgFoodIncluded'] as bool?,
      noticePeriod: spec?['noticePeriod']?.toString(),
      pgGender: json['pgGender']?.toString(),
      pgMealType: spec?['pgMealType']?.toString(),
      pgMealsPerDay: _asInt(spec?['pgMealsPerDay']),
      pgWeeklyMenu: spec?['pgWeeklyMenu']?.toString(),
      pgCurfewTime: spec?['pgCurfewTime']?.toString(),
      pgVisitorsAllowed: spec?['pgVisitorsAllowed'] as bool?,
      pgSmokingAllowed: spec?['pgSmokingAllowed'] as bool?,
      pgPreferredTenants: spec?['pgPreferredTenants']?.toString(),
      nearbyHubs: spec?['nearbyHubs']?.toString(),
      pgRoomVariants: _parsePgRoomVariants(json['pgRoomVariants']),
      listingStatusId: json['listingStatusId']?.toString(),
      listingStatusName: statusName ?? json['statusName']?.toString(),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
      documents: _parseDocuments(json['documents']),
      reviewHistory: _parseReviewHistory(json['reviewHistory']),
    );
  }

  static List<PropertyReviewEvent> _parseReviewHistory(dynamic raw) {
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((e) {
      return PropertyReviewEvent(
        stage: e['stage']?.toString() ?? '',
        decision: e['decision']?.toString() ?? '',
        reason: e['reason']?.toString() ?? '',
        actorName: e['actorName']?.toString() ?? '',
        actorRole: e['actorRole']?.toString() ?? '',
        createdAt: DateTime.tryParse(e['createdAt']?.toString() ?? ''),
      );
    }).toList();
  }

  static List<PgRoomVariant> _parsePgRoomVariants(dynamic raw) {
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((e) {
      return PgRoomVariant(
        id: e['id']?.toString() ?? '',
        sharingType: e['sharingType']?.toString() ?? '',
        monthlyRent: _asNum(e['monthlyRent']) ?? 0,
        securityDeposit: _asNum(e['securityDeposit']),
        isAc: e['isAc'] as bool? ?? false,
        attachedBathroom: e['attachedBathroom'] as bool? ?? false,
        totalBeds: _asInt(e['totalBeds']) ?? 1,
        availableBeds: _asInt(e['availableBeds']) ?? 0,
      );
    }).toList();
  }

  static List<PropertyDocument> _parseDocuments(dynamic raw) {
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((e) {
      return PropertyDocument(
        id: e['id']?.toString() ?? '',
        documentType: e['documentType']?.toString() ?? '',
        fileUrl: normalizeImageUrl(e['fileUrl']?.toString()),
        uploadedAt: DateTime.tryParse(e['uploadedAt']?.toString() ?? ''),
      );
    }).toList();
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'slug': slug,
      'price': price,
      'pricePerSqFt': pricePerSqFt,
      'dealPrice': dealPrice,
      'dealTag': dealTag,
      'isDeal': isDeal,
      'featured': featured,
      'area': superBuiltUpArea,
      'carpetArea': carpetArea,
      'bedrooms': bhk,
      'bathrooms': bathrooms,
      'balconies': balconies,
      'propertyType': propertyType,
      'purpose': purpose,
      'category': category,
      'facing': facing,
      'furnishing': furnishing,
      'floor': floor,
      'totalFloors': totalFloors,
      'parking': parking,
      'projectName': projectName,
      'locality': locality,
      'city': city,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'legalClearanceScore': legalTrustScore,
      'verificationState': verificationState,
      'verified': verified,
      'reraId': reraNumber,
      'sroDeedNumber': sroDeedNumber,
      'ptinNumber': ptinNumber,
      'possessionStatus': possessionStatus,
      'coverImage': coverImageUrl,
      'images': [coverImageUrl, ...galleryImages],
      'amenities': amenities,
      'owner': {
        'id': ownerId,
        'name': ownerName,
        'verified': ownerVerified,
        'rating': ownerRating,
        'type': ownerType,
      },
      'isDirectOwner': isDirectOwner,
      'description': description,
      'thirtyYearEcStatus': thirtyYearEcStatus,
      'plotLength': plotLength,
      'plotBreadth': plotBreadth,
      'boundaryWall': boundaryWall,
      'cornerPlot': cornerPlot,
      'openSides': openSides,
      'roadWidth': roadWidth,
      'approvalAuthority': approvalAuthority,
      'commercialFitout': commercialFitout,
      'commercialSubtype': commercialSubtype,
      'cabins': cabins,
      'meetingRooms': meetingRooms,
      'pgRoomSharing': pgRoomSharing,
      'pgFoodIncluded': pgFoodIncluded,
      'noticePeriod': noticePeriod,
      'pgGender': pgGender,
      'pgMealType': pgMealType,
      'pgMealsPerDay': pgMealsPerDay,
      'pgWeeklyMenu': pgWeeklyMenu,
      'pgCurfewTime': pgCurfewTime,
      'pgVisitorsAllowed': pgVisitorsAllowed,
      'pgSmokingAllowed': pgSmokingAllowed,
      'pgPreferredTenants': pgPreferredTenants,
      'nearbyHubs': nearbyHubs,
    };
  }
}
