import 'dart:ui';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_colors.dart';
import '../../core/ui/gruha_ui.dart';
import '../../core/utils/haptics.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/properties/presentation/providers/favorites_provider.dart';

/// Shared registry allowing tapping the active tab icon to smoothly scroll top.
class TabScrollRegistry {
  static final Map<int, ScrollController> _controllers = {};

  static void register(int index, ScrollController controller) {
    _controllers[index] = controller;
  }

  static void unregister(int index, ScrollController controller) {
    if (_controllers[index] == controller) {
      _controllers.remove(index);
    }
  }

  static void scrollToTop(int index) {
    final ctrl = _controllers[index];
    if (ctrl != null && ctrl.hasClients) {
      ctrl.animateTo(
        0,
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutCubic,
      );
    }
  }
}

/// Crisp WHITE floating pill bottom navigation bar separated from scrolling
/// white cards via a soft navy bottom fade, sharp navy border, grounded navy
/// drop shadow, and solid navy active state.
/// Layout (lister roles): Home · Search · [+ Post] · Saved · Profile
/// Layout (guest / buyer): Home · Search · Saved · Profile
class MainScaffoldNav extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;

  const MainScaffoldNav({
    super.key,
    required this.navigationShell,
  });

  void _onBranchTap(int branchIndex) {
    Haptics.selection();
    if (branchIndex == navigationShell.currentIndex) {
      TabScrollRegistry.scrollToTop(branchIndex);
      navigationShell.goBranch(branchIndex, initialLocation: true);
    } else {
      navigationShell.goBranch(branchIndex);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = context.gruha;
    final favCount = ref.watch(favoritesProvider.select((s) => s.length));
    // Matches web/backend `POST /api/v1/properties` role rule:
    // only Owner, Agent, Builder, and Admin can post properties.
    final canPost = ref.watch(
      authNotifierProvider.select((a) => a.user?.isLister ?? false),
    );
    final current = navigationShell.currentIndex;
    final bottomPad = MediaQuery.paddingOf(context).bottom;

    final barBg = g.isDark ? const Color(0xFF0E2944) : const Color(0xFFFFFFFF);
    final barBorder = g.isDark
        ? const Color(0xFF2B5178)
        : AppColors.navy900.withValues(alpha: 0.20);
    final barShadow = [
      BoxShadow(
        color: g.isDark ? const Color(0x80000000) : const Color(0x33071E36),
        blurRadius: 24,
        offset: const Offset(0, 10),
      ),
      BoxShadow(
        color: g.isDark ? const Color(0x40000000) : const Color(0x18071E36),
        blurRadius: 6,
        offset: const Offset(0, 2),
      ),
    ];

    return GruhaScaffold(
      extendBody: true,
      resizeForKeyboard: false,
      body: navigationShell,
      bottomBar: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          // Soft bottom fade scrim so scrolling white cards recede behind the pill.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 98 + bottomPad,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: g.isDark
                        ? const [Color(0x00061526), Color(0xCC061526)]
                        : const [Color(0x00071E36), Color(0x1E071E36)],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              14,
              0,
              14,
              bottomPad > 0 ? bottomPad + 6 : 12,
            ),
            child: SizedBox(
              height: canPost ? 72 : 62,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.bottomCenter,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: GruhaRadius.pillAll,
                      boxShadow: barShadow,
                    ),
                    child: ClipRRect(
                      borderRadius: GruhaRadius.pillAll,
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                        child: Container(
                          height: 62,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: barBg,
                            borderRadius: GruhaRadius.pillAll,
                            border: Border.all(color: barBorder, width: 1.3),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: _NavItem(
                                  label: 'Home',
                                  icon: GruhaIcons.home,
                                  active: current == 0,
                                  isDark: g.isDark,
                                  onTap: () => _onBranchTap(0),
                                ),
                              ),
                              Expanded(
                                child: _NavItem(
                                  label: 'Search',
                                  icon: GruhaIcons.search,
                                  active: current == 1,
                                  isDark: g.isDark,
                                  onTap: () => _onBranchTap(1),
                                ),
                              ),
                              if (canPost) const SizedBox(width: 70),
                              Expanded(
                                child: _NavItem(
                                  label: 'Saved',
                                  icon: current == 2
                                      ? GruhaIcons.heartFilled
                                      : GruhaIcons.heart,
                                  active: current == 2,
                                  isDark: g.isDark,
                                  badgeCount: favCount,
                                  onTap: () => _onBranchTap(2),
                                ),
                              ),
                              Expanded(
                                child: _NavItem(
                                  label: 'Profile',
                                  icon: GruhaIcons.user,
                                  active: current == 3,
                                  isDark: g.isDark,
                                  onTap: () => _onBranchTap(3),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (canPost)
                    Positioned(
                      top: 0,
                      child: Semantics(
                        button: true,
                        label: 'Post Property',
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            Haptics.medium();
                            context.push('/post-property');
                          },
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: g.isDark
                                      ? AppColors.gold500
                                      : AppColors.navy950,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: barBg, width: 3),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x40071E36),
                                      blurRadius: 12,
                                      offset: Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: GruhaIcon(
                                  GruhaIcons.plus,
                                  size: 22,
                                  color: g.isDark
                                      ? AppColors.navy950
                                      : const Color(0xFFFFFFFF),
                                  strokeWidth: 2.6,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Post',
                                style: TextStyle(
                                  fontFamily: GruhaType.fontFamily,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: g.isDark
                                      ? AppColors.gold400
                                      : AppColors.navy950,
                                  letterSpacing: 0.15,
                                  decoration: TextDecoration.none,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final String label;
  final GruhaIcons icon;
  final bool active;
  final bool isDark;
  final int badgeCount;
  final VoidCallback onTap;

  const _NavItem({
    required this.label,
    required this.icon,
    required this.active,
    required this.isDark,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final pillBg = active
        ? (isDark ? AppColors.gold500 : AppColors.navy950)
        : const Color(0x00000000);
    final iconColor = active
        ? (isDark ? AppColors.navy950 : const Color(0xFFFFFFFF))
        : (isDark ? const Color(0xFF9FB3C8) : AppColors.slate600);
    final labelColor = active
        ? (isDark ? AppColors.gold400 : AppColors.navy950)
        : (isDark ? const Color(0xFF9FB3C8) : AppColors.slate500);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding:
                    const EdgeInsets.symmetric(horizontal: 13, vertical: 4),
                decoration: BoxDecoration(
                  color: pillBg,
                  borderRadius: GruhaRadius.pillAll,
                ),
                child: GruhaIcon(
                  icon,
                  size: 18.5,
                  color: iconColor,
                  strokeWidth: active ? 2.15 : 1.75,
                ),
              ),
              if (badgeCount > 0)
                Positioned(
                  right: 3,
                  top: -2,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4.5, vertical: 1),
                    constraints: const BoxConstraints(minWidth: 16),
                    decoration: BoxDecoration(
                      color: AppColors.rose600,
                      borderRadius: GruhaRadius.pillAll,
                      border: Border.all(
                        color: isDark
                            ? const Color(0xFF0E2944)
                            : const Color(0xFFFFFFFF),
                        width: 1.3,
                      ),
                    ),
                    child: Text(
                      badgeCount > 9 ? '9+' : '$badgeCount',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: GruhaType.fontFamily,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFFFFFFF),
                        height: 1.1,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 2.5),
          Text(
            label,
            maxLines: 1,
            style: TextStyle(
              fontFamily: GruhaType.fontFamily,
              fontSize: 10,
              fontWeight: active ? FontWeight.w800 : FontWeight.w500,
              color: labelColor,
              height: 1.1,
              decoration: TextDecoration.none,
            ),
          ),
        ],
      ),
    );
  }
}
