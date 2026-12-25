import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gruhasankalp_mobile/core/config/env_config.dart';
import 'package:gruhasankalp_mobile/core/storage/secure_storage_service.dart';
import 'package:gruhasankalp_mobile/features/auth/data/models/user_model.dart';
import 'package:gruhasankalp_mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:gruhasankalp_mobile/features/content/data/content_service.dart';
import 'package:gruhasankalp_mobile/features/engagement/data/engagement_service.dart';
import 'package:gruhasankalp_mobile/features/gruha_ai/presentation/providers/ai_provider.dart';
import 'package:gruhasankalp_mobile/features/properties/domain/repositories/property_repository.dart';
import 'package:gruhasankalp_mobile/features/properties/presentation/providers/property_provider.dart';

/// Runs the app's own data layer against a real, local backend.
///
///   flutter test test/e2e_test.dart \
///     --dart-define=E2E=true --dart-define=API_BASE_URL=http://127.0.0.1:5199/api
///
/// Needs a throwaway LocalDB database called GruhaSankalp_E2E.
const _enabled = bool.fromEnvironment('E2E');
const _password = 'E2e-Local-Pass-1';

void _sql(String query) {
  final r = Process.runSync('sqlcmd', [
    '-S', r'(localdb)\MSSQLLocalDB', '-d', 'GruhaSankalp_E2E', '-I', '-b', '-Q', query,
  ]);
  if (r.exitCode != 0) throw StateError('${r.stdout}');
}

void _setStatus(String propertyId, String status) => _sql(
    "UPDATE Properties SET ListingStatusId = (SELECT Id FROM ListingStatuses "
    "WHERE Name = '$status') WHERE Id = '$propertyId'");

