import 'package:flutter_test/flutter_test.dart';
import 'package:somniva_app/core/validation/auth_validators.dart';
import 'package:somniva_app/features/profile/data/profile_repository.dart';

void main() {
  group('18+ Age Verification', () {
    test('calculates exact completed age including birthday boundary', () {
      final now = DateTime(2026, 12, 30);
      // Day before 18th birthday -> still 17
      expect(AuthValidators.calculateAge(DateTime(2008, 12, 31), now: now), 17);
      // Exact 18th birthday -> 18
      expect(AuthValidators.calculateAge(DateTime(2008, 12, 30), now: now), 18);
      // Older adult
      expect(AuthValidators.calculateAge(DateTime(1995, 5, 10), now: now), 31);
    });

    test('validateAdultDob blocks missing and under-18 dates', () {
      final now = DateTime(2026, 12, 30);
      expect(AuthValidators.validateAdultDob(null, now: now), isNotNull);
      expect(
        AuthValidators.validateAdultDob(DateTime(2008, 12, 31), now: now),
        contains('18'),
      );
      expect(
        AuthValidators.validateAdultDob(DateTime(2008, 12, 30), now: now),
        isNull,
      );
    });

    test('formatIsoDate formats YYYY-MM-DD with leading zeroes', () {
      expect(AuthValidators.formatIsoDate(DateTime(1998, 3, 7)), '1998-03-07');
    });
  });

  group('UserProfileRecord', () {
    test('maps all required Supabase profile fields accurately', () {
      final record = UserProfileRecord.fromMap({
        'id': '00000000-0000-0000-0000-000000000001',
        'unique_id': 'SMN-A2B3C4',
        'avatar_url': 'https://example.com/avatar.jpg',
        'full_name': 'Aarav Sharma',
        'date_of_birth': '1996-08-15',
        'address': '12 MG Road, Jaipur',
        'mobile_number': '+919876543210',
        'role': 'user',
      });

      expect(record.uniqueId, 'SMN-A2B3C4');
      expect(record.avatarUrl, 'https://example.com/avatar.jpg');
      expect(record.fullName, 'Aarav Sharma');
      expect(record.dateOfBirth, DateTime(1996, 8, 15));
      expect(record.address, '12 MG Road, Jaipur');
      expect(record.mobileNumber, '+919876543210');
      expect(record.role, 'user');
      expect(record.isComplete, isTrue);
    });

    test('isComplete is false when mandatory fields are missing', () {
      final incomplete = UserProfileRecord(
        id: 'u1',
        fullName: 'Aarav',
        dateOfBirth: DateTime(1996, 8, 15),
        address: '',
        mobileNumber: '9876543210',
      );
      expect(incomplete.isComplete, isFalse);
    });
  });
}
