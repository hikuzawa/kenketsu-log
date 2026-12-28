import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

enum DonationType {
  whole400,
  whole200,
  plasma,
  platelet;

  String get id => name;

  String get label => switch (this) {
        DonationType.whole400 => '400mL 全血',
        DonationType.whole200 => '200mL 全血',
        DonationType.plasma => '血漿成分献血',
        DonationType.platelet => '血小板成分献血',
      };

  String get shortLabel => switch (this) {
        DonationType.whole400 => '400mL',
        DonationType.whole200 => '200mL',
        DonationType.plasma => '血漿',
        DonationType.platelet => '血小板',
      };

  String get subtitleBadge => switch (this) {
        DonationType.whole400 => '最大3人分',
        DonationType.whole200 => '最大3人分',
        DonationType.plasma => '400mL換算・最大3人分',
        DonationType.platelet => '有効期限4日・最大3人分',
      };

  /// Volume equivalent in mL for cumulative volume calculation.
  /// 400mL whole blood = 400, 200mL = 200, plasma = 400 (typical midpoint),
  /// platelet = 400 (standard component donation equivalent).
  int get volumeMl => switch (this) {
        DonationType.whole400 => 400,
        DonationType.whole200 => 200,
        DonationType.plasma => 400,
        DonationType.platelet => 400,
      };

  /// Annual whole-blood volume contribution in mL (only whole blood counts).
  int get annualWholeBloodMl => switch (this) {
        DonationType.whole400 => 400,
        DonationType.whole200 => 200,
        DonationType.plasma => 0,
        DonationType.platelet => 0,
      };

  /// Annual component score (Red Cross rule: plasma = 1, platelet = 2, max 24/yr).
  int get annualComponentScore => switch (this) {
        DonationType.plasma => 1,
        DonationType.platelet => 2,
        DonationType.whole400 => 0,
        DonationType.whole200 => 0,
      };

  bool get isWholeBlood =>
      this == DonationType.whole400 || this == DonationType.whole200;

  bool get isComponent => !isWholeBlood;

  /// Estimated max patients supported per donation (Japanese Red Cross guideline).
  int get estimatedPeople => 3;

  Color get color => switch (this) {
        DonationType.whole400 => AppColors.primary,
        DonationType.whole200 => AppColors.coral,
        DonationType.plasma => AppColors.plasma,
        DonationType.platelet => AppColors.platelet,
      };

  Color get softColor => switch (this) {
        DonationType.whole400 => AppColors.primarySoft,
        DonationType.whole200 => AppColors.coralSoft,
        DonationType.plasma => AppColors.plasmaSoft,
        DonationType.platelet => AppColors.plateletSoft,
      };

  Color get badgeTextColor => switch (this) {
        DonationType.whole400 => AppColors.primaryDark,
        DonationType.whole200 => AppColors.primary,
        DonationType.plasma => AppColors.plasmaDark,
        DonationType.platelet => AppColors.plateletDark,
      };

  static DonationType fromId(String? raw) {
    for (final v in DonationType.values) {
      if (v.id == raw) return v;
    }
    return DonationType.whole400;
  }
}

enum DonorGender {
  male,
  female;

  String get id => name;

  String get label => switch (this) {
        DonorGender.male => '男性',
        DonorGender.female => '女性',
      };

  int get annualWholeLimitMl => switch (this) {
        DonorGender.male => 1200,
        DonorGender.female => 800,
      };

  int get annual400CountLimit => switch (this) {
        DonorGender.male => 3,
        DonorGender.female => 2,
      };

  static DonorGender fromId(String? raw) =>
      raw == 'female' ? DonorGender.female : DonorGender.male;
}

class DonationRecord {
  const DonationRecord({
    required this.id,
    required this.type,
    required this.dateIso,
    required this.prefectureCode,
    this.roomName = '',
    this.note = '',
    required this.createdAtIso,
  });

  final String id;
  final DonationType type;

  /// YYYY-MM-DD in local JST calendar date.
  final String dateIso;

  /// 2-digit JIS prefecture code ('01'..'47').
  final String prefectureCode;

  final String roomName;
  final String note;
  final String createdAtIso;

  DateTime get date {
    final parts = dateIso.split('-');
    if (parts.length == 3) {
      final y = int.tryParse(parts[0]) ?? 2026;
      final m = int.tryParse(parts[1]) ?? 1;
      final d = int.tryParse(parts[2]) ?? 1;
      return DateTime(y, m, d);
    }
    return DateTime.now();
  }

