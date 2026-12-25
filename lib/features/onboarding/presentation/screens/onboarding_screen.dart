import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/storage/secure_storage_service.dart';
import '../../../../core/ui/gruha_ui.dart';
import '../../../../core/utils/haptics.dart';

/// First-run welcome: three short, plain pages.
///
/// Shown once after the splash screen (tracked via
/// [SecureStorageService.hasSeenOnboarding]). Can also be replayed from
/// Settings with [isReplay] = true.
class OnboardingScreen extends ConsumerStatefulWidget {
  final bool isReplay;

  const OnboardingScreen({super.key, this.isReplay = false});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const _slides = <(GruhaIcons, String, String)>[
    (
      GruhaIcons.shieldCheck,
      'Every home,\nlegally verified.',
      'Title, RERA and ownership documents are checked before a home is marked verified.',
    ),
    (
      GruhaIcons.messageSquare,
      'Talk to owners,\ndirectly.',
      'Contact owners and builders yourself and book a site visit when it suits you.',
    ),
    (
      GruhaIcons.sparkles,
      'Your personal\nproperty advisor.',
      'Ask Gruha AI in plain words to shortlist homes, compare areas or work out an EMI.',
    ),
  ];

  final _pages = PageController();
  int _index = 0;
  bool _finishing = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  bool get _isLast => _index == _slides.length - 1;

  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;
    Haptics.light();
    try {
      await ref.read(secureStorageServiceProvider).setHasSeenOnboarding(true);
    } catch (_) {
      // Never block the user on a storage failure.
    }
    if (!mounted) return;
    if (widget.isReplay && context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  void _next() {
    if (_isLast) {
      _finish();
      return;
    }
    Haptics.selection();
    _pages.nextPage(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final pad = MediaQuery.paddingOf(context);

    return GruhaScaffold(
      body: Padding(
        padding: EdgeInsets.fromLTRB(24, pad.top + 12, 24, pad.bottom + 16),
        child: Column(
          children: [
            Row(
              children: [
                const GruhaLogo(markSize: 30, fontSize: 16),
                const Spacer(),
                GruhaButton(
                  label: widget.isReplay ? 'Close' : 'Skip',
                  variant: GruhaButtonVariant.ghost,
                  size: GruhaButtonSize.sm,
                  expand: false,
                  onPressed: _finish,
                ),
              ],
            ),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, i) {
                  final (icon, title, body) = _slides[i];
                  return Center(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          Container(
                            width: 112,
                            height: 112,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: g.subtle,
                              shape: BoxShape.circle,
                            ),
                            child: GruhaIcon(icon,
                                size: 46, color: g.heading, strokeWidth: 1.5),
                          ),
                          const SizedBox(height: 40),
                          Text(
                            title,
                            textAlign: TextAlign.center,
                            style: context.gType.display,
                          ),
                          const SizedBox(height: 14),
                          Text(
                            body,
                            textAlign: TextAlign.center,
                            style: context.gType.body.copyWith(
                                color: g.muted, fontSize: 15, height: 1.5),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _slides.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _index ? 20 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: i == _index ? g.primary : g.borderStrong,
                      borderRadius: GruhaRadius.pillAll,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            GruhaButton(
              label: _isLast ? (widget.isReplay ? 'Done' : 'Get started') : 'Next',
              size: GruhaButtonSize.lg,
              onPressed: _next,
            ),
          ],
        ),
      ),
    );
  }
}
