import 'package:flutter/material.dart';

import '../services/ad_service.dart';
import '../theme/app_theme.dart';
import 'badges_map_screen.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'navi_settings_screen.dart';
import 'record_sheet.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key, this.enableAds = true});

  final bool enableAds;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  void _openRecord() {
    RecordSheet.show(context);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(
        onOpenBadgesTab: () => setState(() => _index = 2),
        onOpenRecordModal: _openRecord,
      ),
      const HistoryScreen(),
      const BadgesMapScreen(),
      const NaviSettingsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      floatingActionButton: SizedBox(
        width: 58,
        height: 58,
        child: FloatingActionButton(
          heroTag: 'add_donation_fab',
          elevation: 4,
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          shape: const CircleBorder(
            side: BorderSide(color: Colors.white, width: 3),
          ),
          onPressed: _openRecord,
          child: const Icon(Icons.add_rounded, size: 30),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          BottomAdBanner(enabled: widget.enableAds),
          BottomAppBar(
            color: AppColors.surface,
            surfaceTintColor: Colors.transparent,
            elevation: 8,
            notchMargin: 6,
            shape: const CircularNotchedRectangle(),
            padding: const EdgeInsets.symmetric(horizontal: 6),
            height: 64,
            child: Row(
              children: [
                _NavTabItem(
                  icon: Icons.home_rounded,
                  label: 'ホーム',
                  active: _index == 0,
                  onTap: () => setState(() => _index = 0),
                ),
                _NavTabItem(
                  icon: Icons.receipt_long_rounded,
                  label: '記録',
                  active: _index == 1,
                  onTap: () => setState(() => _index = 1),
                ),
                const SizedBox(width: 58),
                _NavTabItem(
                  icon: Icons.workspace_premium_rounded,
                  label: 'バッジ・地図',
                  active: _index == 2,
                  onTap: () => setState(() => _index = 2),
                ),
                _NavTabItem(
                  icon: Icons.explore_rounded,
                  label: '献血ナビ',
                  active: _index == 3,
                  onTap: () => setState(() => _index = 3),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NavTabItem extends StatelessWidget {
  const _NavTabItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.primary : AppColors.textMuted;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 22, color: color),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