  DonationRecord copyWith({
    String? id,
    DonationType? type,
    String? dateIso,
    String? prefectureCode,
    String? roomName,
    String? note,
    String? createdAtIso,
  }) {
    return DonationRecord(
      id: id ?? this.id,
      type: type ?? this.type,
      dateIso: dateIso ?? this.dateIso,
      prefectureCode: prefectureCode ?? this.prefectureCode,
      roomName: roomName ?? this.roomName,
      note: note ?? this.note,
      createdAtIso: createdAtIso ?? this.createdAtIso,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.id,
        'dateIso': dateIso,
        'prefectureCode': prefectureCode,
        'roomName': roomName,
        'note': note,
        'createdAtIso': createdAtIso,
      };

  factory DonationRecord.fromJson(Map<String, dynamic> map) {
    return DonationRecord(
      id: (map['id'] ?? '').toString(),
      type: DonationType.fromId(map['type']?.toString()),
      dateIso: (map['dateIso'] ?? '2026-01-01').toString(),
      prefectureCode: (map['prefectureCode'] ?? '13').toString().padLeft(2, '0'),
      roomName: (map['roomName'] ?? '').toString(),
      note: (map['note'] ?? '').toString(),
      createdAtIso:
          (map['createdAtIso'] ?? DateTime.now().toIso8601String()).toString(),
    );
  }
}

class PastDonationOffset {
  const PastDonationOffset({
    this.whole400 = 0,
    this.whole200 = 0,
    this.plasma = 0,
    this.platelet = 0,
  });

  final int whole400;
  final int whole200;
  final int plasma;
  final int platelet;

  int get totalCount => whole400 + whole200 + plasma + platelet;

  int get totalVolumeMl =>
      whole400 * DonationType.whole400.volumeMl +
      whole200 * DonationType.whole200.volumeMl +
      plasma * DonationType.plasma.volumeMl +
      platelet * DonationType.platelet.volumeMl;

  int countFor(DonationType type) => switch (type) {
        DonationType.whole400 => whole400,
        DonationType.whole200 => whole200,
        DonationType.plasma => plasma,
        DonationType.platelet => platelet,
      };

  Map<String, dynamic> toJson() => {
        'whole400': whole400,
        'whole200': whole200,
        'plasma': plasma,
        'platelet': platelet,
      };

  factory PastDonationOffset.fromJson(Map<String, dynamic>? map) {
    if (map == null) return const PastDonationOffset();
    return PastDonationOffset(
      whole400: (map['whole400'] as num?)?.toInt().clamp(0, 999) ?? 0,
      whole200: (map['whole200'] as num?)?.toInt().clamp(0, 999) ?? 0,
      plasma: (map['plasma'] as num?)?.toInt().clamp(0, 999) ?? 0,
      platelet: (map['platelet'] as num?)?.toInt().clamp(0, 999) ?? 0,
    );
  }
}

class UserProfile {
  const UserProfile({
    this.gender = DonorGender.male,
    this.ageGroup = '30代',
    this.prefectureCode = '13',
    this.remindersEnabled = true,
    this.reminderHour = 9,
    this.pastOffset = const PastDonationOffset(),
  });

  final DonorGender gender;
  final String ageGroup;
  final String prefectureCode;
  final bool remindersEnabled;
  final int reminderHour;
  final PastDonationOffset pastOffset;

  UserProfile copyWith({
    DonorGender? gender,
    String? ageGroup,
    String? prefectureCode,
    bool? remindersEnabled,
    int? reminderHour,
    PastDonationOffset? pastOffset,
  }) {
    return UserProfile(
      gender: gender ?? this.gender,
      ageGroup: ageGroup ?? this.ageGroup,
      prefectureCode: prefectureCode ?? this.prefectureCode,
      remindersEnabled: remindersEnabled ?? this.remindersEnabled,
      reminderHour: reminderHour ?? this.reminderHour,
      pastOffset: pastOffset ?? this.pastOffset,
    );
  }

  Map<String, dynamic> toJson() => {
        'gender': gender.id,
        'ageGroup': ageGroup,
        'prefectureCode': prefectureCode,
        'remindersEnabled': remindersEnabled,
        'reminderHour': reminderHour,
        'pastOffset': pastOffset.toJson(),
      };

  factory UserProfile.fromJson(Map<String, dynamic>? map) {
    if (map == null) return const UserProfile();
    return UserProfile(
      gender: DonorGender.fromId(map['gender']?.toString()),
      ageGroup: (map['ageGroup'] ?? '30代').toString(),
      prefectureCode: (map['prefectureCode'] ?? '13').toString().padLeft(2, '0'),
      remindersEnabled: map['remindersEnabled'] as bool? ?? true,
      reminderHour: (map['reminderHour'] as num?)?.toInt().clamp(0, 23) ?? 9,
      pastOffset: PastDonationOffset.fromJson(
        map['pastOffset'] is Map<String, dynamic>
            ? map['pastOffset'] as Map<String, dynamic>
            : null,
      ),
    );
  }
}

String formatIsoDate(DateTime dt) {
  final y = dt.year.toString().padLeft(4, '0');
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

String formatJpDateWithWeekday(DateTime dt) {
  const weekdays = ['月', '火', '水', '木', '金', '土', '日'];
  final wd = weekdays[(dt.weekday - 1).clamp(0, 6)];
  return '${dt.year}年${dt.month}月${dt.day}日（$wd）';
}

String formatShortMonthDay(DateTime dt) => '${dt.month}/${dt.day}';
