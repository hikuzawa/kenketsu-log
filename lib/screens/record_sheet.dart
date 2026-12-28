import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/prefecture_stats.dart';
import '../models/donation_record.dart';
import '../services/donation_store.dart';
import '../services/impact_calculator.dart';
import '../theme/app_theme.dart';

/// Fast 3-tap donation recording modal (matching Stitch Screen 2).
/// Intentionally omits manual blood test inputs for effortless 5-second logging.
class RecordSheet extends StatefulWidget {
  const RecordSheet({super.key, this.editing});

  final DonationRecord? editing;

  static Future<void> show(
    BuildContext context, {
    DonationRecord? editing,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => RecordSheet(editing: editing),
    );
  }

  @override
  State<RecordSheet> createState() => _RecordSheetState();
}

class _RecordSheetState extends State<RecordSheet> {
  late DonationType _type;
  late DateTime _date;
  late String _prefCode;
  late TextEditingController _roomController;
  late TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    final store = context.read<DonationStore>();
    final editing = widget.editing;
    _type = editing?.type ?? DonationType.whole400;
    _date = editing?.date ?? DateTime.now();
    _prefCode = editing?.prefectureCode ?? store.profile.prefectureCode;
    _roomController = TextEditingController(text: editing?.roomName ?? '');
    _noteController = TextEditingController(text: editing?.note ?? '');
  }

  @override
  void dispose() {
    _roomController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  DonationRecord _buildDraft() {
    return DonationRecord(
      id: widget.editing?.id ??
          'don_${DateTime.now().microsecondsSinceEpoch}',
      type: _type,
      dateIso: formatIsoDate(_date),
      prefectureCode: _prefCode,
      roomName: _roomController.text.trim(),
      note: _noteController.text.trim(),
      createdAtIso:
          widget.editing?.createdAtIso ?? DateTime.now().toIso8601String(),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000, 1, 1),
      lastDate: DateTime.now(),
      locale: const Locale('ja', 'JP'),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  Future<void> _save() async {
    final store = context.read<DonationStore>();
    final draft = _buildDraft();
    if (widget.editing != null) {
      await store.updateRecord(draft);
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('献血記録を更新しました')),
        );
      }
      return;
    }

    final unlocked = await store.addRecord(draft);
    if (!mounted) return;
    Navigator.pop(context);
    final msg = unlocked.isNotEmpty
        ? '記録しました！ 🎉 バッジ「${unlocked.first.title}」を獲得！'
        : '献血を記録しました（+${_type.volumeMl}mL）';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _openPastOffsetDialog() async {
    final store = context.read<DonationStore>();
    final cur = store.profile.pastOffset;
    final c400 = TextEditingController(text: '${cur.whole400}');
    final c200 = TextEditingController(text: '${cur.whole200}');
    final cPl = TextEditingController(text: '${cur.plasma}');
    final cPt = TextEditingController(text: '${cur.platelet}');

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('過去の回数を一括登録'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'アプリ導入前の通算回数を入力すると、累計リットル・人型ドット・バッジへすぐに反映されます。',
                style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              _PastCountField(label: '400mL 全血（回）', controller: c400),
              const SizedBox(height: 8),
              _PastCountField(label: '200mL 全血（回）', controller: c200),
              const SizedBox(height: 8),
              _PastCountField(label: '血漿成分献血（回）', controller: cPl),
              const SizedBox(height: 8),
              _PastCountField(label: '血小板成分献血（回）', controller: cPt),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('キャンセル'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(minimumSize: const Size(96, 40)),
            child: const Text('保存'),
          ),
        ],
      ),
    );

    if (saved == true) {
      int parseInt(TextEditingController c) =>
          (int.tryParse(c.text.trim()) ?? 0).clamp(0, 999);
      final nextOffset = PastDonationOffset(
        whole400: parseInt(c400),
        whole200: parseInt(c200),
        plasma: parseInt(cPl),
        platelet: parseInt(cPt),
      );
      await store.updateProfile(
        store.profile.copyWith(pastOffset: nextOffset),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('過去回数（計${nextOffset.totalCount}回）を反映しました'),
          ),
        );
      }
    }
    c400.dispose();
    c200.dispose();
    cPl.dispose();
    cPt.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<DonationStore>();
    final draft = _buildDraft();
    final isEditing = widget.editing != null;

    final existingForPreview = isEditing
        ? store.records.where((r) => r.id != widget.editing!.id).toList()
        : store.records;
    final afterImpact = ImpactCalculator.compute(
      records: [...existingForPreview, draft],
      pastOffset: store.profile.pastOffset,
    );
    final newBadges = isEditing
        ? const <AchievementBadge>[]
        : ImpactCalculator.previewNewBadges(
            existing: store.records,
            pastOffset: store.profile.pastOffset,
            draft: draft,
          );
    final rooms = popularRoomsForPref(_prefCode);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.92,
        minChildSize: 0.65,
        maxChildSize: 0.96,
        builder: (_, scrollController) {
          return Column(
            children: [
              // Header
              Container(
                padding: const EdgeInsets.fromLTRB(8, 10, 12, 10),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                  border: Border(
                    bottom: BorderSide(color: AppColors.borderSubtle),
                  ),
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                    Expanded(
                      child: Text(
                        isEditing ? '献血記録を編集' : '献血を記録する',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (!isEditing)
                      TextButton(
                        onPressed: _openPastOffsetDialog,
                        child: const Text(
                          '過去の回数を一括登録',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Step 1: Donation type
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(15),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Text(
                                  '1. 献血の種別を選ぶ',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Spacer(),
                                Text(
                                  'タップで選択',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            GridView.count(
                              crossAxisCount: 2,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              mainAxisSpacing: 10,
                              crossAxisSpacing: 10,
                              childAspectRatio: 1.48,
                              children: [
                                for (final t in DonationType.values)
                                  _TypeSelectTile(
                                    type: t,
                                    selected: _type == t,
                                    onTap: () => setState(() => _type = t),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Step 2: Date & Location
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(15),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '2. 日付と場所',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 10),
                            InkWell(
                              onTap: _pickDate,
                              borderRadius: BorderRadius.circular(12),
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.calendar_today_rounded,
                                      size: 18,
                                      color: AppColors.textSecondary,
                                    ),
                                    const SizedBox(width: 8),
                                    const Text(
                                      '献血日',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      formatJpDateWithWeekday(_date),
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(
                                      Icons.chevron_right_rounded,
                                      size: 18,
                                      color: AppColors.textMuted,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const Divider(height: 1),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.place_outlined,
                                    size: 19,
                                    color: AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: 8),
                                  const Text(
                                    '都道府県',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const Spacer(),
                                  DropdownButton<String>(
                                    value: _prefCode,
                                    underline: const SizedBox.shrink(),
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                    items: [
                                      for (final p in kPrefectureStats)
                                        DropdownMenuItem(
                                          value: p.code,
                                          child: Text(p.name),
                                        ),
                                    ],
                                    onChanged: (v) {
                                      if (v != null) {
                                        setState(() => _prefCode = v);
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ),
                            const Divider(height: 1),
                            const SizedBox(height: 10),
                            const Text(
                              '献血ルーム・会場（任意）',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (final r in rooms)
                                  ActionChip(
                                    label: Text(
                                      r,
                                      style: const TextStyle(fontSize: 11.5),
                                    ),
                                    backgroundColor: _roomController.text == r
                                        ? AppColors.primaryTint
                                        : AppColors.background,
                                    side: BorderSide(
                                      color: _roomController.text == r
                                          ? AppColors.primary
                                          : AppColors.border,
                                    ),
                                    onPressed: () {
                                      setState(() => _roomController.text = r);
                                    },
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _roomController,
                              decoration: InputDecoration(
                                hintText: '例：新宿西口献血ルーム / 献血バス',
                                hintStyle: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textMuted,
                                ),
                                filled: true,
                                fillColor: AppColors.background,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 11,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                    color: AppColors.border,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                    color: AppColors.border,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Step 3: Optional Memo
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(15),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '3. ひとことメモ（任意）',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _noteController,
                              maxLines: 2,
                              decoration: InputDecoration(
                                hintText: '体調やもらった記念品などをメモ（例：アイスが美味しかった）',
                                hintStyle: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textMuted,
                                ),
                                filled: true,
                                fillColor: AppColors.background,
                                contentPadding: const EdgeInsets.all(12),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                    color: AppColors.border,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                    color: AppColors.border,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Live Reward Preview
                    Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.primaryBorder),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.celebration_rounded,
                              size: 18,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              newBadges.isNotEmpty
                                  ? '保存すると累計 ${afterImpact.totalLiters.toStringAsFixed(1)}L・推定最大${afterImpact.estimatedPeople}人分に到達！バッジ『${newBadges.first.title}』獲得！'
                                  : '保存すると累計 ${afterImpact.totalLiters.toStringAsFixed(1)}L（通算${afterImpact.totalCount}回・推定最大${afterImpact.estimatedPeople}人分）になります！',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: FilledButton(
                    onPressed: _save,
                    child: Text(
                      isEditing
                          ? '変更を保存する'
                          : 'この内容で記録する（+${_type.volumeMl}mL）',
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TypeSelectTile extends StatelessWidget {
  const _TypeSelectTile({
    required this.type,
    required this.selected,
    required this.onTap,
  });

  final DonationType type;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: selected ? type.softColor : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? type.color : AppColors.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: type.color.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.water_drop_rounded,
                    size: 17,
                    color: type.color,
                  ),
                ),
                const Spacer(),
                if (selected)
                  Icon(
                    Icons.check_circle_rounded,
                    size: 18,
                    color: type.color,
                  ),
              ],
            ),
            const Spacer(),
            Text(
              type.label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 3),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: type.color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                type.subtitleBadge,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: type.badgeTextColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PastCountField extends StatelessWidget {
  const _PastCountField({required this.label, required this.controller});

  final String label;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
        SizedBox(
          width: 78,
          child: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.right,
            decoration: InputDecoration(
              isDense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
