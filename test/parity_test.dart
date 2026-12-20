import 'package:flutter_test/flutter_test.dart';
import 'package:gruhasankalp_mobile/core/validators/form_validators.dart';
import 'package:gruhasankalp_mobile/features/properties/data/models/property_model.dart';
import 'package:gruhasankalp_mobile/features/properties/domain/entities/property_entity.dart';

void main() {
  group('FormValidators backend & web parity', () {
    test('login identifier accepts valid email and Indian mobile', () {
      expect(FormValidators.validateEmailOrPhone('user@example.com'), isNull);
      expect(FormValidators.validateEmailOrPhone('user@domain.digital'), isNull);
      expect(FormValidators.validateEmailOrPhone('9876543210'), isNull);
      expect(FormValidators.validateEmailOrPhone('+91 98765 43210'), isNull);

      expect(FormValidators.validateEmailOrPhone(''), isNotNull);
      expect(FormValidators.validateEmailOrPhone('5876543210'), isNotNull);
      expect(FormValidators.validateEmailOrPhone('12345'), isNotNull);
      expect(FormValidators.validateEmailOrPhone('bad-email@'), isNotNull);
    });

    test('login password min 6, signup password min 8', () {
      expect(FormValidators.validateLoginPassword('12345'), isNotNull);
      expect(FormValidators.validateLoginPassword('123456'), isNull);

      expect(FormValidators.validateSignupPassword('1234567'), isNotNull);
      expect(FormValidators.validateSignupPassword('12345678'), isNull);
    });

    test('full name requires 3..120 characters', () {
      expect(FormValidators.validateFullName('Ab'), isNotNull);
      expect(FormValidators.validateFullName('Ram'), isNull);
      expect(FormValidators.validateFullName('A' * 121), isNotNull);
    });

    test('create property rules match CreatePropertyValidator', () {
      expect(FormValidators.validatePropertyTitle('abc'), isNotNull);
      expect(FormValidators.validatePropertyTitle('abcd'), isNull);
      expect(FormValidators.validatePropertyTitle('a' * 101), isNotNull);

      expect(FormValidators.validateCity('H'), isNotNull);
      expect(FormValidators.validateCity('Hyderabad'), isNull);

      expect(FormValidators.validateLocality('   '), isNotNull);
      expect(FormValidators.validateLocality('Kokapet'), isNull);

      expect(FormValidators.validatePrice('0'), isNotNull);
      expect(FormValidators.validatePrice('7500000'), isNull);

      expect(FormValidators.validateArea('49'), isNotNull);
      expect(FormValidators.validateArea('50'), isNull);

      expect(FormValidators.validateDescription(''), isNotNull);
      expect(FormValidators.validateDescription('Nice home'), isNull);
      expect(FormValidators.validateDescription('x' * 2001), isNotNull);
    });

    test('visit date and email rules match VisitValidator', () {
      final nowUtc = DateTime.utc(2026, 6, 15);
      expect(
        FormValidators.validateVisitDate('2026-06-14', nowUtc: nowUtc),
        isNotNull,
      );
      expect(
        FormValidators.validateVisitDate('2026-06-15', nowUtc: nowUtc),
        isNull,
      );
      expect(
        FormValidators.validateVisitDate('2026-06-16', nowUtc: nowUtc),
        isNull,
      );
      expect(FormValidators.validateEmail('', required: false), isNull);
      expect(FormValidators.validateEmail('', required: true), isNotNull);
      expect(FormValidators.validateEmail('bad'), isNotNull);
      expect(FormValidators.validateEmail('a@b.co'), isNull);
    });

    test('enquiry message requires non-empty <= 2000', () {
      expect(FormValidators.validateEnquiryMessage('  '), isNotNull);
      expect(FormValidators.validateEnquiryMessage('Interested'), isNull);
      expect(FormValidators.validateEnquiryMessage('x' * 2001), isNotNull);
    });
  });

  group('PropertyModel backend DTO mapping', () {
    test('maps detail DTO with lookups, PG v2 fields, and review history', () {
      final maps = PropertyLookupMaps.fromJson({
        'propertyTypes': [
          {'id': 't1', 'name': 'CoLiving'},
        ],
        'listingPurposes': [
          {'id': 'p1', 'name': 'Rent'},
        ],
        'listingCategories': [
          {'id': 'c1', 'name': 'PG'},
        ],
        'listingStatuses': [
          {'id': ListingStatusIds.verified, 'name': 'Verified'},
        ],
        'possessionStatuses': [
          {'id': 'pos1', 'name': 'Immediate'},
        ],
        'leadStages': [
          {'id': 'st1', 'name': 'New'},
        ],
        'roles': [
          {'id': 1, 'name': 'Owner'},
        ],
      });

      final model = PropertyModel.fromJson(
        {
          'id': 'prop-1',
          'slug': 'co-living-kokapet',
          'title': 'Modern Co-Living PG',
          'typeId': 't1',
          'purposeId': 'p1',
          'categoryId': 'c1',
          'listingStatusId': ListingStatusIds.verified,
          'possessionStatusId': 'pos1',
          'city': 'Hyderabad',
          'locality': 'Kokapet',
          'address': 'Golden Mile Rd',
          'price': 12000,
          'area': 250,
          'verified': true,
          'pgGender': 'Co-ed',
          'owner': {
            'id': 'owner-1',
            'name': 'Priya',
            'roleId': 1,
            'verified': true,
          },
          'specification': {
            'pgRoomSharing': 'Double Sharing',
            'pgFoodIncluded': true,
            'pgMealType': 'Veg',
            'pgMealsPerDay': 3,
            'pgCurfewTime': '11:00 PM',
            'pgVisitorsAllowed': true,
            'pgSmokingAllowed': false,
            'pgPreferredTenants': 'Working Professionals',
            'nearbyHubs': 'Financial District',
          },
          'pgRoomVariants': [
            {
              'id': 'v1',
              'sharingType': 'Single',
              'monthlyRent': 18000,
              'securityDeposit': 18000,
              'isAc': true,
              'attachedBathroom': true,
              'totalBeds': 4,
              'availableBeds': 2,
            },
          ],
          'reviewHistory': [
            {
              'stage': 'FinalApproval',
              'decision': 'Approve',
              'reason': 'All clear',
              'actorName': 'Admin',
              'actorRole': 'Admin',
              'createdAt': '2026-01-02T00:00:00Z',
            },
          ],
        },
        maps: maps,
      );

      expect(model.propertyType, 'Co-Living');
      expect(model.purpose, 'Rent');
      expect(model.category, 'PG');
      expect(model.listingStatusName, 'Verified');
      expect(model.ownerId, 'owner-1');
      expect(model.ownerType, 'Owner');
      expect(model.pgMealType, 'Veg');
      expect(model.pgMealsPerDay, 3);
      expect(model.pgCurfewTime, '11:00 PM');
      expect(model.pgRoomVariants.length, 1);
      expect(model.pgRoomVariants.first.availableBeds, 2);
      expect(model.reviewHistory.length, 1);
      expect(model.reviewHistory.first.decision, 'Approve');
      expect(maps.leadStages['st1'], 'New');
    });
  });
}
