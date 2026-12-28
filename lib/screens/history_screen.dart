import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/prefecture_stats.dart';
import '../models/donation_record.dart';
import '../services/donation_store.dart';
import '../theme/app_theme.dart';
import 'record_sheet.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  DonationType? _filter;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<DonationStore>();
    final allRecords = store.records;
    final filtered = _filter == null
        ? allRecords
        : allRecords.where((r) => r.type == _filter).toList();
    final pastCount = store.profile.pastOffset.totalCount;

    return Scaffold(
      appBar: AppBar(
        title: const Text('献血の記録'),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '通算 ${store.impact.totalCount}回',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('すべて'),
                  selected: _filter == null,
                  onSelected: (_) => setState(() => _filter = null),
                ),
                const SizedBox(width: 8),
                for (final t in DonationType.values) ...[
                  FilterChip(
                    label: Text(t.shortLabel),
                    selected: _filter == t,
                    selectedColor: t.color.withValues(alpha: 0.18),
                    onSelected: (_) => setState(
                      () => _filter = _filter == t ? null : t,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          if (pastCount > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  '＋ アプリ導入前の過去回数：$pastCount回（累計 ${store.profile.pastOffset.totalVolumeMl}mL）を合算中',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: const BoxDecoration(
                              color: AppColors.primarySoft,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.water_drop_outlined,
                              size: 32,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'まだ記録がありません',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            '下の「＋」ボタンから、3タップで献血を記録できます。\nすでに献血経験がある方は過去回数の一括登録も可能です。',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: () => RecordSheet.show(context),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(200, 44),
                            ),
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('献血を記録する'),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final r = filtered[index];
                      final pref = prefectureByCode(r.prefectureCode);
                      return Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          leading: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: r.type.color.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              Icons.water_drop_rounded,
                              color: r.type.color,
                            ),
                          ),
                          title: Row(
                            children: [
                              Text(
                                r.type.label,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '+${r.type.volumeMl}mL',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: r.type.badgeTextColor,
                                ),
                              ),
                            ],
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 3),
                              Text(
                                '${formatJpDateWithWeekday(r.date)} · ${pref.shortName}${r.roomName.isNotEmpty ? ' ${r.roomName}' : ''}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              if (r.note.isNotEmpty) ...[
                                const SizedBox(height: 3),
                                Text(
                                  r.note,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          trailing: PopupMenuButton<String>(
                            onSelected: (v) async {
                              if (v == 'edit') {
                                await RecordSheet.show(context, editing: r);
                              } else if (v == 'delete') {
                                await store.deleteRecord(r.id);
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'edit',
                                child: Text('編集'),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('削除'),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
