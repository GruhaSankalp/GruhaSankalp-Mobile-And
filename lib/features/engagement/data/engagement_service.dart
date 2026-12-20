import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';

class VisitItem {
  final String id;
  final String propertyId;
  final String propertyTitle;
  final String name;
  final String date;
  final String timeSlot;
  final String status;
  final String? gatePasscode;

  const VisitItem({
    required this.id,
    required this.propertyId,
    required this.propertyTitle,
    required this.name,
    required this.date,
    required this.timeSlot,
    required this.status,
    this.gatePasscode,
  });

  factory VisitItem.fromJson(Map<String, dynamic> json) {
    return VisitItem(
      id: json['id']?.toString() ?? '',
      propertyId: json['propertyId']?.toString() ?? '',
      propertyTitle: json['propertyTitle']?.toString() ?? 'Property',
      name: json['name']?.toString() ?? '',
      date: json['date']?.toString() ?? '',
      timeSlot: json['timeSlot']?.toString() ?? '',
      status: json['status']?.toString() ?? 'Confirmed',
      gatePasscode: json['gatePasscode']?.toString(),
    );
  }
}

class EnquiryItem {
  final String id;
  final String propertyId;
  final String propertyTitle;
  final String name;
  final String phone;
  final String message;
  final String stageId;
  final String stageName;
  final DateTime? createdAt;

  const EnquiryItem({
    required this.id,
    required this.propertyId,
    required this.propertyTitle,
    required this.name,
    required this.phone,
    required this.message,
    required this.stageId,
    required this.stageName,
    this.createdAt,
  });

  factory EnquiryItem.fromJson(Map<String, dynamic> json) {
    return EnquiryItem(
      id: json['id']?.toString() ?? '',
      propertyId: json['propertyId']?.toString() ?? '',
      propertyTitle: json['propertyTitle']?.toString() ?? 'Property',
      name: json['name']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      stageId: json['stageId']?.toString() ?? '',
      stageName: json['stageName']?.toString() ?? 'New',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
    );
  }
}

class AlertItem {
  final String id;
  final String city;
  final String? locality;
  final String category;
  final String? bhk;
  final DateTime? createdAt;

  const AlertItem({
    required this.id,
    required this.city,
    this.locality,
    required this.category,
    this.bhk,
    this.createdAt,
  });

  factory AlertItem.fromJson(Map<String, dynamic> json) {
    return AlertItem(
      id: json['id']?.toString() ?? '',
      city: json['city']?.toString() ?? '',
      locality: json['locality']?.toString(),
      category: json['category']?.toString() ?? 'Buy',
      bhk: json['bhk']?.toString(),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
    );
  }
}

class RecentlyViewedItem {
  final String propertyId;
  final String title;
  final num price;
  final String? cover;
  final DateTime? viewedAt;

  const RecentlyViewedItem({
    required this.propertyId,
    required this.title,
    required this.price,
    this.cover,
    this.viewedAt,
  });

  factory RecentlyViewedItem.fromJson(Map<String, dynamic> json) {
    return RecentlyViewedItem(
      propertyId: json['propertyId']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Property',
      price: (json['price'] as num?) ?? num.tryParse('${json['price']}') ?? 0,
      cover: json['cover']?.toString(),
      viewedAt: DateTime.tryParse(json['viewedAt']?.toString() ?? ''),
    );
  }
}

class NotificationItem {
  final String id;
  final String title;
  final String message;
  final String type;
  final bool isRead;
  final DateTime? createdAt;

  const NotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.isRead,
    this.createdAt,
  });

  NotificationItem copyWith({bool? isRead}) => NotificationItem(
        id: id,
        title: title,
        message: message,
        type: type,
        isRead: isRead ?? this.isRead,
        createdAt: createdAt,
      );

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    return NotificationItem(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      type: json['type']?.toString() ?? 'info',
      isRead: json['isRead'] as bool? ?? false,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
    );
  }
}

class EscrowItem {
  final String id;
  final String propertyId;
  final num amount;
  final String status;

  const EscrowItem({
    required this.id,
    required this.propertyId,
    required this.amount,
    required this.status,
  });

  factory EscrowItem.fromJson(Map<String, dynamic> json) {
    return EscrowItem(
      id: json['id']?.toString() ?? '',
      propertyId: json['propertyId']?.toString() ?? '',
      amount: (json['amount'] as num?) ?? num.tryParse('${json['amount']}') ?? 0,
      status: json['status']?.toString() ?? 'HELD',
    );
  }
}

