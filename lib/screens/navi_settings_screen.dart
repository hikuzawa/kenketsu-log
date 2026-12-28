import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/prefecture_stats.dart';
import '../models/donation_record.dart';
import '../services/app_urls.dart';
import '../services/donation_store.dart';
import '../services/notification_service.dart';
import '../services/pro_controller.dart';
import '../theme/app_theme.dart';
import 'widget_guide_screen.dart';

/// Sister web collaboration hub, profile/notification settings, and
/// one-time Pro upgrade (¥600: Ad-free + CSV/JSON backup & restore).
class NaviSettingsScreen extends StatelessWidget {
  const NaviSettingsScreen({super.key});

  Future<void> _launch(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _exportBackup(
    BuildContext context, {
    required bool asCsv,
  }) async {
    final store = context.read<DonationStore>();
    final pro = context.read<ProController>();
    if (!pro.isPro) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('バックアップ機能は Pro版（買い切り ¥600）で利用できます')),
      );
      return;
    }
    try {
      final dir = await getTemporaryDirectory();
      final ts = formatIsoDate(DateTime.now());
      final path = asCsv
          ? '${dir.path}/kenketsu_log_$ts.csv'
          : '${dir.path}/kenketsu_log_backup_$ts.json';
      final content =
          asCsv ? store.exportRecordsCsv() : store.exportBackupJson();
      final file = File(path);
      await file.writeAsString(content);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject: 'いのちをつなぐ献血ログ バックアップ',
        ),
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('バックアップの書き出しに失敗しました')),
        );
      }
    }
  }

  Future<void> _importBackup(BuildContext context) async {
    final store = context.read<DonationStore>();
    final pro = context.read<ProController>();
    if (!pro.isPro) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('データ復元機能は Pro版（買い切り ¥600）で利用できます')),
      );
      return;
    }
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['json', 'csv'],
      );
      if (result == null || result.files.isEmpty) return;
      final path = result.files.single.path;
      if (path == null) return;
      final text = await File(path).readAsString();
      final count = await store.importBackupText(text);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$count件の献血記録を復元しました')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('復元に失敗しました: $e')),
        );
      }
    }
  }

  Future<void> _editGenderAge(BuildContext context) async {
    final store = context.read<DonationStore>();
    var gender = store.profile.gender;
    var age = store.profile.ageGroup;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('性別・年代の設定'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '性別は日赤の次回可能間隔・年間上限計算に、年代は献血ナビ公式統計の比較に使用します。',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              SegmentedButton<DonorGender>(
                segments: const [
                  ButtonSegment(value: DonorGender.male, label: Text('男性')),
                  ButtonSegment(value: DonorGender.female, label: Text('女性')),
                ],
                selected: {gender},
                onSelectionChanged: (s) => setState(() => gender = s.first),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: age,
                decoration: const InputDecoration(
                  labelText: '年代',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final ag in kAgeGroups)
                    DropdownMenuItem(value: ag, child: Text(ag)),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => age = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('キャンセル'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(minimumSize: const Size(88, 40)),
              child: const Text('保存'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      await store.updateProfile(
        store.profile.copyWith(gender: gender, ageGroup: age),
      );
    }
  }

  Future<void> _editPrefecture(BuildContext context) async {
    final store = context.read<DonationStore>();
    var prefCode = store.profile.prefectureCode;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('お住まいの都道府県'),
          content: DropdownButtonFormField<String>(
            initialValue: prefCode,
            decoration: const InputDecoration(border: OutlineInputBorder()),
            items: [
              for (final p in kPrefectureStats)
                DropdownMenuItem(value: p.code, child: Text(p.name)),
            ],
            onChanged: (v) {
              if (v != null) setState(() => prefCode = v);
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('キャンセル'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(minimumSize: const Size(88, 40)),
              child: const Text('保存'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      await store.updateProfile(
        store.profile.copyWith(prefectureCode: prefCode),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<DonationStore>();
    final pro = context.watch<ProController>();
    final profile = store.profile;
    final pref = store.userPrefecture;

    return Scaffold(
      appBar: AppBar(title: const Text('献血ナビ・設定')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          // 1. Sister Web Collaboration Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.primaryTint,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: const Text(
                      'Web連携',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'いのちをつなぐ献血ナビ（Web連携）',
                    style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    '公式データと全国の献血ルーム情報にワンタップでアクセス',
                    style:
                        TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  _WebActionTile(
                    icon: Icons.place_rounded,
                    color: AppColors.primary,
                    title: '都道府県別 献血ルームガイド',
                    subtitle: '無料駐車場・Wi-Fi・漫画・待ち時間チェック',
                    onTap: () => _launch(AppUrls.naviRoomGuide),
                  ),
                  const SizedBox(height: 8),
                  _WebActionTile(
                    icon: Icons.fact_check_rounded,
                    color: AppColors.plasmaDark,
                    title: '今日献血できる？セルフチェック',
                    subtitle: '服薬・渡航歴・間隔を30秒で確認',
                    onTap: () => _launch(AppUrls.naviSelfCheck),
                  ),
                  const SizedBox(height: 8),
                  _WebActionTile(
                    icon: Icons.bar_chart_rounded,
                    color: AppColors.plateletDark,
                    title: '全国47都道府県 献血統計データ',
                    subtitle: 'あなたの年代・県の献血率ランキング',
                    onTap: () => _launch(AppUrls.naviStatsData),
                  ),
                  const SizedBox(height: 8),
                  _WebActionTile(
                    icon: Icons.event_available_rounded,
                    color: AppColors.coral,
                    title: 'ラブラッド（日本赤十字社 公式予約）',
                    subtitle: '献血のWeb予約・検査結果の確認（外部サイト）',
                    onTap: () => _launch(AppUrls.lovebloodOfficial),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // 2. Profile & Notification Settings
          Card(
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'あなたの設定',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  const Text(
                    '次回可能日の自動計算と公式統計の比較に使用します',
                    style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 8),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.person_outline_rounded),
                    title: Text(
                      '性別・年代：${profile.gender.label} / ${profile.ageGroup}',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _editGenderAge(context),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.map_outlined),
                    title: Text(
                      'お住まいの都道府県：${pref.name}',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _editPrefecture(context),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary:
                        const Icon(Icons.notifications_active_outlined),
                    title: Text(
                      '次回献血リマインド通知（当日朝${profile.reminderHour}:00）',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    value: profile.remindersEnabled,
                    activeThumbColor: AppColors.primary,
                    onChanged: (val) async {
                      if (val) {
                        await NotificationService.requestPermission();
                      }
                      await store.updateProfile(
                        profile.copyWith(remindersEnabled: val),
                      );
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.widgets_outlined),
                    title: const Text(
                      'ホーム画面ウィジェット設定ガイド',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const WidgetGuideScreen(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // 3. One-Time Pro Upgrade Card (¥600: Ad-free + Backup/Restore ONLY)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: pro.isPro ? AppColors.success : AppColors.primaryBorder,
                width: 1.5,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        pro.isPro
                            ? 'いのちをつなぐ献血ログ Pro（有効）'
                            : 'いのちをつなぐ献血ログ Pro（買い切り ${pro.priceLabel}）',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: pro.isPro ? AppColors.success : AppColors.primary,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    pro.isPro ? '購入済み · 応援ありがとうございます' : '月額なし・1回限り',
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const _PerkRow(text: 'すべての広告を永久に非表示'),
                const SizedBox(height: 6),
                const _PerkRow(text: '記録データのバックアップ＆復元（CSV / JSON）'),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    '※記録回数・バッジ・全国マップ・ウィジェットは無料のまま無制限で使えます。個人開発の運営応援にもつながります。',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ),
                if (pro.statusMessage != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    pro.statusMessage!,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                if (!pro.isPro) ...[
                  FilledButton(
                    onPressed: pro.isBusy ? null : () => pro.buyPro(),
                    child: Text(
                      pro.isBusy
                          ? '処理中...'
                          : '${pro.priceLabel} で Pro を購入する',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Center(
                    child: TextButton(
                      onPressed:
                          pro.isBusy ? null : () => pro.restorePurchases(),
                      child: const Text(
                        '購入を復元する',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              _exportBackup(context, asCsv: false),
                          icon: const Icon(Icons.download_rounded, size: 17),
                          label: const Text('JSON書出'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              _exportBackup(context, asCsv: true),
                          icon: const Icon(Icons.table_chart_outlined, size: 17),
                          label: const Text('CSV書出'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _importBackup(context),
                      icon: const Icon(Icons.upload_file_rounded, size: 18),
                      label: const Text('バックアップ（JSON / CSV）から復元'),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 4. Privacy Policy & Red Cross Non-Official Disclaimer
          Center(
            child: TextButton(
              onPressed: () => _launch(AppUrls.privacyPolicy),
              child: const Text(
                'プライバシーポリシー',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              '※本アプリは日本赤十字社非公式の個人記録支援アプリです。献血基準・次回可能日の最終判断は、献血会場の医師および日本赤十字社公式案内（ラブラッド）をご確認ください。',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                color: AppColors.textMuted,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WebActionTile extends StatelessWidget {
  const _WebActionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, size: 20, color: color),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _PerkRow extends StatelessWidget {
  const _PerkRow({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(
          Icons.check_circle_rounded,
          size: 18,
          color: AppColors.primary,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
