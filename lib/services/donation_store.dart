import 'dart:convert';

import 'package:csv/csv.dart';
import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/prefecture_stats.dart';
import '../models/donation_record.dart';
import 'impact_calculator.dart';
import 'notification_service.dart';
import 'red_cross_rules.dart';
import 'widget_sync_service.dart';

class DonationStore extends ChangeNotifier {
  DonationStore({bool enablePlatformSideEffects = true})
      : _enablePlatformSideEffects = enablePlatformSideEffects;

  static const String _prefKeyRecords = 'kenketsu_log_records_v1';
  static const String _prefKeyProfile = 'kenketsu_log_profile_v1';
  static const String _prefKeyLastReviewIso = 'kenketsu_log_last_review_v1';

  final bool _enablePlatformSideEffects;

  List<DonationRecord> _records = [];
  UserProfile _profile = const UserProfile();
  bool _loaded = false;

  bool get isLoaded => _loaded;
  List<DonationRecord> get records => List.unmodifiable(_records);
  UserProfile get profile => _profile;

  ImpactSummary get impact => ImpactCalculator.compute(
        records: _records,
        pastOffset: _profile.pastOffset,
      );

  EligibilitySummary eligibility({DateTime? now}) => RedCrossRules.evaluate(
        records: _records,
        gender: _profile.gender,
        now: now,
      );

