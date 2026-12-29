import 'package:dio/dio.dart';
import '../../../core/config/env_config.dart';
import '../../../core/network/api_client.dart';

class AiAskResponse {
  final String text;
  final List<String> propertyIds;
  final String? actionType;
  final bool requiresAuth;
  final String? authUrl;
  final List<AiRelatedUrl> relatedUrls;
  final List<AiPropertyCard> properties;
  final List<String> suggestions;

  const AiAskResponse({
    required this.text,
    this.propertyIds = const [],
    this.actionType,
    this.requiresAuth = false,
    this.authUrl,
    this.relatedUrls = const [],
    this.properties = const [],
    this.suggestions = const [],
  });

  factory AiAskResponse.fromJson(Map<String, dynamic> json) {
    return AiAskResponse(
      text: json['text']?.toString() ?? '',
      propertyIds: (json['propertyIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      actionType: json['actionType']?.toString(),
      requiresAuth: json['requiresAuth'] as bool? ?? false,
      authUrl: json['authUrl']?.toString(),
      relatedUrls: (json['relatedUrls'] as List<dynamic>?)
              ?.whereType<Map>()
              .map((e) => AiRelatedUrl.fromJson(Map<String, dynamic>.from(e)))
              .toList() ??
          const [],
      properties: (json['properties'] as List<dynamic>?)
              ?.whereType<Map>()
              .map((e) => AiPropertyCard.fromJson(Map<String, dynamic>.from(e)))
              .toList() ??
          const [],
      suggestions: (json['suggestions'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .where((s) => s.trim().isNotEmpty)
              .toList() ??
          const [],
    );
  }
}

class AiRelatedUrl {
  final String title;
  final String url;
  final String? category;
  final String? imageUrl;

  const AiRelatedUrl({
    required this.title,
    required this.url,
    this.category,
    this.imageUrl,
  });

  factory AiRelatedUrl.fromJson(Map<String, dynamic> json) => AiRelatedUrl(
        title: json['title']?.toString() ?? '',
        url: json['url']?.toString() ?? '',
        category: json['category']?.toString(),
        imageUrl: EnvConfig.resolveMediaUrl(json['imageUrl']?.toString()),
      );
}

class AiPropertyCard {
  final String id;
  final String title;
  final num price;
  final String? priceFormatted;
  final String locality;
  final String city;
  final int? bedrooms;
  final num? area;
  final String? imageUrl;
  final bool isDeal;

  const AiPropertyCard({
    required this.id,
    required this.title,
    required this.price,
    this.priceFormatted,
    required this.locality,
    required this.city,
    this.bedrooms,
    this.area,
    this.imageUrl,
    this.isDeal = false,
  });

  factory AiPropertyCard.fromJson(Map<String, dynamic> json) {
    num toNum(dynamic v) =>
        v is num ? v : (num.tryParse(v?.toString() ?? '') ?? 0);
    int? toIntOpt(dynamic v) =>
        v == null ? null : (v is num ? v.toInt() : int.tryParse('$v'));
    num? toNumOpt(dynamic v) =>
        v == null ? null : (v is num ? v : num.tryParse('$v'));

    return AiPropertyCard(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Property',
      price: toNum(json['price']),
      priceFormatted: json['priceFormatted']?.toString(),
      locality: json['locality']?.toString() ?? '',
      city: json['city']?.toString() ?? '',
      bedrooms: toIntOpt(json['bedrooms']),
      area: toNumOpt(json['area']),
      imageUrl: EnvConfig.resolveMediaUrl(
        (json['imageUrl'] ?? json['coverImage'])?.toString(),
      ),
      isDeal: json['isDeal'] as bool? ?? false,
    );
  }
}

abstract class AiRemoteDataSource {
  Future<AiAskResponse> ask(String query);

  /// Listing copy written only from [facts].
  Future<String> describeListing(String facts);
  Future<List<String>> getQuickPrompts();
}

class AiRemoteDataSourceImpl implements AiRemoteDataSource {
  final ApiClient _client;
  static const _base = '/v1/ai';

  AiRemoteDataSourceImpl({required ApiClient client}) : _client = client;

  @override
  Future<AiAskResponse> ask(String query) => _ask({'query': query});

  @override
  Future<String> describeListing(String facts) async {
    final res = await _ask({'query': facts, 'purpose': 'description'});
    // Anything else is a chat or search answer, which must never land in a listing.
    if (res.actionType != 'description' || res.text.trim().isEmpty) {
      throw const FormatException('No description returned');
    }
    return res.text.trim();
  }

  Future<AiAskResponse> _ask(Map<String, dynamic> payload) async {
    final res = await _client.post<dynamic>(
      '$_base/ask',
      data: payload,
      options: Options(receiveTimeout: const Duration(seconds: 35)),
    );
    final body = res.data;
    final inner = body is Map ? (body['data'] ?? body) : body;
    final data = inner is Map
        ? Map<String, dynamic>.from(inner)
        : <String, dynamic>{'text': inner?.toString() ?? ''};
    return AiAskResponse.fromJson(data);
  }

  @override
  Future<List<String>> getQuickPrompts() async {
    final res = await _client.get<dynamic>('$_base/quick-prompts');
    final body = res.data;
    final raw = body is List
        ? body
        : (body is Map ? (body['data'] ?? const []) : const []);
    if (raw is List) {
      return raw
          .map((e) => e.toString().trim())
          .where((s) => s.isNotEmpty)
          .toList();
    }
    return const [];
  }
}
