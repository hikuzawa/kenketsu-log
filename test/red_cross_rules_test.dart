import 'package:flutter_test/flutter_test.dart';
import 'package:kenketsu_log/models/donation_record.dart';
import 'package:kenketsu_log/services/red_cross_rules.dart';

DonationRecord _rec(String id, DonationType type, String dateIso) {
  return DonationRecord(
    id: id,
    type: type,
    dateIso: dateIso,
    prefectureCode: '13',
    createdAtIso: '${dateIso}T10:00:00Z',
  );
}

void main() {
  group('RedCrossRules', () {
    test('empty records allow immediate 400mL and component donation', () {
      final res = RedCrossRules.evaluate(
        records: const [],
        gender: DonorGender.male,
        now: DateTime(2026, 12, 28),
      );
      expect(res.canDonateWhole400Today, isTrue);
      expect(res.canDonateComponentToday, isTrue);
      expect(res.annualWholeVolumeMl, 0);
      expect(res.annualWholeLimitMl, 1200);
    });

    test('400mL interval is 84 days for male and 112 days for female', () {
      final records = [_rec('1', DonationType.whole400, '2026-10-01')];
      final now = DateTime(2026, 12, 1); // 61 days later

      final male = RedCrossRules.evaluate(
        records: records,
        gender: DonorGender.male,
        now: now,
      );
      expect(male.remainingDaysWhole400, 23); // 84 - 61
      expect(male.canDonateComponentToday, isTrue); // 56d passed

      final female = RedCrossRules.evaluate(
        records: records,
        gender: DonorGender.female,
        now: now,
      );
      expect(female.remainingDaysWhole400, 51); // 112 - 61
      expect(female.canDonateComponentToday, isTrue);
      expect(female.annualWholeLimitMl, 800);
    });

    test('plasma/platelet interval is 14 days for all next types', () {
      final records = [_rec('1', DonationType.plasma, '2026-12-20')];
      final res = RedCrossRules.evaluate(
        records: records,
        gender: DonorGender.male,
        now: DateTime(2026, 12, 28),
      );
      expect(res.remainingDaysWhole400, 6);
      expect(res.remainingDaysComponent, 6);
    });

    test('annual rolling 52-week whole-blood volume limit blocks 4th 400mL for male', () {
      final records = [
        _rec('1', DonationType.whole400, '2026-02-01'),
        _rec('2', DonationType.whole400, '2026-05-10'),
        _rec('3', DonationType.whole400, '2026-08-20'),
      ];
      // 120 days after 2026-08-20 -> interval passed, but 1200mL already reached
      final res = RedCrossRules.evaluate(
        records: records,
        gender: DonorGender.male,
        now: DateTime(2026, 12, 28),
      );
      expect(res.annualWholeVolumeMl, 1200);
      expect(res.whole400BlockedByAnnualLimit, isTrue);
      expect(res.canDonateWhole400Today, isFalse);
      // 2026-02-01 + 364 days = 2027-01-31 -> 34 days from 2026-12-28
      expect(res.nextWhole400Date, DateTime(2027, 1, 31));
      expect(res.remainingDaysWhole400, 34);
      // Component donation is still allowed!
      expect(res.canDonateComponentToday, isTrue);
    });
  });
}
