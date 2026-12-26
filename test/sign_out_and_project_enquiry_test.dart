import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gruhasankalp_mobile/app/router/app_router.dart';
import 'package:gruhasankalp_mobile/core/constants/app_constants.dart';
import 'package:gruhasankalp_mobile/core/constants/localities.dart';
import 'package:gruhasankalp_mobile/core/network/api_client.dart';
import 'package:gruhasankalp_mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:gruhasankalp_mobile/features/properties/presentation/providers/favorites_provider.dart';
import 'package:gruhasankalp_mobile/main.dart';

import 'support/fake_api.dart';

/// FakeApi plus one project with an open unit, remembering what was enquired.
class _Api extends FakeApi {
  Map<String, dynamic>? enquiry;

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    Object? data;
    if (options.uri.path.endsWith('/matrix')) {
      data = {
        'project': {'id': 'pr1', 'name': 'Arena'},
        'absorption': {'total': 2, 'available': 1, 'sold': 1, 'pct': 50},
        'units': [
          {'id': 'u1', 'tower': 'A', 'floor': 3, 'unitNo': '302', 'bedrooms': 2, 'area': 1200, 'price': 7500000, 'status': 'Available'},
          {'id': 'u2', 'tower': 'A', 'floor': 4, 'unitNo': '402', 'bedrooms': 2, 'area': 1200, 'price': 7500000, 'status': 'Sold'},
        ],
      };
    } else if (options.uri.path.endsWith('/v1/enquiries')) {
      enquiry = Map<String, dynamic>.from(options.data as Map);
      data = {'id': 'e9', 'propertyId': null, 'projectId': 'pr1', 'propertyTitle': 'Arena', 'stageName': 'New'};
    } else {
      return super.fetch(options, requestStream, cancelFuture);
    }
    return ResponseBody.fromString(
      jsonEncode({'success': true, 'data': data}),
      200,
      headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
    );
  }
}

ProviderContainer _container(_Api api) => ProviderContainer(overrides: [
      dioProvider.overrideWith((ref) =>
          Dio(BaseOptions(baseUrl: 'http://test.local/api'))..httpClientAdapter = api),
    ]);

/// The default test font is far wider than the app's own.
Future<void> _loadFonts() async {
  final loader = FontLoader('Inter');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    final bytes = File('assets/fonts/Inter-$w.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

void main() {
  setUpAll(_loadFonts);

  const signedIn = {
    AppConstants.keyAccessToken: 'test-token',
    AppConstants.keyRefreshToken: 'test-refresh',
    AppConstants.keyHasSeenOnboarding: 'true',
    AppConstants.keyFavorites: 'p1',
    AppConstants.keyCompareSet: 'p1',
    AppConstants.keyRecentSearches: 'villa in kokapet',
  };

  testWidgets('signing out leaves nothing of that person on the phone', (tester) async {
    FlutterSecureStorage.setMockInitialValues({...signedIn});
    await tester.runAsync(() async {
      final c = _container(_Api());
      c.listen(favoritesProvider, (_, __) {});
      c.listen(compareSetProvider, (_, __) {});
      c.listen(recentSearchesProvider, (_, __) {});
      c.read(authNotifierProvider);
      await Future<void>.delayed(const Duration(milliseconds: 600));
      expect(c.read(authNotifierProvider).isAuthenticated, isTrue);
      expect(c.read(favoritesProvider), isNotEmpty);
      expect(c.read(compareSetProvider), isNotEmpty);
      expect(c.read(recentSearchesProvider), isNotEmpty);

      await c.read(authNotifierProvider.notifier).signOut();
      await Future<void>.delayed(const Duration(milliseconds: 300));

      expect(c.read(favoritesProvider), isEmpty);
      expect(c.read(compareSetProvider), isEmpty);
      expect(c.read(recentSearchesProvider), isEmpty);
      const storage = FlutterSecureStorage();
      for (final key in signedIn.keys) {
        if (key == AppConstants.keyHasSeenOnboarding) continue;
        expect(await storage.read(key: key) ?? '', isEmpty, reason: key);
      }
      c.dispose();
    });
  });

  testWidgets('tapping an available unit sends the builder an enquiry', (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    FlutterSecureStorage.setMockInitialValues({...signedIn});
    final api = _Api();
    final c = _container(api);
    Future<void> settle() async {
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 120));
      }
    }

    await tester.pumpWidget(
        UncontrolledProviderScope(container: c, child: const GruhaSankalpApp()));
    await tester.pump(const Duration(seconds: 2));
    await settle();
    c.read(appRouterProvider).go('/projects');
    await settle();
    expect(find.text('Contact Builder'), findsOneWidget);
    await tester.tap(find.text('Units'));
    await settle();
    expect(find.text('Enquire'), findsOneWidget); // not on the sold unit
    await tester.tap(find.text('Enquire'));
    await settle();
    await tester.tap(find.text('Send Enquiry'));
    await settle();
    expect(find.text('Enquiry Sent'), findsOneWidget);
    expect(api.enquiry?['projectId'], 'pr1');
    expect(api.enquiry?.containsKey('propertyId'), isFalse);
    expect(api.enquiry?['message'], contains('unit 302, tower A'));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 10));
    c.dispose();
  });

  testWidgets('post property offers the area list and a box for other areas', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    FlutterSecureStorage.setMockInitialValues({...signedIn});
    final c = _container(_Api());
    Future<void> settle() async {
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 120));
      }
    }

    Future<void> pick(String shown, String option) async {
      await tester.tap(find.text(shown));
      await settle();
      await tester.enterText(find.byType(EditableText).last, option);
      await settle();
      await tester.tap(find.text(option).last);
      await settle();
    }

    await tester.pumpWidget(
        UncontrolledProviderScope(container: c, child: const GruhaSankalpApp()));
    await tester.pump(const Duration(seconds: 2));
    await settle();
    c.read(appRouterProvider).go('/post-property');
    await settle();
    await tester.tap(find.text('Continue').last);
    await settle();

    await pick('Select locality', 'Kokapet');
    expect(find.text('Kokapet'), findsOneWidget);
    expect(find.text('Area name *'), findsNothing);
    await pick('Kokapet', 'Other area in Hyderabad');
    expect(find.text('Area name *'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 10));
    c.dispose();
  });

  test('typed areas use the spelling on the list', () {
    expect(knownLocality(' hi-tech city '), 'Hitec City');
    expect(knownLocality('KOKAPET'), 'Kokapet');
    expect(knownLocality('Uppal '), 'Uppal');
    expect(hyderabadLocalities, hasLength(14));
  });
}
