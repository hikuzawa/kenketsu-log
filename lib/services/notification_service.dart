import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/donation_record.dart';
import 'red_cross_rules.dart';

/// Schedules polite local iOS notifications on the morning a donor becomes
/// eligible again for 400mL whole blood or component blood donation.
class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static const int _whole400NotifId = 1001;
  static const int _componentNotifId = 1002;

  static Future<void> init() async {
    if (_initialized || kIsWeb) return;
    try {
      tzdata.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Asia/Tokyo'));
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      await _plugin.initialize(
        const InitializationSettings(iOS: darwinSettings),
      );
      _initialized = true;
    } catch (_) {
      // Ignore on unsupported environments / tests.
    }
  }

  static Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    try {
      await init();
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      return await ios?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> syncReminders({
    required UserProfile profile,
    required EligibilitySummary eligibility,
  }) async {
    if (kIsWeb) return;
    try {
      await init();
      await _plugin.cancel(_whole400NotifId);
      await _plugin.cancel(_componentNotifId);
      if (!profile.remindersEnabled) return;

      final now = tz.TZDateTime.now(tz.local);
      final details = const NotificationDetails(
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      );

      if (eligibility.remainingDaysWhole400 > 0) {
        final d = eligibility.nextWhole400Date;
        final scheduled = tz.TZDateTime(
          tz.local,
          d.year,
          d.month,
          d.day,
          profile.reminderHour,
        );
        if (scheduled.isAfter(now)) {
          await _plugin.zonedSchedule(
            _whole400NotifId,
            '今日から400mL献血が可能です',
            '無理のないタイミングで、いのちをつなぐ次の一歩を。',
            scheduled,
            details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
          );
        }
      }

      if (eligibility.remainingDaysComponent > 0 &&
          eligibility.remainingDaysComponent !=
              eligibility.remainingDaysWhole400) {
        final d = eligibility.nextComponentDate;
        final scheduled = tz.TZDateTime(
          tz.local,
          d.year,
          d.month,
          d.day,
          profile.reminderHour,
        );
        if (scheduled.isAfter(now)) {
          await _plugin.zonedSchedule(
            _componentNotifId,
            '今日から成分献血が可能です',
            '血漿・血小板献血の次回可能日になりました。',
            scheduled,
            details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
          );
        }
      }
    } catch (_) {
      // Safe no-op in tests or when notifications are denied.
    }
  }
}
