import 'package:flutter_test/flutter_test.dart';
import 'package:kenketsu_log/data/prefecture_stats.dart';
import 'package:kenketsu_log/models/donation_record.dart';
import 'package:kenketsu_log/services/impact_calculator.dart';

DonationRecord _rec(
  String id,
  DonationType type,
  String dateIso, {
  String pref = '13',
  String room = '新宿西口',
}) {
  return DonationRecord(
    id: id,
    type: type,
    dateIso: dateIso,
    prefectureCode: pref,
    roomName: room,
    createdAtIso: '${dateIso}T10:00:00Z',
  );
}

void main() {
  test('47 prefectures dataset is complete with unique tile coordinates', () {
    expect(kPrefectureStats.length, 47);
    final coords = {
      for (final p in kPrefectureStats) '${p.tileRow}_${p.tileCol}',
    };
    expect(coords.length, 47);
    final tokyo = prefectureByCode('13');
    expect(tokyo.name, '東京都');
    expect(tokyo.rateForAgeGroup('30代'), greaterThan(0));
    expect(tokyo.oneInN('30代'), greaterThan(1));
  });

  test('computes liters, adult equivalents, people supported, rank and 24 badges', () {
    final records = [
      _rec('1', DonationType.whole400, '2025-12-10', pref: '13', room: '新宿西口'),
      _rec('2', DonationType.plasma, '2026-07-15', pref: '27', room: '西梅田'),
      _rec('3', DonationType.platelet, '2026-08-10', pref: '01', room: '大通'),
      _rec('4', DonationType.whole200, '2026-12-20', pref: '14', room: '横浜'),
    ];
    const pastOffset = PastDonationOffset(whole400: 8);

    final impact = ImpactCalculator.compute(
      records: records,
      pastOffset: pastOffset,
    );

    expect(impact.totalCount, 12);
    expect(impact.totalVolumeMl, 9 * 400 + 200 + 400 + 400); // 4,600 mL
    expect(impact.totalLiters, closeTo(4.6, 0.001));
    expect(impact.estimatedPeople, 36);
    expect(impact.peopleGoalTarget, 50);
    expect(impact.adultBloodEquivalents, greaterThan(1.0));
    expect(impact.rank.title, 'シルバーサポーター');
    expect(impact.totalBadgeCount, 24);
    expect(impact.visitedPrefCount, 4);

    final unlockedIds = {
      for (final b in impact.badges)
        if (b.unlocked) b.id,
    };
    expect(unlockedIds, containsAll([
      'cnt_1',
      'cnt_3',
      'cnt_5',
      'cnt_10',
      'vol_1l',
      'vol_2l',
      'vol_adult',
      'sp_winter',
      'sp_summer',
      'sp_all_types',
      'sp_plasma',
      'sp_platelet',
      'sp_pref_3',
      'sp_streak_yr',
    ]));
    expect(unlockedIds, isNot(contains('vol_5l')));

    // Previewing a new 400mL donation should unlock vol_5l (4600 + 400 = 5000mL)!
    final newBadges = ImpactCalculator.previewNewBadges(
      existing: records,
      pastOffset: pastOffset,
      draft: _rec('5', DonationType.whole400, '2026-12-28', pref: '40', room: '博多'),
    );
    expect(newBadges.map((b) => b.id), contains('vol_5l'));
  });
}
