import 'dart:io';

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:provider/provider.dart';

import '../theme/app_theme.dart';
import 'pro_controller.dart';

/// Non-intrusive bottom AdMob banner for free users.
/// Automatically hidden when `ProController.isPro` is true.
class AdService {
  AdService._();

  static bool _initialized = false;

  /// Production banner unit ID injected at build time via:
  /// `--dart-define=ADMOB_BANNER_IOS=ca-app-pub-2605108020912009/...`
  static const String _prodBannerId =
      String.fromEnvironment('ADMOB_BANNER_IOS', defaultValue: '');

  /// Google official iOS test banner ad unit ID (safe fallback for TestFlight/dev).
  static const String _testIosBannerId =
      'ca-app-pub-3940256099942544/2934735716';

  static String get bannerAdUnitId =>
      _prodBannerId.isNotEmpty ? _prodBannerId : _testIosBannerId;

  static Future<void> init() async {
    if (_initialized || kIsWeb) return;
    try {
      if (Platform.isIOS) {
        final status =
            await AppTrackingTransparency.trackingAuthorizationStatus;
        if (status == TrackingStatus.notDetermined) {
          await Future<void>.delayed(const Duration(milliseconds: 500));
          await AppTrackingTransparency.requestTrackingAuthorization();
        }
      }
      await MobileAds.instance.initialize();
      _initialized = true;
    } catch (_) {
      // Safe no-op in widget tests or non-mobile platforms.
    }
  }
}

class BottomAdBanner extends StatefulWidget {
  const BottomAdBanner({super.key, this.enabled = true});

  final bool enabled;

  @override
  State<BottomAdBanner> createState() => _BottomAdBannerState();
}

class _BottomAdBannerState extends State<BottomAdBanner> {
  BannerAd? _bannerAd;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    if (widget.enabled && !kIsWeb && (Platform.isIOS || Platform.isAndroid)) {
      _loadAd();
    }
  }

  void _loadAd() {
    try {
      final ad = BannerAd(
        adUnitId: AdService.bannerAdUnitId,
        size: AdSize.banner,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (_) {
            if (mounted) setState(() => _loaded = true);
          },
          onAdFailedToLoad: (ad, _) {
            ad.dispose();
            if (mounted) {
              setState(() {
                _bannerAd = null;
                _loaded = false;
              });
            }
          },
        ),
      );
      _bannerAd = ad;
      ad.load();
    } catch (_) {
      // Ignore in test environments.
    }
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isPro = context.watch<ProController>().isPro;
    if (isPro || !widget.enabled || !_loaded || _bannerAd == null) {
      return const SizedBox.shrink();
    }
    return Container(
      width: double.infinity,
      color: AppColors.surface,
      padding: const EdgeInsets.symmetric(vertical: 4),
      alignment: Alignment.center,
      child: SizedBox(
        width: _bannerAd!.size.width.toDouble(),
        height: _bannerAd!.size.height.toDouble(),
        child: AdWidget(ad: _bannerAd!),
      ),
    );
  }
}
