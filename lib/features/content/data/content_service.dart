import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';

class RoleDto {
  final int id;
  final String name;
  final String? description;
  const RoleDto({required this.id, required this.name, this.description});

  factory RoleDto.fromJson(Map<String, dynamic> j) => RoleDto(
        id: (j['id'] as num?)?.toInt() ?? 0,
        name: j['name']?.toString() ?? '',
        description: j['description']?.toString(),
      );
}

class ProjectItem {
  final String id;
  final String slug;
  final String name;
  final String city;
  final String locality;
  final String reraId;
  final String status;
  final int totalTowers;
  final int totalUnits;
  final int availableUnits;
  final num priceFrom;
  final String builderName;

  const ProjectItem({
    required this.id,
    required this.slug,
    required this.name,
    required this.city,
    required this.locality,
    required this.reraId,
    required this.status,
    required this.totalTowers,
    required this.totalUnits,
    required this.availableUnits,
    required this.priceFrom,
    required this.builderName,
  });

  factory ProjectItem.fromJson(Map<String, dynamic> j) => ProjectItem(
        id: j['id']?.toString() ?? '',
        slug: j['slug']?.toString() ?? '',
        name: j['name']?.toString() ?? 'Project',
        city: j['city']?.toString() ?? '',
        locality: j['locality']?.toString() ?? '',
        reraId: j['reraId']?.toString() ?? '',
        status: j['status']?.toString() ?? 'Upcoming',
        totalTowers: (j['totalTowers'] as num?)?.toInt() ?? 0,
        totalUnits: (j['totalUnits'] as num?)?.toInt() ?? 0,
        availableUnits: (j['availableUnits'] as num?)?.toInt() ?? 0,
        priceFrom: (j['priceFrom'] as num?) ?? num.tryParse('${j['priceFrom']}') ?? 0,
        builderName: j['builderName']?.toString() ?? 'Developer',
      );
}

class ProjectUnitItem {
  final String id;
  final String tower;
  final int floor;
  final String unitNo;
  final int bedrooms;
  final num area;
  final num price;
  final String status;

  const ProjectUnitItem({
    required this.id,
    required this.tower,
    required this.floor,
    required this.unitNo,
    required this.bedrooms,
    required this.area,
    required this.price,
    required this.status,
  });

  factory ProjectUnitItem.fromJson(Map<String, dynamic> j) => ProjectUnitItem(
        id: j['id']?.toString() ?? '',
        tower: j['tower']?.toString() ?? 'A',
        floor: (j['floor'] as num?)?.toInt() ?? 0,
        unitNo: j['unitNo']?.toString() ?? '',
        bedrooms: (j['bedrooms'] as num?)?.toInt() ?? 0,
        area: (j['area'] as num?) ?? 0,
        price: (j['price'] as num?) ?? 0,
        status: j['status']?.toString() ?? 'Available',
      );
}

class ProjectMatrixData {
  final ProjectItem project;
  final int total;
  final int available;
  final int sold;
  final num pct;
  final List<ProjectUnitItem> units;

  const ProjectMatrixData({
    required this.project,
    required this.total,
    required this.available,
    required this.sold,
    required this.pct,
    required this.units,
  });

  factory ProjectMatrixData.fromJson(Map<String, dynamic> j) {
    final abs = j['absorption'] is Map
        ? Map<String, dynamic>.from(j['absorption'] as Map)
        : const <String, dynamic>{};
    final rawUnits = (j['units'] as List?) ?? const [];
    return ProjectMatrixData(
      project: ProjectItem.fromJson(
        Map<String, dynamic>.from(j['project'] as Map? ?? const {}),
      ),
      total: (abs['total'] as num?)?.toInt() ?? 0,
      available: (abs['available'] as num?)?.toInt() ?? 0,
      sold: (abs['sold'] as num?)?.toInt() ?? 0,
      pct: (abs['pct'] as num?) ?? 0,
      units: rawUnits
          .whereType<Map>()
          .map((u) => ProjectUnitItem.fromJson(Map<String, dynamic>.from(u)))
          .toList(),
    );
  }
}

class PlanItem {
  final String id;
  final String name;
  final int roleId;
  final String roleName;
  final num price;
  final int durationDays;
  final List<String> features;

  const PlanItem({
    required this.id,
    required this.name,
    required this.roleId,
    required this.roleName,
    required this.price,
    required this.durationDays,
    required this.features,
  });

