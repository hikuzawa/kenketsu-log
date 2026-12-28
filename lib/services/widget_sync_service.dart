import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../models/donation_record.dart';
import 'impact_calculator.dart';
import 'red_cross_rules.dart';

/// Synchronizes live donation metrics into the shared iOS App Group so
/// WidgetKit (`KenketsuWidget`) displays accurate Small & Medium home widgets.
class WidgetSyncService {
  WidgetSyncService._();

  static const String appGroupId = 'group.com.hikuzawa.kenketsulog';
  static const String iOSWidgetName = 'KenketsuWidget';

  static Future<void> sync({
    required ImpactSummary impact,
    required EligibilitySummary eligibility,
  }) async {
    if (kIsWeb) return;
    try {
      await HomeWidget.setAppGroupId(appGroupId);
      await Future.wait([
        HomeWidget.saveWidgetData<int>('totalCount', impact.totalCount),
        HomeWidget.saveWidgetData<String>(
          'totalLiters',
          impact.totalLiters.toStringAsFixed(1),
        ),
        HomeWidget.saveWidgetData<int>(
          'estimatedPeople',
          impact.estimatedPeople,
        ),
        HomeWidget.saveWidgetData<int>(
          'peopleGoalTarget',
          impact.peopleGoalTarget,
        ),
        HomeWidget.saveWidgetData<int>('count400', impact.countWhole400),
        HomeWidget.saveWidgetData<int>('count200', impact.countWhole200),
        HomeWidget.saveWidgetData<int>('countPlasma', impact.countPlasma),
        HomeWidget.saveWidgetData<int>('countPlatelet', impact.countPlatelet),
        HomeWidget.saveWidgetData<int>(
          'next400Days',
          eligibility.remainingDaysWhole400,
        ),
        HomeWidget.saveWidgetData<String>(
          'next400DateLabel',
          formatShortMonthDay(eligibility.nextWhole400Date),
        ),
        HomeWidget.saveWidgetData<double>(
          'next400Progress',
          eligibility.whole400Progress,
        ),
        HomeWidget.saveWidgetData<bool>(
          'componentReady',
          eligibility.canDonateComponentToday,
        ),
        HomeWidget.saveWidgetData<int>(
          'nextComponentDays',
          eligibility.remainingDaysComponent,
        ),
        HomeWidget.saveWidgetData<int>(
          'badgeCount',
          impact.unlockedBadgeCount,
        ),
        HomeWidget.saveWidgetData<String>('rankTitle', impact.rank.title),
      ]);
      await HomeWidget.updateWidget(iOSName: iOSWidgetName);
    } catch (_) {
      // Safe no-op on unsupported platforms / unit tests.
    }
  }
}
