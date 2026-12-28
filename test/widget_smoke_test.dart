import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kenketsu_log/main.dart';
import 'package:kenketsu_log/models/donation_record.dart';
import 'package:kenketsu_log/screens/badges_map_screen.dart';
import 'package:kenketsu_log/screens/navi_settings_screen.dart';
import 'package:kenketsu_log/services/donation_store.dart';
import 'package:kenketsu_log/services/pro_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('all 4 main tabs, record modal, and widget guide render cleanly', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = DonationStore(enablePlatformSideEffects: false);
    final pro = ProController(enableStoreListener: false);
    await store.init();
    await pro.init();
    await store.addRecord(
      const DonationRecord(
        id: 't1',
        type: DonationType.whole400,
        dateIso: '2026-12-10',
        prefectureCode: '13',
        roomName: '新宿西口献血ルーム',
        createdAtIso: '2026-12-10T10:00:00Z',
      ),
    );

    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      KenketsuLogApp(store: store, pro: pro, enableAds: false),
    );
    await tester.pumpAndSettle();

    // 1. Home screen
    expect(find.text('いのちをつなぐ献血ログ'), findsOneWidget);
    expect(find.text('累計献血量'), findsOneWidget);
    expect(find.text('推定サポート人数'), findsOneWidget);
    expect(find.text('次回献血カウントダウン'), findsOneWidget);

    // 2. History tab
    await tester.tap(find.text('記録'));
    await tester.pumpAndSettle();
    expect(find.text('献血の記録'), findsOneWidget);

    // 3. Badges & Map tab
    await tester.tap(find.text('バッジ・地図'));
    await tester.pumpAndSettle();
    expect(find.text('バッジ・全国マップ'), findsOneWidget);
    final badgesScrollable = find
        .descendant(
          of: find.byType(BadgesMapScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('訪問した都道府県マップ'),
      300,
      scrollable: badgesScrollable,
    );
    expect(find.text('訪問した都道府県マップ'), findsOneWidget);

    // 4. Navi & Pro tab
    await tester.tap(find.text('献血ナビ'));
    await tester.pumpAndSettle();
    expect(find.text('献血ナビ・設定'), findsOneWidget);
    final naviScrollable = find
        .descendant(
          of: find.byType(NaviSettingsScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.textContaining('買い切り ¥600'),
      300,
      scrollable: naviScrollable,
    );
    expect(find.textContaining('買い切り ¥600'), findsOneWidget);

    // 5. Widget Guide screen
    await tester.scrollUntilVisible(
      find.text('ホーム画面ウィジェット設定ガイド'),
      -300,
      scrollable: naviScrollable,
    );
    await tester.tap(find.text('ホーム画面ウィジェット設定ガイド'));
    await tester.pumpAndSettle();
    expect(find.text('ホーム画面ウィジェット'), findsOneWidget);
    expect(find.text('小サイズ（2×2）'), findsOneWidget);
    expect(find.text('中サイズ（4×2）'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // 6. Quick Record modal via FAB
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    expect(find.text('献血を記録する'), findsOneWidget);
    expect(find.text('1. 献血の種別を選ぶ'), findsOneWidget);
  });
}
