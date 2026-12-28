import '../models/donation_record.dart';

/// Official Japanese Red Cross blood donation interval & annual limit calculator.
/// Source: 日本赤十字社「献血の間隔」「献血基準」
/// (Aligned with kenketsu-navi/src/data/donationCriteriaData.ts)
class EligibilitySummary {
  const EligibilitySummary({
    required this.nextWhole400Date,
    required this.remainingDaysWhole400,
    required this.whole400Progress,
    required this.nextComponentDate,
    required this.remainingDaysComponent,
    required this.componentProgress,
    required this.annualWholeVolumeMl,
    required this.annualWholeLimitMl,
    required this.annualComponentScore,
    required this.annualComponentLimit,
    required this.whole400BlockedByAnnualLimit,
    required this.componentBlockedByAnnualLimit,
  });

  final DateTime nextWhole400Date;
  final int remainingDaysWhole400;
  final double whole400Progress;

  final DateTime nextComponentDate;
  final int remainingDaysComponent;
  final double componentProgress;

  final int annualWholeVolumeMl;
  final int annualWholeLimitMl;

  final int annualComponentScore;
  final int annualComponentLimit;

  final bool whole400BlockedByAnnualLimit;
  final bool componentBlockedByAnnualLimit;

  bool get canDonateWhole400Today => remainingDaysWhole400 <= 0;
  bool get canDonateComponentToday => remainingDaysComponent <= 0;

  double get annualWholeRatio => annualWholeLimitMl > 0
      ? (annualWholeVolumeMl / annualWholeLimitMl).clamp(0.0, 1.0)
      : 0.0;

  int get annualWholeRemainingMl =>
      (annualWholeLimitMl - annualWholeVolumeMl).clamp(0, annualWholeLimitMl);
}

class RedCrossRules {
  RedCrossRules._();

  static const int annualComponentScoreLimit = 24;
  static const int rollingYearDays = 364; // 52 weeks

  /// Required waiting days from [lastType] to [nextType] given [gender].
  static int requiredIntervalDays({
    required DonationType lastType,
    required DonationType nextType,
    required DonorGender gender,
  }) {
    switch (lastType) {
      case DonationType.whole200:
        return 28; // 4 weeks for all next types
      case DonationType.whole400:
        if (nextType.isWholeBlood) {
          return gender == DonorGender.male ? 84 : 112; // 12w M / 16w F
        }
        return 56; // 8 weeks to plasma/platelet
      case DonationType.plasma:
      case DonationType.platelet:
        return 14; // 2 weeks
    }
  }