  factory PlanItem.fromJson(Map<String, dynamic> j) {
    var parsedFeatures = <String>[];
    final rawFeat = j['featuresJson']?.toString() ?? '';
    if (rawFeat.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawFeat);
        if (decoded is List) {
          parsedFeatures = decoded.map((e) => e.toString()).toList();
        }
      } catch (_) {}
    }
    return PlanItem(
      id: j['id']?.toString() ?? '',
      name: j['name']?.toString() ?? '',
      roleId: (j['roleId'] as num?)?.toInt() ?? 0,
      roleName: j['roleName']?.toString() ?? '',
      price: (j['price'] as num?) ?? num.tryParse('${j['price']}') ?? 0,
      durationDays: (j['durationDays'] as num?)?.toInt() ?? 30,
      features: parsedFeatures,
    );
  }
}

class SubscriptionItem {
  final String id;
  final String planName;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final bool isActive;

  const SubscriptionItem({
    required this.id,
    required this.planName,
    this.startsAt,
    this.endsAt,
    required this.isActive,
  });

  factory SubscriptionItem.fromJson(Map<String, dynamic> j) => SubscriptionItem(
        id: j['id']?.toString() ?? '',
        planName: j['planName']?.toString() ?? '',
        startsAt: DateTime.tryParse(j['startsAt']?.toString() ?? ''),
        endsAt: DateTime.tryParse(j['endsAt']?.toString() ?? ''),
        isActive: j['isActive'] as bool? ?? false,
      );
}

class BlogPostSummary {
  final String id;
  final String slug;
  final String title;
  final String excerpt;
  final DateTime? publishedAt;

  const BlogPostSummary({
    required this.id,
    required this.slug,
    required this.title,
    required this.excerpt,
    this.publishedAt,
  });

  factory BlogPostSummary.fromJson(Map<String, dynamic> j) => BlogPostSummary(
        id: j['id']?.toString() ?? '',
        slug: j['slug']?.toString() ?? '',
        title: j['title']?.toString() ?? '',
        excerpt: j['excerpt']?.toString() ?? '',
        publishedAt: DateTime.tryParse(j['publishedAt']?.toString() ?? ''),
      );
}

class BlogPostDetail extends BlogPostSummary {
  final String content;

  const BlogPostDetail({
    required super.id,
    required super.slug,
    required super.title,
    required super.excerpt,
    super.publishedAt,
    required this.content,
  });

  factory BlogPostDetail.fromJson(Map<String, dynamic> j) => BlogPostDetail(
        id: j['id']?.toString() ?? '',
        slug: j['slug']?.toString() ?? '',
        title: j['title']?.toString() ?? '',
        excerpt: j['excerpt']?.toString() ?? '',
        publishedAt: DateTime.tryParse(j['publishedAt']?.toString() ?? ''),
        content: j['content']?.toString() ?? '',
      );
}

class CityIntel {
  final String id;
  final String name;
  final String state;
  final int listingCount;
  final num avgRatePerSqft;
  final num growthPct;

  const CityIntel({
    required this.id,
    required this.name,
    required this.state,
    required this.listingCount,
    required this.avgRatePerSqft,
    required this.growthPct,
  });

  factory CityIntel.fromJson(Map<String, dynamic> j) => CityIntel(
        id: j['id']?.toString() ?? '',
        name: j['name']?.toString() ?? '',
        state: j['state']?.toString() ?? '',
        listingCount: (j['listingCount'] as num?)?.toInt() ?? 0,
        avgRatePerSqft: (j['avgRatePerSqft'] as num?) ?? 0,
        growthPct: (j['growthPct'] as num?) ?? 0,
      );
}

class LocalityIntel {
  final String id;
  final String city;
  final String name;
  final num avgRate;
  final num guidanceRate;
  final num appreciationPct;
  final num rentalYieldPct;
  final num livabilityScore;
  final String metroStatus;

  const LocalityIntel({
    required this.id,
    required this.city,
    required this.name,
    required this.avgRate,
    required this.guidanceRate,
    required this.appreciationPct,
    required this.rentalYieldPct,
    required this.livabilityScore,
    required this.metroStatus,
  });

  factory LocalityIntel.fromJson(Map<String, dynamic> j) => LocalityIntel(
        id: j['id']?.toString() ?? '',
        city: j['city']?.toString() ?? '',
        name: j['name']?.toString() ?? '',
        avgRate: (j['avgRate'] as num?) ?? 0,
        guidanceRate: (j['guidanceRate'] as num?) ?? 0,
        appreciationPct: (j['appreciationPct'] as num?) ?? 0,
        rentalYieldPct: (j['rentalYieldPct'] as num?) ?? 0,
        livabilityScore: (j['livabilityScore'] as num?) ?? 0,
        metroStatus: j['metroStatus']?.toString() ?? '',
      );
}

class AgentLeadItem {
  final String id;
  final String propertyId;
  final String propertyTitle;
  final String name;
  final String phone;
  final String email;
  final String message;
  final String stageId;
  final String stageName;
  final DateTime? createdAt;

