import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/design/design_config.dart';
import '../../core/theme/app_colors.dart';
import '../widgets/quick_capture_sheet.dart';

/// Editorial floating pill bottom dock with an adjacent circular + FAB.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _items = <_DockItem>[
    _DockItem(
      label: 'Bugün',
      icon: Icons.wb_sunny_outlined,
      selectedIcon: Icons.wb_sunny,
    ),
    _DockItem(
      label: 'Kütüphane',
      icon: Icons.menu_book_outlined,
      selectedIcon: Icons.menu_book,
    ),
    _DockItem(
      label: 'Ayarlar',
      icon: Icons.tune_outlined,
      selectedIcon: Icons.tune,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = context.dipnotColors;
    final currentIndex = navigationShell.currentIndex;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      extendBody: true,
      body: navigationShell,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0.0, 0.35, 1.0],
            colors: [
              palette.background.withValues(alpha: 0.0),
              palette.background.withValues(alpha: 0.88),
              palette.background,
            ],
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: 62,
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: palette.cardSurface,
                      borderRadius:
                          BorderRadius.circular(DipnotDesignConfig.pillRadius),
                      border: Border.all(
                        color: palette.borderSubtle,
                        width: DipnotDesignConfig.hairline,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black
                              .withValues(alpha: isDark ? 0.36 : 0.08),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      children: List.generate(_items.length, (index) {
                        final item = _items[index];
                        final selected = currentIndex == index;
                        return Expanded(
                          child: Semantics(
                            button: true,
                            selected: selected,
                            label: item.label,
                            excludeSemantics: true,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(
                                DipnotDesignConfig.pillRadius,
                              ),
                              onTap: () {
                                navigationShell.goBranch(
                                  index,
                                  initialLocation: index == currentIndex,
                                );
                              },
                              child: AnimatedContainer(
                                duration: DipnotDesignConfig.transitionDuration,
                                curve: DipnotDesignConfig.motionCurve,
                                height: double.infinity,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 6),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? palette.secondarySurface
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(
                                    DipnotDesignConfig.pillRadius,
                                  ),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      selected ? item.selectedIcon : item.icon,
                                      size: 20,
                                      color: selected
                                          ? palette.accent
                                          : palette.textSecondary,
                                    ),
                                    const SizedBox(height: 2),
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          item.label,
                                          maxLines: 1,
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelSmall
                                              ?.copyWith(
                                                fontWeight: selected
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                                color: selected
                                                    ? palette.accent
                                                    : palette.textSecondary,
                                              ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 60,
                  height: 60,
                  child: FloatingActionButton(
                    onPressed: () => showQuickCaptureSheet(context),
                    tooltip: 'Hızlı Ekle',
                    shape: const CircleBorder(),
                    elevation: 3,
                    child: const Icon(Icons.add, size: 26),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DockItem {
  const _DockItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}
