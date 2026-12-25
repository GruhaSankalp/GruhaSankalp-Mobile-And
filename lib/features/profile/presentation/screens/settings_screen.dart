import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/ui/gruha_ui.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../properties/presentation/providers/app_prefs_provider.dart';
import '../../../properties/presentation/providers/favorites_provider.dart';

/// Custom-UI Settings screen with zero stub snackbars & server-synced favorites clear.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(appPrefsProvider);
    final notifier = ref.read(appPrefsProvider.notifier);

    return GruhaScaffold(
      topBar: const GruhaTopBar(title: 'Settings', fallbackRoute: '/profile'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Appearance', style: context.gType.label),
          const SizedBox(height: 8),
          GruhaCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Theme Mode', style: context.gType.title),
                const SizedBox(height: 10),
                GruhaSegmentedTabs(
                  tabs: const ['Light', 'Dark', 'System'],
                  activeIndex: switch (prefs.themeMode) {
                    GruhaThemeMode.light => 0,
                    GruhaThemeMode.dark => 1,
                    GruhaThemeMode.system => 2,
                  },
                  onChanged: (i) => notifier.setTheme(
                    switch (i) {
                      1 => GruhaThemeMode.dark,
                      2 => GruhaThemeMode.system,
                      _ => GruhaThemeMode.light,
                    },
                  ),
                ),
                const SizedBox(height: 6),
                const GruhaDivider(),
                GruhaListRow(
                  leading: const GruhaIcon(
                    GruhaIcons.sparkles,
                    size: 17,
                    color: AppColors.steel,
                  ),
                  title: 'Welcome Tour',
                  subtitle: 'Replay the quick intro to GruhaSankalp',
                  showChevron: true,
                  onTap: () => context.push('/onboarding?replay=1'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text('Preferences', style: context.gType.label),
          const SizedBox(height: 8),
          GruhaCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Column(
              children: [
                GruhaSwitchRow(
                  icon: GruhaIcons.zap,
                  title: 'Haptic Feedback',
                  subtitle: 'Subtle vibration on taps & saves',
                  value: prefs.haptics,
                  onChanged: notifier.setHaptics,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text('Data Management', style: context.gType.label),
          const SizedBox(height: 8),
          GruhaCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                GruhaListRow(
                  leading: const GruhaIcon(GruhaIcons.heart, size: 17, color: AppColors.rose500),
                  title: 'Clear Saved Properties',
                  subtitle: 'Removes favorites locally & on server',
                  showChevron: true,
                  onTap: () async {
                    final ok = await showGruhaConfirm(
                      context,
                      title: 'Clear Saved Properties?',
                      message: 'Remove all saved homes from your account?',
                      confirmLabel: 'Clear All',
                      destructive: true,
                    );
                    if (!ok) return;
                    await ref.read(favoritesProvider.notifier).clear();
                    if (context.mounted) {
                      context.showToast('Saved homes cleared', isSuccess: true);
                    }
                  },
                ),
                const GruhaDivider(),
                GruhaListRow(
                  leading: const GruhaIcon(GruhaIcons.scale, size: 17, color: AppColors.steel),
                  title: 'Clear Compare List',
                  showChevron: true,
                  onTap: () async {
                    await ref.read(compareSetProvider.notifier).clear();
                    if (context.mounted) {
                      context.showToast('Compare list cleared', isSuccess: true);
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text('Legal & Verification', style: context.gType.label),
          const SizedBox(height: 8),
          GruhaCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                GruhaListRow(
                  leading: const GruhaIcon(GruhaIcons.shieldCheck, size: 17),
                  title: '3-Gate Verification Framework',
                  showChevron: true,
                  onTap: () => context.push('/support?tab=legal'),
                ),
                const GruhaDivider(),
                GruhaListRow(
                  leading: const GruhaIcon(GruhaIcons.fileText, size: 17),
                  title: 'Privacy Policy & Terms',
                  showChevron: true,
                  onTap: () => context.push('/support?tab=legal'),
                ),
                const GruhaDivider(),
                GruhaListRow(
                  leading: const GruhaIcon(GruhaIcons.helpCircle, size: 17),
                  title: 'Help Desk & Callback',
                  showChevron: true,
                  onTap: () => context.push('/support?tab=callback'),
                ),
              ],
            ),
          ),
          if (ref.watch(authNotifierProvider).isAuthenticated) ...[
            const SizedBox(height: 16),
            Text('Account', style: context.gType.label),
            const SizedBox(height: 8),
            GruhaCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: GruhaListRow(
                leading: GruhaIcon(GruhaIcons.trash, size: 17, color: context.gruha.danger),
                title: 'Delete my account',
                subtitle: 'Removes your personal data and hides your listings',
                showChevron: true,
                onTap: () async {
                  final ok = await showGruhaConfirm(
                    context,
                    title: 'Delete account?',
                    message: 'This cannot be undone. Your profile, saved homes and alerts are removed and your listings are taken offline.',
                    confirmLabel: 'Delete account',
                    destructive: true,
                  );
                  if (!ok) return;
                  final done = await ref
                      .read(authNotifierProvider.notifier)
                      .deleteAccount(ref.read(authRemoteDataSourceProvider));
                  if (!context.mounted) return;
                  context.showToast(
                    done ? 'Your account has been deleted' : 'Could not delete your account. Try again.',
                    isSuccess: done,
                    isError: !done,
                  );
                  if (done) context.go('/home');
                },
              ),
            ),
          ],
          const SizedBox(height: 16),
          Center(
            child: Text(
              'GruhaSankalp Mobile · v1.0.0',
              style: context.gType.caption,
            ),
          ),
        ],
      ),
    );
  }
}
