import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'screens/main_shell.dart';
import 'services/ad_service.dart';
import 'services/donation_store.dart';
import 'services/notification_service.dart';
import 'services/pro_controller.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = DonationStore();
  final pro = ProController();
  await Future.wait([
    store.init(),
    pro.init(),
    NotificationService.init(),
  ]);
  unawaited(AdService.init());

  runApp(KenketsuLogApp(store: store, pro: pro));
}

class KenketsuLogApp extends StatelessWidget {
  const KenketsuLogApp({
    super.key,
    required this.store,
    required this.pro,
    this.enableAds = true,
  });

  final DonationStore store;
  final ProController pro;
  final bool enableAds;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<DonationStore>.value(value: store),
        ChangeNotifierProvider<ProController>.value(value: pro),
      ],
      child: MaterialApp(
        title: 'いのちをつなぐ献血ログ',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.buildLight(),
        locale: const Locale('ja', 'JP'),
        supportedLocales: const [Locale('ja', 'JP')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: MainShell(enableAds: enableAds),
      ),
    );
  }
}