  static DateTime _dayOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  static EligibilitySummary evaluate({
    required List<DonationRecord> records,
    required DonorGender gender,
    DateTime? now,
  }) {
    final today = _dayOnly(now ?? DateTime.now());
    final annualWholeLimit = gender.annualWholeLimitMl;

    if (records.isEmpty) {
      return EligibilitySummary(
        nextWhole400Date: today,
        remainingDaysWhole400: 0,
        whole400Progress: 1.0,
        nextComponentDate: today,
        remainingDaysComponent: 0,
        componentProgress: 1.0,
        annualWholeVolumeMl: 0,
        annualWholeLimitMl: annualWholeLimit,
        annualComponentScore: 0,
        annualComponentLimit: annualComponentScoreLimit,
        whole400BlockedByAnnualLimit: false,
        componentBlockedByAnnualLimit: false,
      );
    }

    final sorted = [...records]..sort((a, b) => a.date.compareTo(b.date));
    final latest = sorted.last;
    final latestDay = _dayOnly(latest.date);

    // 1. Base interval wait after the most recent donation
    final wait400Days = requiredIntervalDays(
      lastType: latest.type,
      nextType: DonationType.whole400,
      gender: gender,
    );
    var next400 = latestDay.add(Duration(days: wait400Days));

    var waitCompDays = requiredIntervalDays(
      lastType: latest.type,
      nextType: DonationType.plasma,
      gender: gender,
    );
    // Red Cross 4th consecutive platelet within 7 weeks -> 4 weeks (28d) rule
    if (latest.type == DonationType.platelet) {
      final sevenWeeksAgo = latestDay.subtract(const Duration(days: 49));
      final recentPlatelets = sorted
          .where((r) =>
              r.type == DonationType.platelet &&
              !_dayOnly(r.date).isBefore(sevenWeeksAgo))
          .length;
      if (recentPlatelets >= 4 && waitCompDays < 28) {
        waitCompDays = 28;
      }
    }
    var nextComp = latestDay.add(Duration(days: waitCompDays));

    // 2. Rolling 52-week (364-day) annual volume / component count limits
    final windowStart = today.subtract(const Duration(days: rollingYearDays - 1));
    final inWindow =
        sorted.where((r) => !_dayOnly(r.date).isBefore(windowStart)).toList();

    final annualWholeVol =
        inWindow.fold<int>(0, (s, r) => s + r.type.annualWholeBloodMl);
    final annualCompScore =
        inWindow.fold<int>(0, (s, r) => s + r.type.annualComponentScore);

    var blocked400ByAnnual = false;
    if (annualWholeVol + 400 > annualWholeLimit) {
      // Find the earliest date when enough whole-blood volume drops out of the 364-day window
      final wholeInWindow = inWindow
          .where((r) => r.type.annualWholeBloodMl > 0)
          .toList()
        ..sort((a, b) => a.date.compareTo(b.date));
      var remainingVol = annualWholeVol;
      DateTime? dropDate;
      for (final r in wholeInWindow) {
        remainingVol -= r.type.annualWholeBloodMl;
        dropDate = _dayOnly(r.date).add(const Duration(days: rollingYearDays));
        if (remainingVol + 400 <= annualWholeLimit) {
          break;
        }
      }
      if (dropDate != null && dropDate.isAfter(next400)) {
        next400 = dropDate;
        blocked400ByAnnual = true;
      }
    }

    var blockedCompByAnnual = false;
    if (annualCompScore + 1 > annualComponentScoreLimit) {
      final compInWindow = inWindow
          .where((r) => r.type.annualComponentScore > 0)
          .toList()
        ..sort((a, b) => a.date.compareTo(b.date));
      if (compInWindow.isNotEmpty) {
        final dropDate =
            _dayOnly(compInWindow.first.date).add(const Duration(days: rollingYearDays));
        if (dropDate.isAfter(nextComp)) {
          nextComp = dropDate;
          blockedCompByAnnual = true;
        }
      }
    }

    final rem400 = next400.difference(today).inDays;
    final remComp = nextComp.difference(today).inDays;

    final totalSpan400 = next400.difference(latestDay).inDays;
    final elapsed400 = today.difference(latestDay).inDays;
    final prog400 = rem400 <= 0
        ? 1.0
        : totalSpan400 > 0
            ? (elapsed400 / totalSpan400).clamp(0.05, 0.99)
            : 0.0;

    final totalSpanComp = nextComp.difference(latestDay).inDays;
    final elapsedComp = today.difference(latestDay).inDays;
    final progComp = remComp <= 0
        ? 1.0
        : totalSpanComp > 0
            ? (elapsedComp / totalSpanComp).clamp(0.05, 0.99)
            : 0.0;

    return EligibilitySummary(
      nextWhole400Date: rem400 <= 0 ? today : next400,
      remainingDaysWhole400: rem400 < 0 ? 0 : rem400,
      whole400Progress: prog400,
      nextComponentDate: remComp <= 0 ? today : nextComp,
      remainingDaysComponent: remComp < 0 ? 0 : remComp,
      componentProgress: progComp,
      annualWholeVolumeMl: annualWholeVol,
      annualWholeLimitMl: annualWholeLimit,
      annualComponentScore: annualCompScore,
      annualComponentLimit: annualComponentScoreLimit,
      whole400BlockedByAnnualLimit: blocked400ByAnnual,
      componentBlockedByAnnualLimit: blockedCompByAnnual,
    );
  }
}