class SellerStats {
  final int activeListings;
  final int totalViews;
  final int enquiries;
  final int visits;

  const SellerStats({
    this.activeListings = 0,
    this.totalViews = 0,
    this.enquiries = 0,
    this.visits = 0,
  });

  factory SellerStats.fromJson(Map<String, dynamic> json) {
    return SellerStats(
      activeListings: (json['activeListings'] as num?)?.toInt() ?? 0,
      totalViews: (json['totalViews'] as num?)?.toInt() ?? 0,
      enquiries: (json['enquiries'] as num?)?.toInt() ?? 0,
      visits: (json['visits'] as num?)?.toInt() ?? 0,
    );
  }
}

class SellerPropertyItem {
  final String id;
  final String slug;
  final String title;
  final num price;
  final String statusId;
  final int viewCount;
  final int enquiryCount;

  const SellerPropertyItem({
    required this.id,
    required this.slug,
    required this.title,
    required this.price,
    required this.statusId,
    required this.viewCount,
    required this.enquiryCount,
  });

  factory SellerPropertyItem.fromJson(Map<String, dynamic> json) {
    return SellerPropertyItem(
      id: json['id']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Listing',
      price: (json['price'] as num?) ?? num.tryParse('${json['price']}') ?? 0,
      statusId: json['statusId']?.toString() ?? '',
      viewCount: (json['viewCount'] as num?)?.toInt() ?? 0,
      enquiryCount: (json['enquiryCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class GeocodeResult {
  final String displayName;
  final double latitude;
  final double longitude;
  final String? type;
  final String? road;
  final String? locality;
  final String? city;
  final String? state;
  final String? postcode;

  const GeocodeResult({
    required this.displayName,
    required this.latitude,
    required this.longitude,
    this.type,
    this.road,
    this.locality,
    this.city,
    this.state,
    this.postcode,
  });

  factory GeocodeResult.fromJson(Map<String, dynamic> json) {
    double toDouble(dynamic v) =>
        v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
    return GeocodeResult(
      displayName: json['displayName']?.toString() ?? '',
      latitude: toDouble(json['latitude']),
      longitude: toDouble(json['longitude']),
      type: json['type']?.toString(),
      road: json['road']?.toString(),
      locality: json['locality']?.toString(),
      city: json['city']?.toString(),
      state: json['state']?.toString(),
      postcode: json['postcode']?.toString(),
    );
  }
}

class EngagementService {
  final ApiClient _client;

  EngagementService({required ApiClient client}) : _client = client;

  dynamic _unwrap(dynamic body) =>
      body is Map ? (body['data'] ?? body) : body;

  List<Map<String, dynamic>> _unwrapList(dynamic body) {
    final raw = body is List
        ? body
        : (body is Map ? (body['data'] as List? ?? const []) : const []);
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  // ── Visits ─────────────────────────────────────────────────────────────

  Future<VisitItem> scheduleVisit({
    required String propertyId,
    required String name,
    required String phone,
    required String email,
    required String date,
    required String timeSlot,
    required String contactMethod,
  }) async {
    final res = await _client.post('/v1/visits', data: {
      'propertyId': propertyId,
      'name': name,
      'phone': phone,
      'email': email,
      'date': date,
      'timeSlot': timeSlot,
      'contactMethod': contactMethod,
    });
    return VisitItem.fromJson(
      Map<String, dynamic>.from(_unwrap(res.data) as Map),
    );
  }

  Future<List<VisitItem>> getMyVisits() async {
    final res = await _client.get('/v1/users/me/visits');
    return _unwrapList(res.data).map(VisitItem.fromJson).toList();
  }

  Future<void> updateVisitStatus(String id, String status) async {
    await _client.patch(
      '/v1/visits/${Uri.encodeComponent(id)}',
      data: {'status': status},
    );
  }

  // ── Enquiries & Leads ──────────────────────────────────────────────────

  Future<EnquiryItem> sendEnquiry({
    required String propertyId,
    required String name,
    required String phone,
    required String email,
    required String message,
  }) async {
    final res = await _client.post('/v1/enquiries', data: {
      'propertyId': propertyId,
      'name': name,
      'phone': phone,
      'email': email,
      'message': message,
    });
    return EnquiryItem.fromJson(
      Map<String, dynamic>.from(_unwrap(res.data) as Map),
    );
  }

  Future<List<EnquiryItem>> getOwnerEnquiries({String? stageId}) async {
    final res = await _client.get(
      '/v1/owner/enquiries',
      queryParameters: {
        if (stageId != null && stageId.isNotEmpty) 'stageId': stageId,
      },
    );
    return _unwrapList(res.data).map(EnquiryItem.fromJson).toList();
  }

  Future<String> setLeadStage(String id, String stageId) async {
    final res = await _client.patch(
      '/v1/enquiries/${Uri.encodeComponent(id)}/stage',
      data: {'stageId': stageId},
    );
    final raw = _unwrap(res.data);
    return raw is Map ? (raw['stageName']?.toString() ?? '') : '';
  }

  // ── Alerts ─────────────────────────────────────────────────────────────

  Future<AlertItem> createAlert({
    required String city,
    String? locality,
    required String category,
    String? bhk,
    String? maxBudget,
  }) async {
    final res = await _client.post('/v1/alerts', data: {
      'city': city,
      if (locality != null && locality.trim().isNotEmpty)
        'locality': locality.trim(),
      'category': category,
      if (bhk != null && bhk.trim().isNotEmpty) 'bhk': bhk.trim(),
      if (maxBudget != null && maxBudget.trim().isNotEmpty)
        'maxBudget': maxBudget.trim(),
    });
    return AlertItem.fromJson(
      Map<String, dynamic>.from(_unwrap(res.data) as Map),
    );
  }

  Future<List<AlertItem>> getMyAlerts() async {
    final res = await _client.get('/v1/users/me/alerts');
    return _unwrapList(res.data).map(AlertItem.fromJson).toList();
  }

  Future<void> deleteAlert(String id) async {
    await _client.delete('/v1/users/me/alerts/${Uri.encodeComponent(id)}');
  }

  // ── Recently Viewed ────────────────────────────────────────────────────

  Future<List<RecentlyViewedItem>> getRecentlyViewed() async {
    final res = await _client.get('/v1/users/me/recently-viewed');
    return _unwrapList(res.data).map(RecentlyViewedItem.fromJson).toList();
  }

  Future<void> trackViewed(String propertyId) async {
    try {
      await _client.post(
        '/v1/users/me/recently-viewed/${Uri.encodeComponent(propertyId)}',
        data: const {},
      );
    } catch (_) {
      // Best-effort tracking only.
    }
  }

  // ── Notifications ──────────────────────────────────────────────────────

  Future<List<NotificationItem>> getNotifications({int limit = 20}) async {
    final res = await _client.get(
      '/v1/users/me/notifications',
      queryParameters: {'limit': limit.clamp(1, 50)},
    );
    return _unwrapList(res.data).map(NotificationItem.fromJson).toList();
  }

  Future<void> markNotificationRead(String id) async {
    await _client.patch(
      '/v1/users/me/notifications/${Uri.encodeComponent(id)}/read',
      data: const {},
    );
  }

  // ── Escrow & Promotions ────────────────────────────────────────────────

  Future<EscrowItem> holdTokenAdvance({
    required String propertyId,
    required num amount,
  }) async {
    final res = await _client.post('/v1/escrow/token-advance', data: {
      'propertyId': propertyId,
      'amount': amount,
    });
    return EscrowItem.fromJson(
      Map<String, dynamic>.from(_unwrap(res.data) as Map),
    );
  }

  Future<void> promoteProperty(
    String propertyId, {
    String type = 'Spotlight',
    int days = 7,
  }) async {
    await _client.post(
      '/v1/properties/${Uri.encodeComponent(propertyId)}/promote',
      data: {'type': type, 'days': days},
    );
  }

  // ── Seller Hub ─────────────────────────────────────────────────────────

  Future<SellerStats> getSellerStats() async {
    final res = await _client.get('/v1/seller/stats');
    return SellerStats.fromJson(
      Map<String, dynamic>.from(_unwrap(res.data) as Map),
    );
  }

  Future<List<SellerPropertyItem>> getSellerProperties() async {
    final res = await _client.get('/v1/seller/properties');
    return _unwrapList(res.data).map(SellerPropertyItem.fromJson).toList();
  }

  // ── Three-gate Verification ────────────────────────────────────────────

  Future<void> gate1Decision(
    String propertyId, {
    required String decision,
    required String reason,
  }) async {
    await _client.post(
      '/v1/properties/${Uri.encodeComponent(propertyId)}/gate1-decision',
      data: {'decision': decision, 'reason': reason},
    );
  }

  Future<void> gate2Decision(
    String propertyId, {
    required String decision,
    required String reason,
  }) async {
    await _client.post(
      '/v1/properties/${Uri.encodeComponent(propertyId)}/gate2-decision',
      data: {'decision': decision, 'reason': reason},
    );
  }

  Future<void> addDocuments(
    String propertyId,
    List<({String documentType, String fileUrl})> docs,
  ) async {
    await _client.post(
      '/v1/properties/${Uri.encodeComponent(propertyId)}/documents',
      data: {
        'documents': docs
            .map((d) => {'documentType': d.documentType, 'fileUrl': d.fileUrl})
            .toList(),
      },
    );
  }

  // ── Uploads ────────────────────────────────────────────────────────────

  Future<List<String>> uploadFiles(
    List<File> files, {
    String kind = 'images',
    String? propertyId,
  }) async {
    final res = await _client.uploadFiles(
      '/v1/uploads/images',
      files: files,
      fileFieldName: 'files',
      queryParameters: {
        'kind': kind,
        if (propertyId != null && propertyId.isNotEmpty)
          'propertyId': propertyId,
      },
    );
    final raw = _unwrap(res.data);
    final urls = raw is Map ? raw['urls'] : null;
    if (urls is List) {
      return urls.map((e) => e.toString()).toList();
    }
    return const [];
  }

  // ── Locations & Geocoding ──────────────────────────────────────────────

  Future<List<String>> getCities() async {
    final res = await _client.get('/v1/locations/cities');
    return _unwrapList(res.data)
        .map((e) => e['name']?.toString() ?? '')
        .where((n) => n.isNotEmpty)
        .toList();
  }

  Future<List<String>> getLocalities(String cityName) async {
    final res = await _client.get(
      '/v1/locations/localities',
      queryParameters: {'cityName': cityName},
    );
    return _unwrapList(res.data)
        .map((e) => e['name']?.toString() ?? '')
        .where((n) => n.isNotEmpty)
        .toList();
  }

  Future<List<GeocodeResult>> geocode(
    String query, {
    String? city,
    int limit = 6,
  }) async {
    if (query.trim().length < 2) return const [];
    final res = await _client.get(
      '/v1/locations/geocode',
      queryParameters: {
        'q': query.trim(),
        if (city != null && city.isNotEmpty && city != 'All') 'city': city,
        'limit': limit,
      },
    );
    return _unwrapList(res.data).map(GeocodeResult.fromJson).toList();
  }

  Future<GeocodeResult?> reverseGeocode(double lat, double lng) async {
    try {
      final res = await _client.get(
        '/v1/locations/reverse-geocode',
        queryParameters: {'lat': lat, 'lng': lng},
      );
      final raw = _unwrap(res.data);
      if (raw is Map) {
        return GeocodeResult.fromJson(Map<String, dynamic>.from(raw));
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // ── Callback ───────────────────────────────────────────────────────────

  Future<void> requestCallback({
    required String phone,
    String source = 'mobile',
  }) async {
    await _client.post('/v1/callbacks', data: {
      'phone': phone,
      'source': source,
    });
  }
}

final engagementServiceProvider = Provider<EngagementService>((ref) {
  return EngagementService(client: ref.watch(apiClientProvider));
});

final myVisitsProvider =
    FutureProvider.autoDispose<List<VisitItem>>((ref) async {
  return ref.watch(engagementServiceProvider).getMyVisits();
});

final myAlertsProvider =
    FutureProvider.autoDispose<List<AlertItem>>((ref) async {
  return ref.watch(engagementServiceProvider).getMyAlerts();
});

final myRecentlyViewedProvider =
    FutureProvider.autoDispose<List<RecentlyViewedItem>>((ref) async {
  return ref.watch(engagementServiceProvider).getRecentlyViewed();
});

final myNotificationsProvider =
    FutureProvider.autoDispose<List<NotificationItem>>((ref) async {
  return ref.watch(engagementServiceProvider).getNotifications(limit: 20);
});

final sellerStatsProvider =
    FutureProvider.autoDispose<SellerStats>((ref) async {
  return ref.watch(engagementServiceProvider).getSellerStats();
});

final sellerPropertiesProvider =
    FutureProvider.autoDispose<List<SellerPropertyItem>>((ref) async {
  return ref.watch(engagementServiceProvider).getSellerProperties();
});

final ownerEnquiriesProvider =
    FutureProvider.autoDispose<List<EnquiryItem>>((ref) async {
  return ref.watch(engagementServiceProvider).getOwnerEnquiries();
});
