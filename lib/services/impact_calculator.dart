import 'package:flutter/material.dart';

import '../models/donation_record.dart';
import '../theme/app_theme.dart';

enum BadgeCategory {
  milestone,
  special;

  String get label => switch (this) {
        BadgeCategory.milestone => '回数・献血量バッジ',
        BadgeCategory.special => 'スペシャルバッジ',
      };
}

class AchievementBadge {
  const AchievementBadge({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.icon,
    required this.color,
    required this.unlocked,
    required this.progress,
    required this.remainingLabel,
  });

  final String id;
  final String title;
  final String description;
  final BadgeCategory category;
  final IconData icon;
  final Color color;
  final bool unlocked;
  final double progress;
  final String remainingLabel;

  int get progressPct => (progress * 100).round().clamp(0, 100);
}

class SupporterRank {
  const SupporterRank({
    required this.title,
    required this.nextTitle,
    required this.currentCount,
    required this.nextTargetCount,
    required this.badgeColor,
  });

  final String title;
  final String? nextTitle;
  final int currentCount;
  final int? nextTargetCount;
  final Color badgeColor;

  int get remainingToNext => nextTargetCount == null
      ? 0
      : (nextTargetCount! - currentCount).clamp(0, nextTargetCount!);

  double get progress => nextTargetCount == null || nextTargetCount == 0
      ? 1.0
      : (currentCount / nextTargetCount!).clamp(0.0, 1.0);
}

class ImpactSummary {
  const ImpactSummary({
    required this.totalCount,
    required this.totalVolumeMl,
    required this.estimatedPeople,
    required this.peopleGoalTarget,
    required this.peopleWhole400,
    required this.peopleWhole200,
    required this.peoplePlasma,
    required this.peoplePlatelet,
    required this.countWhole400,
    required this.countWhole200,
    required this.countPlasma,
    required this.countPlatelet,
    required this.visitedPrefCounts,
    required this.rank,
    required this.badges,
  });

  final int totalCount;
  final int totalVolumeMl;
  final int estimatedPeople;
  final int peopleGoalTarget;

  final int peopleWhole400;
  final int peopleWhole200;
  final int peoplePlasma;
  final int peoplePlatelet;

  final int countWhole400;
  final int countWhole200;
  final int countPlasma;
  final int countPlatelet;

  final Map<String, int> visitedPrefCounts;
  final SupporterRank rank;
  final List<AchievementBadge> badges;

  double get totalLiters => totalVolumeMl / 1000.0;

  /// Adult whole blood volume ≈ 4,500 mL (4.5 L).
  double get adultBloodEquivalents => totalVolumeMl / 4500.0;

  int get unlockedBadgeCount => badges.where((b) => b.unlocked).length;
  int get totalBadgeCount => badges.length;
  int get visitedPrefCount => visitedPrefCounts.length;

  int get remainingPeopleToGoal =>
      (peopleGoalTarget - estimatedPeople).clamp(0, peopleGoalTarget);

  /// Closest locked badge with highest progress for the Home preview card.
  AchievementBadge? get nextClosestBadge {
    final locked = badges.where((b) => !b.unlocked).toList();
    if (locked.isEmpty) return null;
    locked.sort((a, b) => b.progress.compareTo(a.progress));
    return locked.first;
  }
}

class ImpactCalculator {
  ImpactCalculator._();

  static int computePeopleGoalTarget(int estimatedPeople) {
    const tiers = [15, 30, 50, 100, 150, 200, 300, 500];
    for (final t in tiers) {
      if (estimatedPeople < t) return t;
    }
    return ((estimatedPeople ~/ 100) + 1) * 100;
  }

