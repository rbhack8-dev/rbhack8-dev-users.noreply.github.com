import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/responsive/app_breakpoints.dart';
import '../../features/journey/presentation/widgets/golden_card.dart';

class _ShellDestination {
  const _ShellDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Persistent adaptive application shell wrapping the exact 5 top-level tabs:
/// 1. Home
/// 2. Journey
/// 3. Progress Report
/// 4. AI Coach
/// 5. Profile
///
/// Features a symmetrical 3D floating bottom bar where every icon and label
/// share the exact same vertical center axis (zero misalignment on narrow screens),
/// plus global `PopScope` exit confirmation on root tabs.
class NidraquellShell extends ConsumerWidget {
  const NidraquellShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  List<_ShellDestination> _buildDestinations() => const [
    _ShellDestination(
      label: 'Home',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
    ),
    _ShellDestination(
      label: 'Journey',
      icon: Icons.route_outlined,
      selectedIcon: Icons.route_rounded,
    ),
    _ShellDestination(
      label: 'Progress Report',
      icon: Icons.insights_outlined,
      selectedIcon: Icons.insights_rounded,
    ),
    _ShellDestination(
      label: 'AI Coach',
      icon: Icons.auto_awesome_outlined,
      selectedIcon: Icons.auto_awesome_rounded,
    ),
    _ShellDestination(
      label: 'Profile',
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
    ),
  ];

  void _onDestinationSelected(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  Future<void> _confirmExit(BuildContext context) async {
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Exit NidraQuell'),
        content: const Text('Are you really want to exit?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('No'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Yes'),
          ),
        ],
      ),
    );
    if (shouldExit == true) {
      await SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final destinations = _buildDestinations();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _confirmExit(context);
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final useRail = constraints.maxWidth >= AppBreakpoints.medium;

          if (useRail) {
            return Scaffold(
              body: SafeArea(
                child: Row(
                  children: [
                    NavigationRail(
                      selectedIndex: navigationShell.currentIndex,
                      onDestinationSelected: _onDestinationSelected,
                      labelType: NavigationRailLabelType.all,
                      destinations: [
                        for (final d in destinations)
                          NavigationRailDestination(
                            icon: Icon(d.icon),
                            selectedIcon: Icon(d.selectedIcon),
                            label: Text(d.label),
                          ),
                      ],
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(child: navigationShell),
                  ],
                ),
              ),
            );
          }

          return Scaffold(
            body: navigationShell,
            bottomNavigationBar: _Floating3DBottomBar(
              destinations: destinations,
              currentIndex: navigationShell.currentIndex,
              onSelect: _onDestinationSelected,
            ),
          );
        },
      ),
    );
  }
}

/// Custom symmetrical 5-slot 3D floating bottom navigation bar.
/// Every item strictly centers both its icon and label on the exact same
/// vertical axis so `Progress Report` aligns evenly with zero offset.
class _Floating3DBottomBar extends StatelessWidget {
  const _Floating3DBottomBar({
    required this.destinations,
    required this.currentIndex,
    required this.onSelect,
  });

  final List<_ShellDestination> destinations;
  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final barBgTop = isDark ? const Color(0xFF1A2242) : Colors.white;
    final barBgBottom = isDark
        ? const Color(0xFF0D132B)
        : const Color(0xFFF3F4F8);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [barBgTop, barBgBottom],
            ),
            border: Border.all(
              color: isDark
                  ? NidraGold.primary.withValues(alpha: 0.34)
                  : scheme.outlineVariant.withValues(alpha: 0.7),
              width: 1.1,
            ),
            boxShadow: [
              // Lower drop shadow for floating 3D depth
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.55 : 0.16),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
              // Subtle warm top rim highlight
              BoxShadow(
                color: NidraGold.primary.withValues(
                  alpha: isDark ? 0.12 : 0.08,
                ),
                blurRadius: 8,
                offset: const Offset(0, -1),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Row(
            children: [
              for (var i = 0; i < destinations.length; i++)
                Expanded(
                  child: _Floating3DNavItem(
                    destination: destinations[i],
                    isSelected: i == currentIndex,
                    onTap: () => onSelect(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Floating3DNavItem extends StatefulWidget {
  const _Floating3DNavItem({
    required this.destination,
    required this.isSelected,
    required this.onTap,
  });

  final _ShellDestination destination;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  State<_Floating3DNavItem> createState() => _Floating3DNavItemState();
}

class _Floating3DNavItemState extends State<_Floating3DNavItem> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final selected = widget.isSelected;
    final iconColor = selected
        ? (isDark ? const Color(0xFF10162E) : Colors.black)
        : scheme.onSurfaceVariant;
    final labelColor = selected ? NidraGold.primary : scheme.onSurfaceVariant;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.92 : (selected ? 1.04 : 1.0),
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Centered 3D icon capsule
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 44,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: selected
                      ? const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            NidraGold.light,
                            NidraGold.primary,
                            NidraGold.deep,
                          ],
                        )
                      : null,
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: NidraGold.primary.withValues(alpha: 0.45),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                child: Icon(
                  selected
                      ? widget.destination.selectedIcon
                      : widget.destination.icon,
                  size: 20,
                  color: iconColor,
                ),
              ),
              const SizedBox(height: 3),
              // Strictly centered label on exact same vertical axis
              SizedBox(
                width: double.infinity,
                child: Text(
                  widget.destination.label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 10.0,
                    height: 1.15,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: labelColor,
                    letterSpacing: -0.1,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
