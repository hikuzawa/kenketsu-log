import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/prefecture_stats.dart';
import '../services/donation_store.dart';
import '../services/impact_calculator.dart';
import '../theme/app_theme.dart';
import '../widgets/japan_tile_map.dart';
import '../widgets/share_card_sheet.dart';

class BadgesMapScreen extends StatelessWidget {
  const BadgesMapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<DonationStore>();
    final impact = store.impact;
    final rank = impact.rank;
    final milestoneBadges = impact.badges
        .where((b) => b.category == BadgeCategory.milestone)
        .toList();
    final specialBadges = impact.badges
        .where((b) => b.category == BadgeCategory.special)
        .toList();

    final visitedEntries = impact.visitedPrefCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Scaffold(
      appBar: AppBar(
        title: const Text('バッジ・全国マップ'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: () => ShareCardSheet.show(
                context,
                impact: impact,
                prefecture: store.userPrefecture,
                ageGroup: store.profile.ageGroup,
              ),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(99),
                ),
                textStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              icon: const Icon(Icons.ios_share_rounded, size: 15),
              label: const Text('成果をシェア'),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          // 1. Supporter Rank Banner
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primarySoft, Colors.white],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.primaryBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: rank.badgeColor.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.workspace_premium_rounded,
                        size: 26,
                        color: rank.badgeColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '現在の称号',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              rank.title,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryTint,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        '獲得 ${impact.unlockedBadgeCount}/${impact.totalBadgeCount}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        rank.nextTitle != null
                            ? '次の称号『${rank.nextTitle}』まであと${rank.remainingToNext}回'
                            : '最高ランク到達！継続的な貢献に感謝します',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    if (rank.nextTargetCount != null)
                      Text(
                        '${rank.currentCount}/${rank.nextTargetCount}回',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: rank.progress,
                    minHeight: 7,
                    backgroundColor: AppColors.primaryTint,
                    valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 2. Milestone & Volume Badges
          _BadgeSectionCard(
            title: BadgeCategory.milestone.label,
            badges: milestoneBadges,
          ),
          const SizedBox(height: 12),

          // 3. Special Badges
          _BadgeSectionCard(
            title: BadgeCategory.special.label,
            badges: specialBadges,
          ),
          const SizedBox(height: 12),

          // 4. 47-Prefecture Map Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        '訪問した都道府県マップ',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryTint,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '${impact.visitedPrefCount} / 47都道府県',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    '都道府県をタップすると訪問回数と日赤公式献血率を確認できます',
                    style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 10),
                  JapanTileMap(
                    visitedCounts: impact.visitedPrefCounts,
                    onTapPrefecture: (pref) {
                      final cnt = impact.visitedPrefCounts[pref.code] ?? 0;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          duration: const Duration(seconds: 2),
                          content: Text(
                            '${pref.name}：あなたの記録 $cnt回 ／ 公式献血率 ${pref.donationRate.toStringAsFixed(1)}%',
                          ),
                        ),
                      );
                    },
                  ),
                  if (visitedEntries.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final e in visitedEntries.take(8))
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(99),
                              border:
                                  Border.all(color: AppColors.primaryBorder),
                            ),
                            child: Text(
                              '${prefectureByCode(e.key).name} (${e.value}回)',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BadgeSectionCard extends StatelessWidget {
  const _BadgeSectionCard({required this.title, required this.badges});

  final String title;
  final List<AchievementBadge> badges;

  @override
  Widget build(BuildContext context) {
    final unlockedCount = badges.where((b) => b.unlocked).length;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Text(
                  '$unlockedCount / ${badges.length} 獲得',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: badges.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 12,
                crossAxisSpacing: 8,
                childAspectRatio: 0.76,
              ),
              itemBuilder: (context, index) {
                final b = badges[index];
                return InkWell(
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: Row(
                        children: [
                          Icon(
                            b.icon,
                            color: b.unlocked ? b.color : AppColors.textMuted,
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Text(b.title)),
                        ],
                      ),
                      content: Text(
                        '${b.description}\n\n進捗：${b.unlocked ? '達成済み ✨' : '${b.progressPct}%（${b.remainingLabel}）'}',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('閉じる'),
                        ),
                      ],
                    ),
                  ),
                  borderRadius: BorderRadius.circular(12),
                  child: Column(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: b.unlocked
                              ? b.color.withValues(alpha: 0.16)
                              : AppColors.borderSubtle,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          b.unlocked ? b.icon : Icons.lock_outline_rounded,
                          size: 23,
                          color: b.unlocked ? b.color : AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        b.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: b.unlocked
                              ? AppColors.textPrimary
                              : AppColors.textMuted,
                        ),
                      ),
                      if (!b.unlocked && b.progressPct > 0) ...[
                        const SizedBox(height: 2),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.borderSubtle,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            '${b.progressPct}%',
                            style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