  const AgentLeadItem({
    required this.id,
    required this.propertyId,
    required this.propertyTitle,
    required this.name,
    required this.phone,
    required this.email,
    required this.message,
    required this.stageId,
    required this.stageName,
    this.createdAt,
  });

  factory AgentLeadItem.fromJson(Map<String, dynamic> j) => AgentLeadItem(
        id: (j['id'] ?? j['Id'])?.toString() ?? '',
        propertyId: (j['propertyId'] ?? j['PropertyId'])?.toString() ?? '',
        propertyTitle:
            (j['propertyTitle'] ?? j['PropertyTitle'])?.toString() ?? 'Property',
        name: (j['name'] ?? j['Name'])?.toString() ?? 'Lead',
        phone: (j['phone'] ?? j['Phone'])?.toString() ?? '',
        email: (j['email'] ?? j['Email'])?.toString() ?? '',
        message: (j['message'] ?? j['Message'])?.toString() ?? '',
        stageId: (j['stageId'] ?? j['StageId'])?.toString() ?? '',
        stageName: (j['stageName'] ?? j['StageName'])?.toString() ?? 'New',
        createdAt: DateTime.tryParse(
          (j['createdAt'] ?? j['CreatedAt'])?.toString() ?? '',
        ),
      );
}

class AgentLeadsData {
  final List<AgentLeadItem> leads;
  final int activeLeads;
  final int negotiating;
  final int closed;

  const AgentLeadsData({
    required this.leads,
    required this.activeLeads,
    required this.negotiating,
    required this.closed,
  });
}

class SiteContact {
  const SiteContact({
    this.phone = '+91 98174 36891',
    this.email = 'support@gruhasankalp.com',
  });

  final String phone;
  final String email;
}

class ContentService {
  final ApiClient _client;
  ContentService({required ApiClient client}) : _client = client;

  dynamic _unwrap(dynamic body) => body is Map ? (body['data'] ?? body) : body;

