import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../../core/ui/gruha_ui.dart';
import '../providers/auth_provider.dart';

/// Custom splash screen with brand logo, smooth fade-in, and offline retry
/// (never kicks authenticated offline users back to `/login`).
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final notifier = ref.read(authNotifierProvider.notifier);
    await Future.wait([
      notifier.ensureReady(),
      Future.delayed(const Duration(milliseconds: 900)),
    ]);
    if (!mounted) return;
    final state = ref.read(authNotifierProvider);
    if (state.offlineRestoreFailed) return; // Show retry UI below.
    if (state.isAuthenticated) {
      context.go('/home');
      return;
    }

    // Returning users go straight to guest-browsable home. First-run users
    // see the short onboarding story first (also replayable from Settings).
    var seenOnboarding = true;
    try {
      seenOnboarding = await ref.read(secureStorageServiceProvider).hasSeenOnboarding();
    } catch (_) {
      // If storage is unavailable, skip onboarding rather than blocking entry.
    }
    if (!mounted) return;
    context.go(seenOnboarding ? '/home' : '/onboarding');
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authNotifierProvider);
    return GruhaScaffold(
      backgroundColor: AppColors.navy950,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const GruhaLogo(
                darkBackground: true,
                vertical: true,
                showTagline: true,
                markSize: 108,
                fontSize: 30,
              ),
              const SizedBox(height: 30),
              if (auth.offlineRestoreFailed) ...[
                Text(
                  auth.errorMessage ?? 'Could not reach server to restore your session.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: GruhaType.fontFamily,
                    fontSize: 13,
                    color: Color(0xFF94A8BE),
                    decoration: TextDecoration.none,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    GruhaButton(
                      label: 'Retry',
                      variant: GruhaButtonVariant.gold,
                      size: GruhaButtonSize.sm,
                      expand: false,
                      icon: GruhaIcons.refresh,
                      onPressed: () async {
                        await ref.read(authNotifierProvider.notifier).retryRestore();
                        if (!context.mounted) return;
                        if (!ref.read(authNotifierProvider).offlineRestoreFailed) {
                          context.go('/home');
                        }
                      },
                    ),
                    const SizedBox(width: 10),
                    GruhaButton(
                      label: 'Continue Guest',
                      variant: GruhaButtonVariant.outline,
                      size: GruhaButtonSize.sm,
                      expand: false,
                      onPressed: () => context.go('/home'),
                    ),
                  ],
                ),
              ] else ...[
                const SizedBox(
                  width: 160,
                  child: GruhaLinearProgress(
                    height: 3.5,
                    color: AppColors.gold500,
                    trackColor: Color(0x33FFFFFF),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Verified Homes · Direct Owners · Escrow Safe',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: GruhaType.fontFamily,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF94A8BE),
                    letterSpacing: 0.3,
                    decoration: TextDecoration.none,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