  PrefectureStat get userPrefecture =>
      prefectureByCode(_profile.prefectureCode);

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final rawRecords = prefs.getString(_prefKeyRecords);
    if (rawRecords != null && rawRecords.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawRecords);
        if (decoded is List) {
          _records = decoded
              .whereType<Map<String, dynamic>>()
              .map(DonationRecord.fromJson)
              .toList()
            ..sort((a, b) => b.dateIso.compareTo(a.dateIso));
        }
      } catch (_) {
        _records = [];
      }
    }
    final rawProfile = prefs.getString(_prefKeyProfile);
    if (rawProfile != null && rawProfile.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawProfile);
        if (decoded is Map<String, dynamic>) {
          _profile = UserProfile.fromJson(decoded);
        }
      } catch (_) {
        _profile = const UserProfile();
      }
    }
    _loaded = true;
    notifyListeners();
    await _syncSideEffects();
  }

  Future<List<AchievementBadge>> addRecord(DonationRecord record) async {
    final newlyUnlocked = ImpactCalculator.previewNewBadges(
      existing: _records,
      pastOffset: _profile.pastOffset,
      draft: record,
    );
    _records = [..._records, record]
      ..sort((a, b) => b.dateIso.compareTo(a.dateIso));
    await _persist();
    notifyListeners();
    await _syncSideEffects();
    await _maybeRequestReview();
    return newlyUnlocked;
  }

  Future<void> updateRecord(DonationRecord updated) async {
    _records = [
      for (final r in _records)
        if (r.id == updated.id) updated else r,
    ]..sort((a, b) => b.dateIso.compareTo(a.dateIso));
    await _persist();
    notifyListeners();
    await _syncSideEffects();
  }

  Future<void> deleteRecord(String id) async {
    _records = _records.where((r) => r.id != id).toList();
    await _persist();
    notifyListeners();
    await _syncSideEffects();
  }

  Future<void> updateProfile(UserProfile next) async {
    _profile = next;
    await _persist();
    notifyListeners();
    await _syncSideEffects();
  }

  /// Export full app backup (records + profile + past offset) as formatted JSON.
  String exportBackupJson() {
    final payload = {
      'schema': 'kenketsu_log_backup_v1',
      'exportedAt': DateTime.now().toIso8601String(),
      'profile': _profile.toJson(),
      'records': _records.map((r) => r.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Export donation records as UTF-8 CSV (Excel-friendly with Japanese headers).
  String exportRecordsCsv() {
    final rows = <List<dynamic>>[
      ['id', 'date', 'type', 'type_label', 'volume_ml', 'prefecture_code', 'prefecture', 'room_name', 'note'],
      for (final r in _records)
        [
          r.id,
          r.dateIso,
          r.type.id,
          r.type.label,
          r.type.volumeMl,
          r.prefectureCode,
          prefectureByCode(r.prefectureCode).name,
          r.roomName,
          r.note,
        ],
    ];
    return const ListToCsvConverter().convert(rows);
  }

  /// Restore from JSON backup or CSV export. Returns number of restored records.
  Future<int> importBackupText(String content) async {
    final trimmed = content.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('バックアップファイルが空です。');
    }

    if (trimmed.startsWith('{')) {
      final decoded = jsonDecode(trimmed);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('JSONバックアップの形式が正しくありません。');
      }
      final rawList = decoded['records'];
      if (rawList is! List) {
        throw const FormatException('records フィールドが見つかりません。');
      }
      final parsed = rawList
          .whereType<Map<String, dynamic>>()
          .map(DonationRecord.fromJson)
          .toList()
        ..sort((a, b) => b.dateIso.compareTo(a.dateIso));
      _records = parsed;
      if (decoded['profile'] is Map<String, dynamic>) {
        _profile =
            UserProfile.fromJson(decoded['profile'] as Map<String, dynamic>);
      }
      await _persist();
      notifyListeners();
      await _syncSideEffects();
      return parsed.length;
    }

    // CSV import
    final rows = const CsvToListConverter(eol: '\n').convert(trimmed);
    if (rows.length < 2) {
      throw const FormatException('CSVデータに記録行がありません。');
    }
    final restored = <DonationRecord>[];
    for (var i = 1; i < rows.length; i++) {
      final row = rows[i];
      if (row.length < 3) continue;
      final id = row[0].toString().trim().isNotEmpty
          ? row[0].toString().trim()
          : 'csv_${DateTime.now().microsecondsSinceEpoch}_$i';
      final dateIso = row[1].toString().trim();
      final type = DonationType.fromId(row[2].toString().trim());
      final prefCode =
          row.length > 5 ? row[5].toString().trim().padLeft(2, '0') : '13';
      final room = row.length > 7 ? row[7].toString().trim() : '';
      final note = row.length > 8 ? row[8].toString().trim() : '';
      restored.add(
        DonationRecord(
          id: id,
          type: type,
          dateIso: dateIso,
          prefectureCode: prefCode,
          roomName: room,
          note: note,
          createdAtIso: DateTime.now().toIso8601String(),
        ),
      );
    }
    if (restored.isEmpty) {
      throw const FormatException('読み込める記録がありませんでした。');
    }
    _records = restored..sort((a, b) => b.dateIso.compareTo(a.dateIso));
    await _persist();
    notifyListeners();
    await _syncSideEffects();
    return restored.length;
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefKeyRecords,
      jsonEncode(_records.map((r) => r.toJson()).toList()),
    );
    await prefs.setString(_prefKeyProfile, jsonEncode(_profile.toJson()));
  }

  Future<void> _syncSideEffects() async {
    if (!_enablePlatformSideEffects) return;
    final elig = eligibility();
    await WidgetSyncService.sync(impact: impact, eligibility: elig);
    await NotificationService.syncReminders(
      profile: _profile,
      eligibility: elig,
    );
  }

  Future<void> _maybeRequestReview() async {
    if (!_enablePlatformSideEffects || kIsWeb) return;
    if (_records.length < 2) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastRaw = prefs.getString(_prefKeyLastReviewIso);
      if (lastRaw != null) {
        final last = DateTime.tryParse(lastRaw);
        if (last != null && DateTime.now().difference(last).inDays < 90) {
          return;
        }
      }
      final review = InAppReview.instance;
      if (await review.isAvailable()) {
        await prefs.setString(
          _prefKeyLastReviewIso,
          DateTime.now().toIso8601String(),
        );
        await review.requestReview();
      }
    } catch (_) {
      // Never block recording on review prompt errors.
    }
  }
}
