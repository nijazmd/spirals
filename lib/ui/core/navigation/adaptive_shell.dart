import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../state/spirals_store.dart';
import '../theme/spirals_theme.dart';
import '../widgets/glass_components.dart';

class _NavItem {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
}

const _navItems = [
  _NavItem(
    label: 'Queue',
    icon: CupertinoIcons.layers,
    activeIcon: CupertinoIcons.layers_fill,
  ),
  _NavItem(
    label: 'Library',
    icon: CupertinoIcons.music_note_list,
    activeIcon: CupertinoIcons.music_note_list,
  ),
  _NavItem(
    label: 'Studio',
    icon: CupertinoIcons.timer,
    activeIcon: CupertinoIcons.timer_fill,
  ),
  _NavItem(
    label: 'Log',
    icon: CupertinoIcons.waveform_path_ecg,
    activeIcon: CupertinoIcons.waveform_path_ecg,
  ),
];

/// Adaptive shell: floating frosted-glass pill bar on mobile, slim side rail on wide viewports.
class AdaptiveShell extends StatelessWidget {
  const AdaptiveShell({
    super.key,
    required this.navigationShell,
    required this.store,
  });

  final StatefulNavigationShell navigationShell;
  final SpiralsStore store;

  static const double _wideBreakpoint = 680;

  void _onSelect(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth > _wideBreakpoint;
            return Scaffold(
              extendBody: true,
              body: StudioBackdrop(
                child: isWide
                    ? SafeArea(
                        child: Row(
                          children: [
                            _SideRail(
                              currentIndex: navigationShell.currentIndex,
                              onSelect: _onSelect,
                              isTimerRunning: store.isTimerRunning,
                            ),
                            Expanded(
                              child: Center(
                                child: ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 960),
                                  child: navigationShell,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    : Stack(
                        children: [
                          Positioned.fill(child: navigationShell),
                          Positioned(
                            left: 20,
                            right: 20,
                            bottom: 14,
                            child: SafeArea(
                              top: false,
                              child: Center(
                                child: ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 420),
                                  child: _FloatingPillNav(
                                    currentIndex: navigationShell.currentIndex,
                                    onSelect: _onSelect,
                                    isTimerRunning: store.isTimerRunning,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            );
          },
        );
      },
    );
  }
}

class _FloatingPillNav extends StatelessWidget {
  const _FloatingPillNav({
    required this.currentIndex,
    required this.onSelect,
    required this.isTimerRunning,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;
  final bool isTimerRunning;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.55),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            height: 62,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: SpiralsColors.navGlassFill,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: SpiralsColors.hairlineStrong,
                width: 0.5,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                for (var i = 0; i < _navItems.length; i++)
                  _PillDestination(
                    item: _navItems[i],
                    active: currentIndex == i,
                    showRunningDot: i == 2 && isTimerRunning,
                    onTap: () => onSelect(i),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PillDestination extends StatelessWidget {
  const _PillDestination({
    required this.item,
    required this.active,
    required this.showRunningDot,
    required this.onTap,
  });

  final _NavItem item;
  final bool active;
  final bool showRunningDot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color =
        active ? SpiralsColors.textPrimary : SpiralsColors.textMuted;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: SizedBox(
          height: 54,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    active ? item.activeIcon : item.icon,
                    size: 20,
                    color: active ? SpiralsColors.accent : color,
                  ),
                  if (showRunningDot)
                    Positioned(
                      top: -2,
                      right: -5,
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: SpiralsColors.sage,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                item.label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: active ? FontWeight.w500 : FontWeight.w400,
                  letterSpacing: 0.4,
                  color: color,
                ),
              ),
              const SizedBox(height: 3),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: active ? 4 : 0,
                height: active ? 4 : 0,
                decoration: const BoxDecoration(
                  color: SpiralsColors.accent,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SideRail extends StatelessWidget {
  const _SideRail({
    required this.currentIndex,
    required this.onSelect,
    required this.isTimerRunning,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;
  final bool isTimerRunning;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            width: 78,
            decoration: BoxDecoration(
              color: SpiralsColors.navGlassFill,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: SpiralsColors.hairlineStrong,
                width: 0.5,
              ),
            ),
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Column(
              children: [
                const Icon(
                  CupertinoIcons.guitars,
                  size: 22,
                  color: SpiralsColors.accent,
                ),
                const SizedBox(height: 28),
                for (var i = 0; i < _navItems.length; i++) ...[
                  _RailDestination(
                    item: _navItems[i],
                    active: currentIndex == i,
                    showRunningDot: i == 2 && isTimerRunning,
                    onTap: () => onSelect(i),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RailDestination extends StatelessWidget {
  const _RailDestination({
    required this.item,
    required this.active,
    required this.showRunningDot,
    required this.onTap,
  });

  final _NavItem item;
  final bool active;
  final bool showRunningDot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: 58,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active
              ? SpiralsColors.accent.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: active
                ? SpiralsColors.accent.withValues(alpha: 0.30)
                : Colors.transparent,
            width: 0.5,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  active ? item.activeIcon : item.icon,
                  size: 20,
                  color: active
                      ? SpiralsColors.accent
                      : SpiralsColors.textMuted,
                ),
                if (showRunningDot)
                  Positioned(
                    top: -2,
                    right: -5,
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: SpiralsColors.sage,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              item.label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: active ? FontWeight.w500 : FontWeight.w400,
                color: active
                    ? SpiralsColors.textPrimary
                    : SpiralsColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