  List<Map<String, dynamic>> _unwrapList(dynamic body) {
    final raw = body is List
        ? body
        : (body is Map ? (body['data'] as List? ?? const []) : const []);
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  // Roles
  Future<List<RoleDto>> getRoles({List<String>? names}) async {
    final res = await _client.get(
      '/v1/lookups/roles',
      queryParameters: {
        if (names != null && names.isNotEmpty) 'names': names.join(','),
      },
    );
    return _unwrapList(res.data).map(RoleDto.fromJson).toList();
  }

  // Projects
  Future<List<ProjectItem>> listProjects({String? city}) async {
    final res = await _client.get(
      '/v1/projects',
      queryParameters: {
        if (city != null && city.isNotEmpty && city != 'All') 'city': city,
      },
    );
    return _unwrapList(res.data).map(ProjectItem.fromJson).toList();
  }

  Future<ProjectMatrixData> getProjectMatrix(String id) async {
    final res = await _client.get(
      '/v1/projects/${Uri.encodeComponent(id)}/matrix',
    );
    return ProjectMatrixData.fromJson(
      Map<String, dynamic>.from(_unwrap(res.data) as Map),
    );
  }

  // Plans & Subscriptions
  Future<List<PlanItem>> getPlans({int? roleId, String? role}) async {
    final res = await _client.get(
      '/v1/escrow/plans',
      queryParameters: {
        if (roleId != null) 'roleId': roleId,
        if (role != null && role.isNotEmpty && role != 'All') 'role': role,
      },
    );
    return _unwrapList(res.data).map(PlanItem.fromJson).toList();
  }

  Future<SubscriptionItem> subscribe(String planId) async {
    final res = await _client.post('/v1/subscriptions', data: {'planId': planId});
    return SubscriptionItem.fromJson(
      Map<String, dynamic>.from(_unwrap(res.data) as Map),
    );
  }

  Future<SubscriptionItem?> mySubscription() async {
    final res = await _client.get('/v1/users/me/subscription');
    final raw = _unwrap(res.data);
    if (raw is Map && raw.isNotEmpty) {
      return SubscriptionItem.fromJson(Map<String, dynamic>.from(raw));
    }
    return null;
  }

  /// Admin-editable contact details, with built-in values if the server
  /// cannot be reached.
  Future<SiteContact> getSiteContact() async {
    final res = await _client.get('/v1/settings');
    final data = _unwrap(res.data);
    if (data is! Map) return const SiteContact();
    String pick(String key, String fallback) {
      final value = data[key]?.toString().trim() ?? '';
      return value.isEmpty ? fallback : value;
    }

    const d = SiteContact();
    return SiteContact(
      phone: pick('supportPhone', d.phone),
      email: pick('supportEmail', d.email),
    );
  }

  // Blog
  Future<List<BlogPostSummary>> getBlogs() async {
    final res = await _client.get('/v1/blog');
    return _unwrapList(res.data).map(BlogPostSummary.fromJson).toList();
  }

  Future<BlogPostDetail> getBlogDetail(String slug) async {
    final res = await _client.get('/v1/blog/${Uri.encodeComponent(slug)}');
    return BlogPostDetail.fromJson(
      Map<String, dynamic>.from(_unwrap(res.data) as Map),
    );
  }

  // Market Intelligence & EMI Calculator
  Future<List<CityIntel>> getCityIntel() async {
    final res = await _client.get('/v1/intelligence/cities');
    return _unwrapList(res.data).map(CityIntel.fromJson).toList();
  }

  Future<List<LocalityIntel>> getLocalityIntel({String? city}) async {
    final res = await _client.get(
      '/v1/intelligence/localities',
      queryParameters: {
        if (city != null && city.isNotEmpty && city != 'All') 'city': city,
      },
    );
    return _unwrapList(res.data).map(LocalityIntel.fromJson).toList();
  }

  Future<({num emi, num totalPayable, num totalInterest})> calculateEmi({
    required num principal,
    required num annualRate,
    required int years,
  }) async {
    final res = await _client.get(
      '/v1/intelligence/calculator/emi',
      queryParameters: {
        'principal': principal,
        'annualRate': annualRate,
        'years': years,
      },
    );
    final raw = Map<String, dynamic>.from(_unwrap(res.data) as Map);
    return (
      emi: (raw['emi'] as num?) ?? 0,
      totalPayable: (raw['totalPayable'] as num?) ?? 0,
      totalInterest: (raw['totalInterest'] as num?) ?? 0,
    );
  }

  // Support Tickets
  Future<void> createSupportTicket({
    required String name,
    required String email,
    required String subject,
    required String message,
  }) async {
    await _client.post('/v1/support/tickets', data: {
      'name': name,
      'email': email,
      'subject': subject,
      'message': message,
    });
  }

  // Agent Lead Pipeline
  Future<AgentLeadsData> getAgentLeads({String? stageId}) async {
    final res = await _client.get(
      '/v1/agent/leads',
      queryParameters: {
        if (stageId != null && stageId.isNotEmpty) 'stageId': stageId,
      },
    );
    final data = _unwrap(res.data);
    final map = data is Map ? Map<String, dynamic>.from(data) : const <String, dynamic>{};
    final rawLeads = (map['leads'] ?? map['Leads'] as List?) ?? const [];
    final leads = (rawLeads is List ? rawLeads : const [])
        .whereType<Map>()
        .map((e) => AgentLeadItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final stats = map['stats'] ?? map['Stats'];
    final sm = stats is Map ? Map<String, dynamic>.from(stats) : const <String, dynamic>{};
    return AgentLeadsData(
      leads: leads,
      activeLeads: ((sm['activeLeads'] ?? sm['ActiveLeads']) as num?)?.toInt() ?? 0,
      negotiating: ((sm['negotiating'] ?? sm['Negotiating']) as num?)?.toInt() ?? 0,
      closed: ((sm['closed'] ?? sm['Closed']) as num?)?.toInt() ?? 0,
    );
  }
}

final contentServiceProvider = Provider<ContentService>((ref) {
  return ContentService(client: ref.watch(apiClientProvider));
});

final projectsListProvider =
    FutureProvider.autoDispose.family<List<ProjectItem>, String>(
  (ref, city) => ref.watch(contentServiceProvider).listProjects(city: city),
);

final siteContactProvider = FutureProvider<SiteContact>(
  (ref) => ref.watch(contentServiceProvider).getSiteContact(),
);

final blogListProvider =
    FutureProvider.autoDispose<List<BlogPostSummary>>(
  (ref) => ref.watch(contentServiceProvider).getBlogs(),
);

final blogDetailProvider =
    FutureProvider.autoDispose.family<BlogPostDetail, String>(
  (ref, slug) => ref.watch(contentServiceProvider).getBlogDetail(slug),
);

final cityIntelProvider = FutureProvider<List<CityIntel>>((ref) async {
  try {
    return await ref.watch(contentServiceProvider).getCityIntel();
  } catch (_) {
    return const [];
  }
});

final localityIntelProvider =
    FutureProvider.autoDispose.family<List<LocalityIntel>, String>(
  (ref, city) async {
    try {
      return await ref.watch(contentServiceProvider).getLocalityIntel(city: city);
    } catch (_) {
      return const [];
    }
  },
);

final mySubscriptionProvider =
    FutureProvider.autoDispose<SubscriptionItem?>((ref) async {
  return ref.watch(contentServiceProvider).mySubscription();
});

