import 'package:flutter/material.dart';

import '../data/prefecture_stats.dart';
import '../theme/app_theme.dart';

/// Interactive 47-prefecture Japan tile map matching kenketsu-navi's tile layout.
class JapanTileMap extends StatelessWidget {
  const JapanTileMap({
    super.key,
    required this.visitedCounts,
    this.onTapPrefecture,
  });

  final Map<String, int> visitedCounts;
  final ValueChanged<PrefectureStat>? onTapPrefecture;

  static const int _cols = 11;
  static const int _rows = 12;

  @override
  Widget build(BuildContext context) {
    final grid = <String, PrefectureStat>{
      for (final p in kPrefectureStats) '${p.tileRow}_${p.tileCol}': p,
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 3.0;
        // Account for Container horizontal padding (8*2) + border (1*2) = 18px
        final innerWidth = (constraints.maxWidth - 18.0).clamp(0.0, 1000.0);
        final tileSize =
            ((innerWidth - gap * (_cols - 1)) / _cols).floorToDouble().clamp(16.0, 34.0);
        return Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(_rows, (r) {
              return Padding(
                padding: EdgeInsets.only(bottom: r == _rows - 1 ? 0 : gap),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_cols, (c) {
                    final pref = grid['${r}_$c'];
                    final marginRight = c == _cols - 1 ? 0.0 : gap;
                    if (pref == null) {
                      return SizedBox(
                        width: tileSize + marginRight,
                        height: tileSize,
                      );
                    }
                    final count = visitedCounts[pref.code] ?? 0;
                    final visited = count > 0;
                    final bg = visited
                        ? (count >= 3 ? AppColors.primaryDark : AppColors.primary)
                        : AppColors.dotInactive;
                    final fg = visited ? Colors.white : AppColors.textSecondary;

                    return Padding(
                      padding: EdgeInsets.only(right: marginRight),
                      child: InkWell(
                        onTap: onTapPrefecture == null
                            ? null
                            : () => onTapPrefecture!(pref),
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          width: tileSize,
                          height: tileSize,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: bg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Padding(
                              padding: const EdgeInsets.all(2),
                              child: Text(
                                pref.tileLabel,
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: fg,
                                  height: 1.0,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              );
            }),
          ),
        );
      },
    );
  }
}
