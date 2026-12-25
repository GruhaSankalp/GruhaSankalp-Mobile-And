import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gruhasankalp_mobile/app/router/app_router.dart';
import 'package:gruhasankalp_mobile/core/constants/app_constants.dart';
import 'package:gruhasankalp_mobile/core/network/api_client.dart';
import 'package:gruhasankalp_mobile/main.dart';

import 'support/fake_api.dart';

/// Opens every screen on a small phone with large text and fails on any
/// clipped or overflowing layout.
const _routes = [
  '/home', '/search', '/saved', '/profile', '/properties/p1', '/compare',
  '/post-property', '/gruha-ai', '/projects', '/pricing', '/blog', '/blog/b1',
  '/dashboard?tab=visits', '/dashboard?tab=enquiries', '/dashboard?tab=recent',
  '/dashboard?tab=alerts', '/seller', '/agent', '/support', '/settings',
  '/login', '/signup', '/onboarding', '/tools',
];

Future<void> _loadFonts() async {
  final loader = FontLoader('Inter');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    final bytes = File('assets/fonts/Inter-$w.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

void main() {
  setUpAll(_loadFonts);

  for (final (label, size, scale) in [
    ('small phone, large text', const Size(360, 740), 1.25),
    ('narrow phone', const Size(320, 640), 1.0),
  ]) {
    testWidgets('every screen fits: $label', (tester) async {
      tester.view.physicalSize = size * 2;
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      FlutterSecureStorage.setMockInitialValues({
        AppConstants.keyAccessToken: 'test-token',
        AppConstants.keyRefreshToken: 'test-refresh',
        AppConstants.keyHasSeenOnboarding: 'true',
      });
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (_) async => Directory.systemTemp.path,
      );

      final problems = <String>{};
      var current = 'startup';
      final previous = FlutterError.onError;
      FlutterError.onError = (details) {
        final text = details.exceptionAsString();
        if (text.contains('overflowed')) {
          final where = RegExp(r'lib/\S+?\.dart:\d+')
                  .firstMatch(details.toString())
                  ?.group(0) ??
              '';
          problems.add('$current: ${text.split('\n').first} $where');
        } else if (!text.contains('Image') && !text.contains('sqflite') &&
            !text.contains('MissingPlugin') && !text.contains('databaseFactory')) {
          problems.add('$current: ${text.split('\n').first}');
        }
      };

      final container = ProviderContainer(overrides: [
        dioProvider.overrideWith(
          (ref) => Dio(BaseOptions(baseUrl: 'http://test.local/api'))
            ..httpClientAdapter = FakeApi(),
        ),
      ]);
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: const GruhaSankalpApp(),
      ));
      await tester.pump(const Duration(seconds: 2));
      await _settle(tester);

      for (final route in _routes) {
        current = route;
        container.read(appRouterProvider).go(route);
        await _settle(tester);
        // Scroll down so lazily built rows are laid out too.
        for (var i = 0; i < 4; i++) {
          await tester.dragFrom(
              Offset(size.width / 2, size.height * 0.7), Offset(0, -size.height * 0.45));
          await _settle(tester);
        }
      }

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 10));
      container.dispose();
      FlutterError.onError = previous;
      expect(problems, isEmpty, reason: problems.join('\n'));
    });
  }
}