void main() {
  test('every app flow works against the backend', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    FlutterSecureStorage.setMockInitialValues({});
    EnvConfig.initialize();
    expect(EnvConfig.current.apiBaseUrl, contains('127.0.0.1'),
        reason: 'This test writes data: it must never point at a real server.');

    final c = ProviderContainer();
    final auth = c.read(authRemoteDataSourceProvider);
    final homes = c.read(propertyRemoteDataSourceProvider);
    final engage = c.read(engagementServiceProvider);
    final content = c.read(contentServiceProvider);
    final ai = c.read(aiRemoteDataSourceProvider);
    final storage = c.read(secureStorageServiceProvider);

    final results = <String>[];
    var failed = 0;
    Future<T?> step<T>(String name, Future<T> Function() body) async {
      try {
        final v = await body();
        results.add('PASS  $name');
        return v;
      } catch (e) {
        failed++;
        final text = '$e'.replaceAll('\n', ' ');
        results.add('FAIL  $name -> ${text.length > 220 ? text.substring(0, 220) : text}');
        return null;
      }
    }

    void check(bool ok, String why) {
      if (!ok) throw StateError(why);
    }

    final stamp = DateTime.now().millisecondsSinceEpoch % 10000000;
    var n = 0;
    String phone() => '+919${(stamp * 10 + n++).toString().padLeft(9, '0')}';

    Future<void> use(AuthResult r) async {
      await storage.saveAccessToken(r.accessToken);
      await storage.saveRefreshToken(r.refreshToken);
    }

    Future<String> otp(String p, String purpose) async {
      final req = await auth.requestOtp(p, purpose: purpose);
      check(req.devCode != null, 'no development code returned');
      return auth.verifyOtp(p, req.devCode!);
    }

    Future<(String, String, AuthResult)?> register(String label, int role) async {
      final p = phone();
      final email = 'e2e.$label.$stamp@example.com';
      final r = await step('sign up as $label (OTP + account)', () async {
        final token = await otp(p, 'signup');
        return auth.signup(
          fullName: 'E2E $label',
          email: email,
          phoneE164: p,
          password: _password,
          roleId: role,
          verificationToken: token,
        );
      });
      return r == null ? null : (email, p, r);
    }

    // ── Guest browsing ───────────────────────────────────────────────
    await step('lookup names load', () async {
      final m = await homes.getLookupMaps();
      check(m.types.isNotEmpty && m.purposes.isNotEmpty, 'lookups are empty');
    });
    await step('home feed (guest)', () => homes.getHomeFeed());
    await step('search (guest)', () => homes.searchProperties());
    await step('cities', () async => check((await engage.getCities()).isNotEmpty, 'no cities'));
    await step('localities', () async => check((await engage.getLocalities('Hyderabad')).isNotEmpty, 'no localities'));
    await step('plans', () async => check((await content.getPlans()).isNotEmpty, 'no plans'));
    await step('projects', () => content.listProjects());
    await step('guides list and detail', () async {
      final list = await content.getBlogs();
      check(list.isNotEmpty, 'no guides');
      await content.getBlogDetail(list.first.slug);
    });
    await step('market intelligence', () async {
      check((await content.getCityIntel()).isNotEmpty, 'no city figures');
      await content.getLocalityIntel(city: 'Hyderabad');
    });
    await step('EMI calculator', () async {
      final r = await content.calculateEmi(principal: 5000000, annualRate: 8.5, years: 20);
      check(r.emi > 0, 'EMI is zero');
    });
    await step('AI quick prompts', () async => check((await ai.getQuickPrompts()).isNotEmpty, 'none'));
    await step('AI question', () => ai.ask('2 BHK under 80 lakh in Hyderabad'));
    await step('support ticket', () => content.createSupportTicket(
        name: 'E2E', email: 'e2e@example.com', subject: 'Test', message: 'Local test message.'));
    await step('callback request', () => engage.requestCallback(phone: '+919999900000'));

    // ── Owner: sign up and list a home ───────────────────────────────
    final owner = await register('owner', 1);
    String? listingId;
    if (owner != null) {
      await use(owner.$3);
      await step('my account', () async {
        final me = await auth.me();
        check(me.email == owner.$1, 'wrong account returned');
      });
      await step('edit profile', () => auth.updateProfile(fullName: 'E2E Owner Edited', city: 'Hyderabad'));

      final urls = await step('upload a photo', () async {
        final file = File('${Directory.systemTemp.path}/e2e-$stamp.png')
          ..writeAsBytesSync(base64Decode(
              'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=='));
        final u = await engage.uploadFiles([file]);
        check(u.isNotEmpty, 'no URL returned');
        return u;
      });

      final created = await step('post a property', () => homes.createProperty({
            'title': 'E2E two bedroom apartment $stamp',
            'type': 'Apartment',
            'purpose': 'Buy',
            'category': 'Buy',
            'city': 'Hyderabad',
            'locality': 'Gachibowli',
            'address': 'Road 1, Gachibowli, Hyderabad',
            'price': 7500000,
            'area': 1200,
            'bedrooms': 2,
            'bathrooms': 2,
            'balconies': 1,
            'facing': 'East',
            'furnishing': 'Semi Furnished',
            'possessionStatus': 'Ready to Move',
            'description': 'A test listing created on this computer only.',
            'amenities': ['Lift', 'Security'],
            'imageUrls': urls ?? <String>[],
          }));
      listingId = created?.id;

      for (final (label, type, purpose, category) in [
        ('rental home', 'Villa', 'Rent', 'Rent'),
        ('PG', 'PG', 'Rent', 'PG'),
        ('plot', 'Plot', 'Buy', 'Plots'),
        ('commercial space', 'Commercial', 'Buy', 'Commercial'),
        ('builder floor', 'Builder Floor', 'Buy', 'Buy'),
        ('studio', '1RK/Studio House', 'Rent', 'Rent'),
      ]) {
        await step('post a $label, then delete it', () async {
          final p = await homes.createProperty({
            'title': 'E2E $label $stamp',
            'type': type,
            'purpose': purpose,
            'category': category,
            'city': 'Hyderabad',
            'locality': 'Kokapet',
            'address': 'Kokapet, Hyderabad',
            'price': 2500000,
            'area': 900,
            'possessionStatus': 'Under Construction',
            'description': 'A test listing created on this computer only.',
            'imageUrls': <String>[],
          });
          await homes.deleteProperty(p.id);
        });
      }

      await step('my listings and totals', () async {
        final list = await engage.getSellerProperties();
        check(list.any((p) => p.id == listingId), 'new listing is missing');
        await engage.getSellerStats();
      });
      await step('edit a listing (title and price)', () async {
        await homes.updateProperty(listingId!, {
          'title': 'E2E edited apartment $stamp',
          'price': 7600000,
        });
        final p = await homes.getPropertyById(listingId);
        check(p.title.contains('edited') && p.price.round() == 7600000, 'not saved');
      });
      await step('document refused until the team asks', () async {
        var refused = false;
        try {
          await engage.addDocuments(listingId!, [(documentType: 'Tax Receipt', fileUrl: '/x.pdf')]);
        } catch (_) {
          refused = true;
        }
        check(refused, 'accepted too early');
      });
      await step('upload a document once asked', () async {
        _setStatus(listingId!, 'DocumentsPending');
        final file = File('${Directory.systemTemp.path}/e2e-doc-$stamp.pdf')
          ..writeAsStringSync('%PDF-1.4\n%%EOF');
        final u = await engage.uploadFiles([file], kind: 'documents', propertyId: listingId);
        await engage.addDocuments(listingId, [(documentType: 'Ownership Proof', fileUrl: u.first)]);
        final p = await homes.getPropertyById(listingId);
        check(p.documents.isNotEmpty, 'owner cannot see the document');
      });
    }

    // Stand in for the admin team approving the listing.
    if (listingId != null) {
      await step('(admin approval, done directly in the test database)',
          () async => _setStatus(listingId!, 'Verified'));
    }

    // ── Buyer ────────────────────────────────────────────────────────
    final buyer = await register('buyer', 0);
    if (buyer != null && listingId != null) {
      final id = listingId;
      await use(buyer.$3);
      await step('approved home appears in search', () async {
        final page = await homes.searchProperties(
            filter: PropertyFilterCriteria(city: 'Hyderabad'));
        check(page.items.any((p) => p.id == id), 'not in results');
      });
      await step('property page', () async {
        final p = await homes.getPropertyById(id);
        check(p.title.contains('$stamp'), 'wrong title');
        check(p.locality == 'Gachibowli', 'locality is "${p.locality}"');
        check(p.bhk == 2, 'bedrooms is ${p.bhk}');
        check(p.coverImageUrl.isNotEmpty, 'photo is missing');
      });
      await step('similar homes', () => homes.getSimilarProperties(id));
      await step('owner contact', () async {
        final contact = await homes.getOwnerContact(id);
        check((contact?.phone ?? '').isNotEmpty, 'no phone');
      });
      await step('compare (batch)', () async {
        check((await homes.batchGetProperties([id])).length == 1, 'not returned');
      });
      await step('save a home', () async {
        await homes.setSaved(id, save: true);
        check((await homes.getSavedPropertyIds()).contains(id), 'save did not stick');
      });
      await step('remove a saved home', () async {
        await homes.setSaved(id, save: false);
        check(!(await homes.getSavedPropertyIds()).contains(id), 'still saved');
      });
      await step('recently viewed', () async {
        await engage.trackViewed(id);
        check((await engage.getRecentlyViewed()).any((e) => e.propertyId == id), 'not listed');
      });
      await step('send an enquiry', () => engage.sendEnquiry(
          propertyId: id, name: 'E2E Buyer', phone: buyer.$2, email: buyer.$1, message: 'Is it available?'));
      await step('book a visit', () => engage.scheduleVisit(
          propertyId: id,
          name: 'E2E Buyer',
          phone: buyer.$2,
          email: buyer.$1,
          date: DateTime.now().add(const Duration(days: 3)).toIso8601String().substring(0, 10),
          timeSlot: '10:00 AM - 12:00 PM',
          contactMethod: 'Phone'));
      await step('my visits, then cancel', () async {
        final visits = await engage.getMyVisits();
        check(visits.isNotEmpty, 'visit not listed');
        await engage.updateVisitStatus(visits.first.id, 'Cancelled');
      });
      await step('search alert: add, list, delete', () async {
        final a = await engage.createAlert(city: 'Hyderabad', category: 'Buy', bhk: '2');
        check((await engage.getMyAlerts()).any((e) => e.id == a.id), 'not listed');
        await engage.deleteAlert(a.id);
      });
      await step('notifications', () async {
        final list = await engage.getNotifications();
        if (list.isNotEmpty) await engage.markNotificationRead(list.first.id);
      });
      await step('my subscription (none yet)', () => content.mySubscription());

      // ── Sessions and passwords ─────────────────────────────────────
      await step('log in with password', () async =>
          use(await auth.loginWithPassword(emailOrPhone: buyer.$1, password: _password)));
      await step('expired session renews itself', () async {
        await storage.saveAccessToken('expired.token.value');
        await auth.me();
      });
      await step('log in with OTP', () async {
        _sql('DELETE FROM OtpCodes');
        final token = await otp(buyer.$2, 'login');
        await use(await auth.phoneLogin(verificationToken: token));
      });
      await step('reset forgotten password', () async {
        _sql('DELETE FROM OtpCodes');
        final token = await otp(buyer.$2, 'reset');
        await auth.resetPassword(token, '$_password-new');
        await use(await auth.loginWithPassword(emailOrPhone: buyer.$1, password: '$_password-new'));
      });
      await step('switch role', () async => use(await auth.updateRole(1)));
      await step('log out', () async => auth.logout(refreshToken: await storage.getRefreshToken()));
    }

    // ── Owner sees the lead ──────────────────────────────────────────
    if (owner != null && listingId != null) {
      await use(owner.$3);
      await step('owner sees the enquiry', () async {
        final list = await engage.getOwnerEnquiries();
        check(list.any((e) => e.propertyId == listingId), 'enquiry missing');
      });
      await step('owner deletes the listing', () => homes.deleteProperty(listingId!));
    }

    final agent = await register('agent', 2);
    if (agent != null) {
      await use(agent.$3);
      await step('agent review: request documents, upload, approve', () async {
        final p = await homes.createProperty({
          'title': 'E2E agent listing $stamp',
          'type': 'Apartment',
          'purpose': 'Buy',
          'category': 'Buy',
          'city': 'Hyderabad',
          'locality': 'Kokapet',
          'address': 'Kokapet, Hyderabad',
          'price': 5000000,
          'area': 1000,
          'description': 'A test listing created on this computer only.',
        });
        await engage.gate1Decision(p.id, decision: 'RequestDocuments', reason: 'Need proof');
        final file = File('${Directory.systemTemp.path}/e2e-agent-$stamp.pdf')
          ..writeAsStringSync('%PDF-1.4\n%%EOF');
        final u = await engage.uploadFiles([file], kind: 'documents', propertyId: p.id);
        await engage.addDocuments(p.id, [(documentType: 'Ownership Proof', fileUrl: u.first)]);
        await engage.gate2Decision(p.id, decision: 'Approve', reason: 'Looks right');
        final after = await homes.getPropertyById(p.id);
        check(after.listingStatusName == 'AwaitingFinalApproval' || after.listingStatusName == 'AwaitingApproval',
            'status is ${after.listingStatusName}');
        check(after.reviewHistory.length >= 2, 'review history missing');
        await homes.deleteProperty(p.id);
      });
      await step('agent lead pipeline', () => engage.getOwnerEnquiries().then((_) => content.getAgentLeads()));
      await step('delete account', () => auth.deleteAccount());
      await step('deleted account cannot log in', () async {
        var refused = false;
        try {
          await auth.loginWithPassword(emailOrPhone: agent.$1, password: _password);
        } catch (_) {
          refused = true;
        }
        check(refused, 'login still works');
      });
    }

    c.dispose();
    // ignore: avoid_print
    print(results.join('\n'));
    expect(failed, 0, reason: '$failed flows failed');
  }, skip: _enabled ? false : 'needs a local backend', timeout: const Timeout(Duration(minutes: 5)));
}
