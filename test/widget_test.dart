import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gruhasankalp_mobile/core/ui/gruha_ui.dart';
import 'package:gruhasankalp_mobile/core/validators/form_validators.dart';
import 'package:gruhasankalp_mobile/features/auth/data/models/user_model.dart';
import 'package:gruhasankalp_mobile/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:gruhasankalp_mobile/features/properties/data/models/property_model.dart';
import 'package:gruhasankalp_mobile/main.dart';

void main() {
  testWidgets('Splash screen renders custom GruhaLogo brand identity',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: GruhaSankalpApp(),
      ),
    );

    expect(find.byType(GruhaLogo), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('OnboardingScreen walks through all slides on a phone viewport',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: GruhaTheme(
          palette: GruhaPalette.light,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: MediaQuery(
              data: const MediaQueryData(size: Size(390, 844)),
              child: const OnboardingScreen(),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Every home,\nlegally verified.'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Talk to owners,\ndirectly.'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Your personal\nproperty advisor.'), findsOneWidget);
    expect(find.text('Get started'), findsOneWidget);

    // Flush any pending timers/animations from the ambient controller.
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('UserModel does not map expiresAt into memberSince', () {
    final user = UserModel.fromAuthJson({
      'id': 'u1',
      'email': 'a@b.com',
      'phone': '+919876543210',
      'roleId': 1,
      'roleName': 'Owner',
      'expiresAt': '2030-01-01T00:00:00Z',
    });
    expect(user.memberSince, isNull);
    expect(user.isLister, isTrue);
    expect(user.isAgentOrAdmin, isFalse);
  });

  test('PropertyModel keeps zero coordinates when absent (no fake pin)', () {
    final p = PropertyModel.fromJson({
      'id': 'p1',
      'title': 'Test Flat',
      'price': 5000000,
      'area': 1200,
      'locality': 'Kokapet',
      'city': 'Hyderabad',
    });
    expect(p.hasValidCoordinates, isFalse);
    expect(p.verified, isFalse);
  });

  test('FormValidators enforces backend rules', () {
    expect(FormValidators.validateArea('49'), isNotNull);
    expect(FormValidators.validateArea('50'), isNull);
    expect(FormValidators.validatePhone('9876543210'), isNull);
    expect(FormValidators.validatePhone('12345'), isNotNull);
  });
}
