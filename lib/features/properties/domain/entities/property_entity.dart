import 'package:equatable/equatable.dart';

class PgRoomVariant {
  final String id;
  final String sharingType;
  final num monthlyRent;
  final num? securityDeposit;
  final bool isAc;
  final bool attachedBathroom;
  final int totalBeds;
  final int availableBeds;

  const PgRoomVariant({
    required this.id,
    required this.sharingType,
    required this.monthlyRent,
    this.securityDeposit,
    this.isAc = false,
    this.attachedBathroom = false,
    this.totalBeds = 1,
    this.availableBeds = 0,
  });
}

class PropertyDocument {
  final String id;
  final String documentType;
  final String fileUrl;
  final DateTime? uploadedAt;

  const PropertyDocument({
    required this.id,
    required this.documentType,
    required this.fileUrl,
    this.uploadedAt,
  });
}

class PropertyReviewEvent {
  final String stage;
  final String decision;
  final String reason;
  final String actorName;
  final String actorRole;
  final DateTime? createdAt;

  const PropertyReviewEvent({
    required this.stage,
    required this.decision,
    required this.reason,
    required this.actorName,
    required this.actorRole,
    this.createdAt,
  });
}

/// Canonical listing status UUIDs matching backend seed & web `lookups.ts`.
abstract class ListingStatusIds {
  static const String draft = '50000000-0000-4000-8000-000000000001';
  static const String pending = '50000000-0000-4000-8000-000000000002';
  static const String verified = '50000000-0000-4000-8000-000000000003';
  static const String rejected = '50000000-0000-4000-8000-000000000004';
  static const String sold = '50000000-0000-4000-8000-000000000005';
  static const String rented = '50000000-0000-4000-8000-000000000006';
  static const String expired = '50000000-0000-4000-8000-000000000007';
}

class PropertyEntity extends Equatable {
  final String id;
  final String title;
  final String slug;
  final num price;
  final num pricePerSqFt;
  final num? dealPrice;
  final String? dealTag;
  final bool isDeal;
  final bool featured;
  final num carpetArea;
  final num superBuiltUpArea;
  final int bhk;
  final int? bathrooms;
  final int? balconies;
  final List<String> extraRooms;
  final String propertyType; // Apartment, Villa, Plot, Commercial, PG, etc.
  final String purpose; // Buy | Rent
  final String category; // Buy | Rent | PG | Commercial | Plots
  final String facing;
  final String? furnishing;
  final String? floor;
  final int? totalFloors;
  final int? parking;
  final int? twoWheelerParking;
  final String? flooringType;
  final String? ageOfProperty;
  final String? ownershipType;
  final String? waterSupply;
  final bool? gatedSecurity;
  final num? maintenanceFee;
  final String? maintenanceInterval;
  final num? securityDeposit;
  final String? availableFrom;
  final String? projectName;
  final String locality;
  final String city;
  final String address;
  final double latitude;
  final double longitude;
  final int viewCount;
  final int aiMatch;
  final int legalTrustScore; // 0-100
  final String verificationState; // Verified, In Review, Flagged
  final bool verified;
  final String reraNumber;
  final String sroDeedNumber;
  final String ptinNumber;
  final String possessionStatus;
  final String coverImageUrl;
  final List<String> galleryImages;
  final List<String> amenities;
  final String ownerName;
  final String? ownerId;
  final String ownerType; // Owner | Agent | Builder
  final bool ownerVerified;
  final double ownerRating;
  final String? ownerPhone;
  final String? ownerEmail;
  final bool isDirectOwner;
  final String description;
  final int thirtyYearEcStatus; // 100 for clean

  // Plot / Land specific
  final num? plotLength;
  final num? plotBreadth;
  final bool? boundaryWall;
  final bool? cornerPlot;
  final int? openSides;
  final num? roadWidth;
  final String? approvalAuthority;

  // Commercial specific
  final String? commercialFitout;
  final String? commercialSubtype;
  final int? cabins;
  final int? meetingRooms;

  // PG / Co-Living specific
  final String? pgRoomSharing;
  final bool? pgFoodIncluded;
  final String? noticePeriod;
  final String? pgGender;
  final String? pgMealType;
  final int? pgMealsPerDay;
  final String? pgWeeklyMenu;
  final String? pgCurfewTime;
  final bool? pgVisitorsAllowed;
  final bool? pgSmokingAllowed;
  final String? pgPreferredTenants;
  final String? nearbyHubs;
  final List<PgRoomVariant> pgRoomVariants;