  static SupporterRank computeRank(int totalCount) {
    if (totalCount >= 100) {
      return SupporterRank(
        title: 'レジェンドサポーター',
        nextTitle: null,
        currentCount: totalCount,
        nextTargetCount: null,
        badgeColor: AppColors.plateletDark,
      );
    }
    if (totalCount >= 50) {
      return SupporterRank(
        title: 'プラチナサポーター',
        nextTitle: 'レジェンド（100回）',
        currentCount: totalCount,
        nextTargetCount: 100,
        badgeColor: AppColors.plasmaDark,
      );
    }
    if (totalCount >= 30) {
      return SupporterRank(
        title: 'ゴールドサポーター',
        nextTitle: 'プラチナ（50回）',
        currentCount: totalCount,
        nextTargetCount: 50,
        badgeColor: AppColors.platelet,
      );
    }
    if (totalCount >= 10) {
      return SupporterRank(
        title: 'シルバーサポーター',
        nextTitle: 'ゴールド（30回）',
        currentCount: totalCount,
        nextTargetCount: 30,
        badgeColor: const Color(0xFF94A3B8),
      );
    }
    if (totalCount >= 1) {
      return SupporterRank(
        title: 'ブロンズサポーター',
        nextTitle: 'シルバー（10回）',
        currentCount: totalCount,
        nextTargetCount: 10,
        badgeColor: const Color(0xFFD97706),
      );
    }
    return const SupporterRank(
      title: '献血ビギナー',
      nextTitle: 'ブロンズ（初回）',
      currentCount: 0,
      nextTargetCount: 1,
      badgeColor: AppColors.primary,
    );
  }

