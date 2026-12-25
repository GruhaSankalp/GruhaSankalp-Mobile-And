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

/// Flat bottom navigation. Listers get a "Post" item in the middle.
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

    Widget item(String label, GruhaIcons icon, int index, {int badge = 0}) =>
        Expanded(
          child: _NavItem(
            label: label,
            icon: icon,
            active: current == index,
            badgeCount: badge,
            onTap: () => _onBranchTap(index),
          ),
        );

    return GruhaScaffold(
      extendBody: true,
      resizeForKeyboard: false,
      body: navigationShell,
      bottomBar: DecoratedBox(
        decoration: BoxDecoration(
          color: g.surface,
          border: Border(top: BorderSide(color: g.border)),
        ),
        child: Padding(
          padding: EdgeInsets.only(bottom: bottomPad),
          child: SizedBox(
            height: 62,
            child: Row(
              children: [
                item('Home', GruhaIcons.home, 0),
                item('Search', GruhaIcons.search, 1),
                if (canPost)
                  Expanded(
                    child: _NavItem(
                      label: 'Post',
                      icon: GruhaIcons.plus,
                      active: false,
                      onTap: () {
                        Haptics.medium();
                        context.push('/post-property');
                      },
                    ),
                  ),
                item('Saved',
                    current == 2 ? GruhaIcons.heartFilled : GruhaIcons.heart, 2,
                    badge: favCount),
                item('Profile', GruhaIcons.user, 3),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final String label;
  final GruhaIcons icon;
  final bool active;
  final int badgeCount;
  final VoidCallback onTap;

  const _NavItem({
    required this.label,
    required this.icon,
    required this.active,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final color = active ? (g.isDark ? g.heading : AppColors.navy900) : g.muted;

    return Semantics(
      button: true,
      selected: active,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                GruhaIcon(icon,
                    size: 22, color: color, strokeWidth: active ? 2.1 : 1.7),
                if (badgeCount > 0)
                  Positioned(
                    right: -8,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      constraints: const BoxConstraints(minWidth: 15),
                      decoration: BoxDecoration(
                        color: context.gruha.primary,
                        borderRadius: GruhaRadius.pillAll,
                      ),
                      child: Text(
                        badgeCount > 9 ? '9+' : '$badgeCount',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: GruhaType.fontFamily,
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          color: context.gruha.onPrimary,
                          height: 1.5,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontFamily: GruhaType.fontFamily,
                fontSize: 11,
                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                color: color,
                decoration: TextDecoration.none,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