  // Documents & verification history
  final String? listingStatusId;
  final String? listingStatusName;
  final DateTime? createdAt;
  final List<PropertyDocument> documents;
  final List<PropertyReviewEvent> reviewHistory;

  const PropertyEntity({
    required this.id,
    required this.title,
    required this.slug,
    required this.price,
    required this.pricePerSqFt,
    this.dealPrice,
    this.dealTag,
    this.isDeal = false,
    this.featured = false,
    required this.carpetArea,
    required this.superBuiltUpArea,
    required this.bhk,
    this.bathrooms,
    this.balconies,
    this.extraRooms = const [],
    required this.propertyType,
    this.purpose = 'Buy',
    this.category = 'Buy',
    required this.facing,
    this.furnishing,
    this.floor,
    this.totalFloors,
    this.parking,
    this.twoWheelerParking,
    this.flooringType,
    this.ageOfProperty,
    this.ownershipType,
    this.waterSupply,
    this.gatedSecurity,
    this.maintenanceFee,
    this.maintenanceInterval,
    this.securityDeposit,
    this.availableFrom,
    this.projectName,
    required this.locality,
    required this.city,
    this.address = '',
    this.latitude = 0,
    this.longitude = 0,
    this.viewCount = 0,
    this.aiMatch = 0,
    required this.legalTrustScore,
    required this.verificationState,
    this.verified = false,
    required this.reraNumber,
    required this.sroDeedNumber,
    required this.ptinNumber,
    required this.possessionStatus,
    required this.coverImageUrl,
    required this.galleryImages,
    required this.amenities,
    required this.ownerName,
    this.ownerId,
    this.ownerType = 'Owner',
    this.ownerVerified = false,
    this.ownerRating = 0,
    this.ownerPhone,
    this.ownerEmail,
    this.isDirectOwner = true,
    required this.description,
    this.thirtyYearEcStatus = 0,
    this.plotLength,
    this.plotBreadth,
    this.boundaryWall,
    this.cornerPlot,
    this.openSides,
    this.roadWidth,
    this.approvalAuthority,
    this.commercialFitout,
    this.commercialSubtype,
    this.cabins,
    this.meetingRooms,
    this.pgRoomSharing,
    this.pgFoodIncluded,
    this.noticePeriod,
    this.pgGender,
    this.pgMealType,
    this.pgMealsPerDay,
    this.pgWeeklyMenu,
    this.pgCurfewTime,
    this.pgVisitorsAllowed,
    this.pgSmokingAllowed,
    this.pgPreferredTenants,
    this.nearbyHubs,
    this.pgRoomVariants = const [],
    this.listingStatusId,
    this.listingStatusName,
    this.createdAt,
    this.documents = const [],
    this.reviewHistory = const [],
  });

  /// Effective selling/renting price (dealPrice if active deal, else price).
  num get effectivePrice =>
      isDeal && dealPrice != null && dealPrice! > 0 ? dealPrice! : price;

  /// Full human-readable location string.
  String get fullAddress {
    if (address.trim().isNotEmpty) return address.trim();
    if (locality.trim().isNotEmpty) return '$locality, $city';
    return city;
  }

  /// Formatted floor label mirroring the web's PropertyDetailClient.
  String get formattedFloor {
    if (floor == null || floor!.trim().isEmpty) {
      return totalFloors != null ? 'Total $totalFloors Floors' : 'Ground Floor';
    }
    final fl = floor!.trim();
    if (fl.toLowerCase().contains('of')) return fl;
    if (totalFloors != null) return '$fl of $totalFloors Floors';
    return fl;
  }

  /// True when coordinates are valid non-zero GPS coordinates.
  bool get hasValidCoordinates =>
      latitude != 0 &&
      longitude != 0 &&
      !latitude.isNaN &&
      !longitude.isNaN;

  @override
  List<Object?> get props => [
        id,
        title,
        slug,
        price,
        dealPrice,
        isDeal,
        featured,
        verified,
        carpetArea,
        superBuiltUpArea,
        bhk,
        bathrooms,
        locality,
        city,
        address,
        latitude,
        longitude,
        legalTrustScore,
        verificationState,
        listingStatusId,
        viewCount,
        coverImageUrl,
        amenities,
        documents,
        reviewHistory,
        pgRoomVariants,
      ];
}
