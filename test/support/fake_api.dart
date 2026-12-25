import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Answers every API call with sample data so screens can be laid out
/// offline. Long names and titles are deliberate: they stress the layout.
class FakeApi implements HttpClientAdapter {
  FakeApi({this.roleId = 3, this.roleName = 'Agent'});

  final int roleId;
  final String roleName;

  static Map<String, dynamic> property(String id, {bool deal = false}) => {
        'id': id,
        'slug': id,
        'title': '3BHK Premium Apartment in Arena Heights Residency, Tower B',
        'price': 12500000,
        'dealPrice': deal ? 11800000 : null,
        'isDeal': deal,
        'area': 1850,
        'carpetArea': 1420,
        'bedrooms': 3,
        'bathrooms': 3,
        'balconies': 2,
        'parking': 2,
        'floor': 11,
        'totalFloors': 24,
        'facing': 'North East',
        'furnishing': 'Semi Furnished',
        'locality': 'Financial District',
        'city': 'Hyderabad',
        'address':
            'Survey 115, Financial District, Nanakramguda, Serilingampally, Hyderabad 500032',
        'description':
            'A bright, well ventilated home close to the Outer Ring Road with a large living room, modular kitchen and two covered parking bays. Schools, hospitals and offices are within a short drive.',
        'coverImage': '',
        'images': <String>[],
        'amenities': ['Lift', 'Power Backup', 'Clubhouse', 'Swimming Pool', 'Gym', 'Security'],
        'verified': true,
        'viewCount': 1284,
        'latitude': 17.4239,
        'longitude': 78.3426,
        'reraNumber': 'P02400001234',
        'owner': {'id': 'owner-1', 'name': 'Venkata Subrahmanyam Reddy', 'verified': true, 'rating': 4.6},
      };

  static const _long = 'Ramakrishna Venkata Subrahmanyam';
  static const _title = '3BHK Premium Apartment in Arena Heights Residency';
  static const _now = '2026-12-20T10:30:00Z';