  static ImpactSummary compute({
    required List<DonationRecord> records,
    required PastDonationOffset pastOffset,
  }) {
    var c400 = pastOffset.whole400;
    var c200 = pastOffset.whole200;
    var cPlasma = pastOffset.plasma;
    var cPlatelet = pastOffset.platelet;

    final prefCounts = <String, int>{};
    final roomSet = <String>{};
    final years = <int>{};
    var hasWinter = false;
    var hasSummer = false;

    for (final r in records) {
      switch (r.type) {
        case DonationType.whole400:
          c400++;
        case DonationType.whole200:
          c200++;
        case DonationType.plasma:
          cPlasma++;
        case DonationType.platelet:
          cPlatelet++;
      }
      if (r.prefectureCode.isNotEmpty) {
        prefCounts[r.prefectureCode] = (prefCounts[r.prefectureCode] ?? 0) + 1;
      }
      final rn = r.roomName.trim();
      if (rn.isNotEmpty) {
        roomSet.add('${r.prefectureCode}:$rn');
      }
      final dt = r.date;
      years.add(dt.year);
      if (dt.month == 12 || dt.month == 1 || dt.month == 2) {
        hasWinter = true;
      }
      if (dt.month == 7 || dt.month == 8) {
        hasSummer = true;
      }
    }

    // Check consecutive years
    final sortedYears = years.toList()..sort();
    var maxConsecutiveYears = sortedYears.isEmpty ? 0 : 1;
    var run = 1;
    for (var i = 1; i < sortedYears.length; i++) {
      if (sortedYears[i] == sortedYears[i - 1] + 1) {
        run++;
        if (run > maxConsecutiveYears) maxConsecutiveYears = run;
      } else {
        run = 1;
      }
    }

    final totalCount = c400 + c200 + cPlasma + cPlatelet;
    final totalVolMl = c400 * DonationType.whole400.volumeMl +
        c200 * DonationType.whole200.volumeMl +
        cPlasma * DonationType.plasma.volumeMl +
        cPlatelet * DonationType.platelet.volumeMl;

    final p400 = c400 * 3;
    final p200 = c200 * 3;
    final pPlasma = cPlasma * 3;
    final pPlatelet = cPlatelet * 3;
    final estPeople = p400 + p200 + pPlasma + pPlatelet;

    final distinctTypes = [c400, c200, cPlasma, cPlatelet]
        .where((c) => c > 0)
        .length;
    final prefCount = prefCounts.length;

    AchievementBadge countBadge(
      String id,
      String title,
      int target,
      IconData icon,
      Color color,
    ) {
      final rem = (target - totalCount).clamp(0, target);
      return AchievementBadge(
        id: id,
        title: title,
        description: '献血を通算$target回達成する',
        category: BadgeCategory.milestone,
        icon: icon,
        color: color,
        unlocked: totalCount >= target,
        progress: (totalCount / target).clamp(0.0, 1.0),
        remainingLabel: rem == 0 ? '達成済み' : 'あと$rem回',
      );
    }

    AchievementBadge volBadge(
      String id,
      String title,
      int targetMl,
      String targetLabel,
      IconData icon,
      Color color,
    ) {
      final rem = (targetMl - totalVolMl).clamp(0, targetMl);
      final remText = rem == 0
          ? '達成済み'
          : rem >= 1000
              ? 'あと${(rem / 1000).toStringAsFixed(1)}L'
              : 'あと${rem}mL';
      return AchievementBadge(
        id: id,
        title: title,
        description: '累計献血量 $targetLabel を達成する',
        category: BadgeCategory.milestone,
        icon: icon,
        color: color,
        unlocked: totalVolMl >= targetMl,
        progress: (totalVolMl / targetMl).clamp(0.0, 1.0),
        remainingLabel: remText,
      );
    }

    // Exact 24 badges (14 milestone/volume + 10 special)
    final badges = <AchievementBadge>[
      // Count milestones (8)
      countBadge('cnt_1', '初回献血', 1, Icons.water_drop_rounded, AppColors.primary),
      countBadge('cnt_3', '3回達成', 3, Icons.favorite_rounded, AppColors.coral),
      countBadge('cnt_5', '5回達成', 5, Icons.volunteer_activism_rounded, AppColors.primary),
      countBadge('cnt_10', '10回達成', 10, Icons.star_rounded, AppColors.platelet),
      countBadge('cnt_20', '20回達成', 20, Icons.auto_awesome_rounded, AppColors.plasma),
      countBadge('cnt_30', '30回達成', 30, Icons.workspace_premium_rounded, AppColors.plateletDark),
      countBadge('cnt_50', '50回達成', 50, Icons.military_tech_rounded, AppColors.primaryDark),
      countBadge('cnt_100', '100回達成', 100, Icons.emoji_events_rounded, AppColors.plateletDark),
      // Volume milestones (6)
      volBadge('vol_1l', '累計1L', 1000, '1.0L', Icons.opacity_rounded, AppColors.plasma),
      volBadge('vol_2l', '累計2L', 2000, '2.0L', Icons.local_drink_rounded, AppColors.coral),
      volBadge('vol_adult', '成人1人分', 4500, '4.5L（成人1人分の全血液量）', Icons.accessibility_new_rounded, AppColors.primary),
      volBadge('vol_5l', '累計5L達成', 5000, '5.0L', Icons.water_drop_outlined, AppColors.primary),
      volBadge('vol_10l', '累計10L', 10000, '10.0L', Icons.diamond_rounded, AppColors.plasmaDark),
      volBadge('vol_20l', '累計20L', 20000, '20.0L', Icons.public_rounded, AppColors.plateletDark),
      // Special badges (10)
      AchievementBadge(
        id: 'sp_winter',
        title: '冬の貢献',
        description: '血液が不足しやすい12〜2月に献血する',
        category: BadgeCategory.special,
        icon: Icons.ac_unit_rounded,
        color: AppColors.plasma,
        unlocked: hasWinter,
        progress: hasWinter ? 1.0 : 0.0,
        remainingLabel: hasWinter ? '達成済み' : '12〜2月に記録',
      ),
      AchievementBadge(
        id: 'sp_summer',
        title: '夏の貢献',
        description: '7〜8月の夏休みシーズンに献血する',
        category: BadgeCategory.special,
        icon: Icons.wb_sunny_rounded,
        color: AppColors.platelet,
        unlocked: hasSummer,
        progress: hasSummer ? 1.0 : 0.0,
        remainingLabel: hasSummer ? '達成済み' : '7〜8月に記録',
      ),
      AchievementBadge(
        id: 'sp_all_types',
        title: '全4種別',
        description: '400mL・200mL・血漿・血小板のすべてを経験',
        category: BadgeCategory.special,
        icon: Icons.palette_rounded,
        color: AppColors.primary,
        unlocked: distinctTypes >= 4,
        progress: (distinctTypes / 4).clamp(0.0, 1.0),
        remainingLabel: distinctTypes >= 4 ? '達成済み' : 'あと${4 - distinctTypes}種別',
      ),
      AchievementBadge(
        id: 'sp_plasma',
        title: '血漿デビュー',
        description: '血漿成分献血を初めて記録する',
        category: BadgeCategory.special,
        icon: Icons.science_rounded,
        color: AppColors.plasmaDark,
        unlocked: cPlasma >= 1,
        progress: cPlasma >= 1 ? 1.0 : 0.0,
        remainingLabel: cPlasma >= 1 ? '達成済み' : '血漿を1回記録',
      ),
      AchievementBadge(
        id: 'sp_platelet',
        title: '血小板デビュー',
        description: '有効期限4日間の血小板成分献血を記録する',
        category: BadgeCategory.special,
        icon: Icons.bolt_rounded,
        color: AppColors.plateletDark,
        unlocked: cPlatelet >= 1,
        progress: cPlatelet >= 1 ? 1.0 : 0.0,
        remainingLabel: cPlatelet >= 1 ? '達成済み' : '血小板を1回記録',
      ),
      AchievementBadge(
        id: 'sp_pref_3',
        title: '3県制覇',
        description: '3つ以上の都道府県で献血を記録する',
        category: BadgeCategory.special,
        icon: Icons.place_rounded,
        color: AppColors.primary,
        unlocked: prefCount >= 3,
        progress: (prefCount / 3).clamp(0.0, 1.0),
        remainingLabel: prefCount >= 3 ? '達成済み' : 'あと${3 - prefCount}県',
      ),
      AchievementBadge(
        id: 'sp_pref_10',
        title: '10県制覇',
        description: '10都道府県以上で献血を記録する',
        category: BadgeCategory.special,
        icon: Icons.map_rounded,
        color: AppColors.coral,
        unlocked: prefCount >= 10,
        progress: (prefCount / 10).clamp(0.0, 1.0),
        remainingLabel: prefCount >= 10 ? '達成済み' : 'あと${10 - prefCount}県',
      ),
      AchievementBadge(
        id: 'sp_pref_47',
        title: '全国制覇',
        description: '47都道府県すべてで献血を記録する',
        category: BadgeCategory.special,
        icon: Icons.flag_rounded,
        color: AppColors.plateletDark,
        unlocked: prefCount >= 47,
        progress: (prefCount / 47).clamp(0.0, 1.0),
        remainingLabel: prefCount >= 47 ? '達成済み' : 'あと${47 - prefCount}県',
      ),
      AchievementBadge(
        id: 'sp_streak_yr',
        title: '連続年記録',
        description: '2年連続で献血を継続して記録する',
        category: BadgeCategory.special,
        icon: Icons.calendar_month_rounded,
        color: AppColors.platelet,
        unlocked: maxConsecutiveYears >= 2,
        progress: (maxConsecutiveYears / 2).clamp(0.0, 1.0),
        remainingLabel: maxConsecutiveYears >= 2 ? '達成済み' : '翌年も継続',
      ),
      AchievementBadge(
        id: 'sp_rooms_5',
        title: 'ルーム巡り',
        description: '5か所以上の献血ルーム・会場を訪問する',
        category: BadgeCategory.special,
        icon: Icons.storefront_rounded,
        color: AppColors.plasma,
        unlocked: roomSet.length >= 5,
        progress: (roomSet.length / 5).clamp(0.0, 1.0),
        remainingLabel:
            roomSet.length >= 5 ? '達成済み' : 'あと${5 - roomSet.length}会場',
      ),
    ];

    return ImpactSummary(
      totalCount: totalCount,
      totalVolumeMl: totalVolMl,
      estimatedPeople: estPeople,
      peopleGoalTarget: computePeopleGoalTarget(estPeople),
      peopleWhole400: p400,
      peopleWhole200: p200,
      peoplePlasma: pPlasma,
      peoplePlatelet: pPlatelet,
      countWhole400: c400,
      countWhole200: c200,
      countPlasma: cPlasma,
      countPlatelet: cPlatelet,
      visitedPrefCounts: prefCounts,
      rank: computeRank(totalCount),
      badges: badges,
    );
  }

  /// Predicts newly unlocked badges when hypothetically adding [draft].
  static List<AchievementBadge> previewNewBadges({
    required List<DonationRecord> existing,
    required PastDonationOffset pastOffset,
    required DonationRecord draft,
  }) {
    final before = compute(records: existing, pastOffset: pastOffset);
    final after = compute(records: [...existing, draft], pastOffset: pastOffset);
    final unlockedBefore = {
      for (final b in before.badges)
        if (b.unlocked) b.id,
    };
    return after.badges
        .where((b) => b.unlocked && !unlockedBefore.contains(b.id))
        .toList();
  }
}