  Object? _data(String path, String method) {
    final props = [property('p1', deal: true), property('p2'), property('p3')];
    if (path.endsWith('/auth/me')) {
      return {
        'id': 'u1', 'fullName': _long, 'email': 'ramakrishna.subrahmanyam@example.com',
        'phone': '+919999999999', 'roleId': roleId, 'roleName': roleName,
        'city': 'Hyderabad', 'phoneVerified': true,
      };
    }
    if (path.endsWith('/lookups/maps')) return <String, dynamic>{};
    if (path.endsWith('/home')) return {'featured': props, 'deals': [props[0], props[1]]};
    if (path.endsWith('/properties/batch')) return props;
    if (path.endsWith('/similar')) return props;
    if (path.endsWith('/v1/properties')) return props;
    if (path.contains('/properties/')) return property('p1', deal: true);
    if (path.endsWith('/users/me/saved')) {
      return [for (final id in ['p1', 'p2', 'p3']) {'propertyId': id}];
    }
    if (path.endsWith('/locations/cities') || path.endsWith('/intelligence/cities')) {
      return [{'id': 'c1', 'name': 'Hyderabad', 'state': 'Telangana', 'listingCount': 120, 'avgRatePerSqft': 7200, 'growthPct': 8.5}];
    }
    if (path.endsWith('/locations/localities') || path.endsWith('/intelligence/localities')) {
      return [
        for (final n in ['Financial District', 'Gachibowli', 'Kokapet'])
          {'id': n, 'city': 'Hyderabad', 'name': n, 'avgRate': 7800, 'guidanceRate': 6200, 'appreciationPct': 9.2, 'rentalYieldPct': 3.4, 'metroStatus': 'Phase 2 planned'},
      ];
    }
    if (path.endsWith('/quick-prompts')) return ['2 BHK under ₹75L in Hyderabad', 'Compare top 2 BHK options'];
    if (path.endsWith('/seller/stats')) return {'activeListings': 12, 'totalViews': 48210, 'enquiries': 320, 'visits': 45};
    if (path.endsWith('/seller/properties')) {
      return [
        for (var i = 1; i <= 2; i++)
          {'id': 'p$i', 'slug': 'p$i', 'title': _title, 'price': 12500000, 'statusId': '', 'viewCount': 1284, 'enquiryCount': 32},
      ];
    }
    if (path.endsWith('/users/me/visits')) {
      return [{'id': 'visit-123456', 'propertyId': 'p1', 'propertyTitle': _title, 'name': _long, 'date': '2026-12-28', 'timeSlot': '10:00 AM - 12:00 PM', 'status': 'Confirmed', 'gatePasscode': '482913'}];
    }
    if (path.endsWith('/owner/enquiries')) {
      return [{'id': 'e1', 'propertyId': 'p1', 'propertyTitle': _title, 'name': _long, 'phone': '+919999999999', 'message': 'I am interested. Please share availability for a visit this weekend.', 'stageName': 'Negotiating', 'createdAt': _now}];
    }
    if (path.endsWith('/agent/leads')) {
      return {
        'leads': [{'id': 'l1', 'propertyId': 'p1', 'propertyTitle': _title, 'name': _long, 'phone': '+919999999999', 'email': 'ramakrishna.subrahmanyam@example.com', 'message': 'Looking for a three bedroom home near the office.', 'stageName': 'Negotiating', 'createdAt': _now}],
        'stats': {'activeLeads': 128, 'negotiating': 42, 'closed': 310},
      };
    }
    if (path.endsWith('/users/me/alerts')) {
      return [{'id': 'a1', 'city': 'Hyderabad', 'locality': 'Financial District', 'category': 'Buy', 'bhk': '3', 'createdAt': _now}];
    }
    if (path.endsWith('/users/me/recently-viewed')) {
      return [{'propertyId': 'p1', 'title': _title, 'price': 12500000, 'viewedAt': _now}];
    }
    if (path.endsWith('/users/me/notifications')) {
      return [{'id': 'n1', 'title': 'Site visit confirmed for Saturday', 'message': 'Your visit to Arena Heights is confirmed for 10 AM.', 'createdAt': _now}];
    }
    if (path.endsWith('/users/me/subscription')) {
      return {'id': 's1', 'planName': 'Professional', 'startsAt': _now, 'endsAt': '2027-03-20T10:30:00Z', 'isActive': true};
    }
    if (path.endsWith('/escrow/plans')) {
      return [{'id': 'pl1', 'name': 'Professional', 'roleId': roleId, 'roleName': roleName, 'price': 9999, 'durationDays': 365, 'featuresJson': '["priority-support","site-visits","advisor"]'}];
    }
    if (path.endsWith('/projects')) {
      return [{'id': 'pr1', 'slug': 'pr1', 'name': 'Arena Heights Residency Phase Two', 'city': 'Hyderabad', 'locality': 'Financial District', 'reraId': 'P02400001234', 'status': 'Under Construction', 'totalTowers': 6, 'totalUnits': 840, 'availableUnits': 212, 'priceFrom': 9500000, 'builderName': 'Sri Venkateswara Constructions Private Limited'}];
    }
    if (path.endsWith('/blog')) {
      return [{'id': 'b1', 'slug': 'b1', 'title': 'What to check before you pay a booking amount for a flat', 'excerpt': 'Title, approvals, encumbrance and RERA: a short checklist for buyers.', 'publishedAt': _now}];
    }
    if (path.contains('/blog/')) {
      return {'id': 'b1', 'slug': 'b1', 'title': 'What to check before you pay a booking amount', 'content': '## Title\nAsk for the chain of documents.\n\n- Encumbrance certificate\n- Tax receipts', 'publishedAt': _now};
    }
    return method == 'GET' ? <dynamic>[] : <String, dynamic>{};
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final body = {
      'success': true,
      'message': 'ok',
      'data': _data(options.uri.path, options.method),
      'meta': {'page': 1, 'pageSize': 12, 'total': 3, 'totalPages': 1},
    };
    return ResponseBody.fromString(jsonEncode(body), 200, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}
