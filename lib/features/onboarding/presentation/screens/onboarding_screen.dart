import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../../core/ui/gruha_ui.dart';
import '../../../../core/utils/haptics.dart';

/// First-run welcome experience.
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

class _OnboardingScreenState extends ConsumerState<OnboardingScreen>
    with TickerProviderStateMixin {
  static const _white = Color(0xFFFFFFFF);
  static const _whiteFaint = Color(0x61FFFFFF);

  static const _slides = <_OnboardingSlide>[
    _OnboardingSlide(
      eyebrow: 'VERIFIED LISTINGS',
      title: 'Every home,\nlegally verified.',
      body:
          'We run three-gate legal, title and RERA checks before a home goes '
          'live — so you can buy with confidence, not doubt.',
      highlights: ['Title clear', 'RERA checked', 'Trust score'],
      visual: _VisualKind.trust,
    ),
    _OnboardingSlide(
      eyebrow: 'ZERO BROKERAGE',
      title: 'Talk to owners,\ndirectly.',
      body:
          'No middlemen, no hidden cuts. Connect with verified owners and '
          'builders, book site visits and get a digital gate pass in seconds.',
      highlights: ['Direct owners', 'Free site visits', 'Gate pass'],
      visual: _VisualKind.direct,
    ),
    _OnboardingSlide(
      eyebrow: 'GRUHA AI',
      title: 'Your personal\nproperty advisor.',
      body:
          'Ask in plain language. Gruha AI shortlists verified homes, explains '
          'EMIs and compares localities in seconds.',
      highlights: ['Smart shortlists', 'EMI insights', 'Locality compare'],
      visual: _VisualKind.ai,
    ),
  ];

  final PageController _pageController = PageController();
  late final AnimationController _ambient;
  int _index = 0;
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    _ambient = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat();
  }

  @override
  void dispose() {
    _ambient.dispose();
    _pageController.dispose();
    super.dispose();
  }

  bool get _isLast => _index == _slides.length - 1;

  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;
    Haptics.medium();
    try {
      await ref
          .read(secureStorageServiceProvider)
          .setHasSeenOnboarding(true);
    } catch (_) {
      // Never block the user on a storage failure.
    }
    if (!mounted) return;
    if (widget.isReplay) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/home');
      }
      return;
    }
    // Guests can browse right away; sign-in is one tap away from Profile.
    context.go('/home');
  }

  void _next() {
    if (_isLast) {
      _finish();
      return;
    }
    Haptics.selection();
    _pageController.nextPage(
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
    );
  }

  void _goTo(int index) {
    if (index == _index) return;
    Haptics.selection();
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.paddingOf(context).bottom;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Color(0x00000000),
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: AppColors.navy950,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: ColoredBox(
        color: AppColors.navy950,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF071E36),
                    Color(0xFF0A2644),
                    Color(0xFF103155),
                  ],
                  stops: [0.0, 0.55, 1.0],
                ),
              ),
            ),
            // Soft ambient gold glow behind the illustration.
            Positioned(
              top: -90,
              right: -110,
              child: _GlowOrb(
                size: 320,
                color: AppColors.gold500.withValues(alpha: 0.16),
              ),
            ),
            Positioned(
              bottom: 140,
              left: -140,
              child: _GlowOrb(
                size: 300,
                color: AppColors.navy600.withValues(alpha: 0.28),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  _buildHeader(),
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      physics: const BouncingScrollPhysics(),
                      itemCount: _slides.length,
                      onPageChanged: (i) {
                        Haptics.selection();
                        setState(() => _index = i);
                      },
                      itemBuilder: (context, i) => _SlidePage(
                        slide: _slides[i],
                        ambient: _ambient,
                      ),
                    ),
                  ),
                  _buildFooter(bottomPad),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 16, 4),
      child: Row(
        children: [
          const GruhaLogo(
            darkBackground: true,
            markSize: 34,
            fontSize: 17,
          ),
          const Spacer(),
          if (widget.isReplay)
            _GlassButton(
              semanticLabel: 'Close',
              onTap: () => _finish(),
              child: const GruhaIcon(
                GruhaIcons.close,
                size: 17,
                color: _white,
              ),
            )
          else
            _GlassPill(
              label: 'Skip',
              onTap: () => _finish(),
            ),
        ],
      ),
    );
  }

  Widget _buildFooter(double bottomPad) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 14 + bottomPad),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < _slides.length; i++)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _goTo(i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 8,
                    ),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutCubic,
                      width: i == _index ? 28 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _index
                            ? AppColors.gold400
                            : _white.withValues(alpha: 0.28),
                        borderRadius: GruhaRadius.pillAll,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          GruhaButton(
            label: _isLast
                ? (widget.isReplay ? 'Done' : 'Get started')
                : 'Next',
            onPressed: _finishing ? null : _next,
            variant: GruhaButtonVariant.gold,
            size: GruhaButtonSize.lg,
            trailingIcon:
                _isLast ? GruhaIcons.check : GruhaIcons.arrowRight,
          ),
          if (!widget.isReplay) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const GruhaIcon(
                  GruhaIcons.lock,
                  size: 12,
                  color: _whiteFaint,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Free to browse · Your data stays private',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _style(
                      size: 11.5,
                      weight: FontWeight.w500,
                      color: _whiteFaint,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ── Slide data ───────────────────────────────────────────────────────────────

enum _VisualKind { trust, direct, ai }

class _OnboardingSlide {
  final String eyebrow;
  final String title;
  final String body;
  final List<String> highlights;
  final _VisualKind visual;

  const _OnboardingSlide({
    required this.eyebrow,
    required this.title,
    required this.body,
    required this.highlights,
    required this.visual,
  });
}

TextStyle _style({
  required double size,
  required FontWeight weight,
  required Color color,
  double? height,
  double? letterSpacing,
}) {
  return TextStyle(
    fontFamily: GruhaType.fontFamily,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
    decoration: TextDecoration.none,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

// ── Slide page ───────────────────────────────────────────────────────────────

class _SlidePage extends StatelessWidget {
  final _OnboardingSlide slide;
  final Animation<double> ambient;

  const _SlidePage({required this.slide, required this.ambient});

  static const _white = Color(0xFFFFFFFF);
  static const _whiteMuted = Color(0xB3FFFFFF);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxHeight < 500;
        final veryCompact = constraints.maxHeight < 400;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _SlideVisual(
                      kind: slide.visual,
                      ambient: ambient,
                      compact: compact,
                    ),
                  ),
                ),
              ),
              SizedBox(height: compact ? 6 : 14),
              Semantics(
                header: true,
                child: Text(
                  slide.eyebrow,
                  textAlign: TextAlign.center,
                  style: _style(
                    size: 11.5,
                    weight: FontWeight.w800,
                    color: AppColors.gold400,
                    letterSpacing: 1.8,
                  ),
                ),
              ),
              SizedBox(height: compact ? 8 : 12),
              Text(
                slide.title,
                textAlign: TextAlign.center,
                style: _style(
                  size: veryCompact ? 24 : (compact ? 27 : 31),
                  weight: FontWeight.w800,
                  color: _white,
                  height: 1.16,
                  letterSpacing: -0.7,
                ),
              ),
              SizedBox(height: compact ? 8 : 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: Text(
                  slide.body,
                  textAlign: TextAlign.center,
                  style: _style(
                    size: compact ? 13.5 : 14.5,
                    weight: FontWeight.w400,
                    color: _whiteMuted,
                    height: 1.55,
                  ),
                ),
              ),
              if (!compact) ...[
                const SizedBox(height: 16),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final h in slide.highlights)
                      _HighlightChip(label: h),
                  ],
                ),
              ],
              SizedBox(height: compact ? 10 : 18),
            ],
          ),
        );
      },
    );
  }
}

class _HighlightChip extends StatelessWidget {
  final String label;
  const _HighlightChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0x14FFFFFF),
        borderRadius: GruhaRadius.pillAll,
        border: Border.all(color: const Color(0x2EFFFFFF)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const GruhaIcon(
            GruhaIcons.check,
            size: 12,
            color: AppColors.gold400,
            strokeWidth: 2.4,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: _style(
              size: 12,
              weight: FontWeight.w600,
              color: const Color(0xE6FFFFFF),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Ambient helpers ──────────────────────────────────────────────────────────

class _GlowOrb extends StatelessWidget {
  final double size;
  final Color color;

  const _GlowOrb({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0.0)],
          ),
        ),
      ),
    );
  }
}

class _GlassPill extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _GlassPill({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0x1AFFFFFF),
            borderRadius: GruhaRadius.pillAll,
            border: Border.all(color: const Color(0x33FFFFFF)),
          ),
          child: Text(
            label,
            style: _style(
              size: 12.5,
              weight: FontWeight.w600,
              color: const Color(0xE6FFFFFF),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassButton extends StatelessWidget {
  final String semanticLabel;
  final VoidCallback onTap;
  final Widget child;

  const _GlassButton({
    required this.semanticLabel,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0x1AFFFFFF),
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0x33FFFFFF)),
          ),
          child: child,
        ),
      ),
    );
  }
}

// ── Floating animation wrapper ───────────────────────────────────────────────

class _Float extends StatelessWidget {
  final Animation<double> ambient;
  final double phase;
  final double distance;
  final Widget child;

  const _Float({
    required this.ambient,
    required this.phase,
    this.distance = 5,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ambient,
      builder: (context, child) {
        final y = math.sin((ambient.value * 2 * math.pi) + phase) * distance;
        return Transform.translate(offset: Offset(0, y), child: child);
      },
      child: child,
    );
  }
}

// ── Visual stage ─────────────────────────────────────────────────────────────

class _SlideVisual extends StatelessWidget {
  final _VisualKind kind;
  final Animation<double> ambient;
  final bool compact;

  const _SlideVisual({
    required this.kind,
    required this.ambient,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final size = compact ? 270.0 : 312.0;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // Halo + orbit rings.
          Container(
            width: size * 0.82,
            height: size * 0.82,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppColors.gold500.withValues(alpha: 0.26),
                  AppColors.gold500.withValues(alpha: 0.05),
                  AppColors.gold500.withValues(alpha: 0.0),
                ],
                stops: const [0.0, 0.55, 1.0],
              ),
            ),
          ),
          Container(
            width: size * 0.66,
            height: size * 0.66,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFFFFFFFF).withValues(alpha: 0.10),
                width: 1.2,
              ),
            ),
          ),
          Container(
            width: size * 0.90,
            height: size * 0.90,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFFFFFFFF).withValues(alpha: 0.05),
                width: 1,
              ),
            ),
          ),
          // Small orbit markers.
          Positioned(
            top: size * 0.05 + 2,
            left: size * 0.5 - 4,
            child: _OrbitDot(
              size: 8,
              color: AppColors.gold400.withValues(alpha: 0.9),
            ),
          ),
          Positioned(
            bottom: size * 0.10,
            right: size * 0.08,
            child: const _OrbitDot(size: 6, color: Color(0x66FFFFFF)),
          ),
          Positioned(
            top: size * 0.30,
            left: size * 0.03,
            child: const _OrbitDot(size: 5, color: Color(0x4DFFFFFF)),
          ),
          // Scene content.
          switch (kind) {
            _VisualKind.trust => _TrustScene(ambient: ambient, size: size),
            _VisualKind.direct => _DirectScene(ambient: ambient, size: size),
            _VisualKind.ai => _AiScene(ambient: ambient, size: size),
          },
        ],
      ),
    );
  }
}

class _OrbitDot extends StatelessWidget {
  final double size;
  final Color color;

  const _OrbitDot({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.6),
            blurRadius: 8,
          ),
        ],
      ),
    );
  }
}

/// Slide 1 — trust shield with verified checklist cards.
class _TrustScene extends StatelessWidget {
  final Animation<double> ambient;
  final double size;

  const _TrustScene({required this.ambient, required this.size});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Hero emblem.
          _Float(
            ambient: ambient,
            phase: 0,
            distance: 4,
            child: Container(
              width: 116,
              height: 116,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.gold400, AppColors.gold600],
                ),
                border: Border.all(
                  color: const Color(0xFFFFFFFF).withValues(alpha: 0.35),
                  width: 1.4,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.gold500.withValues(alpha: 0.45),
                    blurRadius: 34,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: const GruhaIcon(
                GruhaIcons.shieldCheck,
                size: 54,
                color: AppColors.navy950,
                strokeWidth: 1.9,
              ),
            ),
          ),
          Positioned(
            top: size * 0.14,
            left: size * 0.02,
            child: _Float(
              ambient: ambient,
              phase: 1.1,
              child: const _SceneCard(
                icon: GruhaIcons.checkCircle,
                iconColor: Color(0xFF34D399),
                title: 'Title clear',
                subtitle: 'Encumbrance checked',
              ),
            ),
          ),
          Positioned(
            top: size * 0.08,
            right: 0,
            child: _Float(
              ambient: ambient,
              phase: 2.3,
              child: const _SceneCard(
                icon: GruhaIcons.fileText,
                iconColor: AppColors.gold400,
                title: 'RERA verified',
                subtitle: 'Registration on file',
              ),
            ),
          ),
          Positioned(
            bottom: size * 0.08,
            child: _Float(
              ambient: ambient,
              phase: 3.4,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xF20B2948),
                  borderRadius: GruhaRadius.pillAll,
                  border: Border.all(
                    color: AppColors.gold500.withValues(alpha: 0.5),
                  ),
                  boxShadow: GruhaShadows.floating,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const GruhaIcon(
                      GruhaIcons.starFilled,
                      size: 15,
                      color: AppColors.gold400,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      '96% Trust score',
                      style: _style(
                        size: 13,
                        weight: FontWeight.w700,
                        color: const Color(0xFFFFFFFF),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Slide 2 — verified owner card with zero-brokerage and gate pass pills.
class _DirectScene extends StatelessWidget {
  final Animation<double> ambient;
  final double size;

  const _DirectScene({required this.ambient, required this.size});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Owner profile card.
          _Float(
            ambient: ambient,
            phase: 0.4,
            distance: 4,
            child: Container(
              width: 184,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
              decoration: BoxDecoration(
                color: const Color(0xFF0E2A47),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0x33FFFFFF)),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0x66000000),
                    blurRadius: 30,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.gold500.withValues(alpha: 0.16),
                      border: Border.all(
                        color: AppColors.gold500.withValues(alpha: 0.65),
                        width: 1.6,
                      ),
                    ),
                    child: Text(
                      'RS',
                      style: _style(
                        size: 19,
                        weight: FontWeight.w800,
                        color: AppColors.gold400,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Ravi Sharma',
                    style: _style(
                      size: 14.5,
                      weight: FontWeight.w700,
                      color: const Color(0xFFFFFFFF),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const GruhaIcon(
                        GruhaIcons.shieldCheck,
                        size: 13,
                        color: Color(0xFF34D399),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          'Verified owner',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _style(
                            size: 11.5,
                            weight: FontWeight.w600,
                            color: const Color(0xFF34D399),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0x14FFFFFF),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const GruhaIcon(
                          GruhaIcons.building,
                          size: 14,
                          color: Color(0xB3FFFFFF),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Kokapet · 3 BHK',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _style(
                              size: 12,
                              weight: FontWeight.w600,
                              color: const Color(0xE6FFFFFF),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Zero brokerage pill.
          Positioned(
            top: size * 0.10,
            left: 0,
            child: _Float(
              ambient: ambient,
              phase: 1.5,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                decoration: BoxDecoration(
                  color: AppColors.gold500,
                  borderRadius: GruhaRadius.pillAll,
                  border: Border.all(
                    color: const Color(0xFFFFFFFF).withValues(alpha: 0.4),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.gold500.withValues(alpha: 0.42),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const GruhaIcon(
                      GruhaIcons.tag,
                      size: 14,
                      color: AppColors.navy950,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '₹0 brokerage',
                      style: _style(
                        size: 12.5,
                        weight: FontWeight.w800,
                        color: AppColors.navy950,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Visit pass pill.
          Positioned(
            bottom: size * 0.09,
            right: 0,
            child: _Float(
              ambient: ambient,
              phase: 2.8,
              child: Container(
                padding: const EdgeInsets.fromLTRB(11, 9, 13, 9),
                decoration: BoxDecoration(
                  color: const Color(0xF20B2948),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0x2EFFFFFF),
                  ),
                  boxShadow: GruhaShadows.floating,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.gold500.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const GruhaIcon(
                        GruhaIcons.qrCode,
                        size: 15,
                        color: AppColors.gold400,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Visit pass',
                          style: _style(
                            size: 11.5,
                            weight: FontWeight.w700,
                            color: const Color(0xFFFFFFFF),
                          ),
                        ),
                        Text(
                          'GS-4821 · Tomorrow',
                          style: _style(
                            size: 10.5,
                            weight: FontWeight.w500,
                            color: const Color(0x99FFFFFF),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Slide 3 — Gruha AI conversation bubbles.
class _AiScene extends StatelessWidget {
  final Animation<double> ambient;
  final double size;

  const _AiScene({required this.ambient, required this.size});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // AI orb.
          _Float(
            ambient: ambient,
            phase: 0.2,
            distance: 4,
            child: Container(
              width: 116,
              height: 116,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.gold400, AppColors.gold600],
                ),
                border: Border.all(
                  color: const Color(0xFFFFFFFF).withValues(alpha: 0.35),
                  width: 1.4,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.gold500.withValues(alpha: 0.45),
                    blurRadius: 34,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: const GruhaIcon(
                GruhaIcons.sparkles,
                size: 50,
                color: AppColors.navy950,
                strokeWidth: 1.9,
              ),
            ),
          ),
          // User prompt bubble.
          Positioned(
            top: size * 0.07,
            left: 0,
            right: size * 0.04,
            child: _Float(
              ambient: ambient,
              phase: 1.2,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  constraints: BoxConstraints(maxWidth: size * 0.70),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0x1FFFFFFF),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(16),
                      topRight: Radius.circular(16),
                      bottomRight: Radius.circular(16),
                      bottomLeft: Radius.circular(4),
                    ),
                    border: Border.all(color: const Color(0x33FFFFFF)),
                  ),
                  child: Text(
                    'Find a 3 BHK in Kokapet under ₹2 Cr',
                    style: _style(
                      size: 12.5,
                      weight: FontWeight.w600,
                      color: const Color(0xF2FFFFFF),
                      height: 1.35,
                    ),
                  ),
                ),
              ),
            ),
          ),
          // AI reply bubble.
          Positioned(
            bottom: size * 0.07,
            left: size * 0.04,
            right: 0,
            child: _Float(
              ambient: ambient,
              phase: 2.6,
              child: Align(
                alignment: Alignment.centerRight,
                child: Container(
                  constraints: BoxConstraints(maxWidth: size * 0.76),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xF50B2948),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(16),
                      topRight: Radius.circular(16),
                      bottomLeft: Radius.circular(16),
                      bottomRight: Radius.circular(4),
                    ),
                    border: Border.all(
                      color: AppColors.gold500.withValues(alpha: 0.45),
                    ),
                    boxShadow: GruhaShadows.floating,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.gold500.withValues(alpha: 0.18),
                          shape: BoxShape.circle,
                        ),
                        child: const GruhaIcon(
                          GruhaIcons.sparkles,
                          size: 15,
                          color: AppColors.gold400,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '4 verified matches',
                              style: _style(
                                size: 12.5,
                                weight: FontWeight.w700,
                                color: const Color(0xFFFFFFFF),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'From ₹1.72 Cr · Ready to move',
                              style: _style(
                                size: 11,
                                weight: FontWeight.w500,
                                color: const Color(0xA6FFFFFF),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Small floating glass card used in scene compositions.
class _SceneCard extends StatelessWidget {
  final GruhaIcons icon;
  final Color iconColor;
  final String title;
  final String subtitle;

  const _SceneCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 9, 14, 9),
      decoration: BoxDecoration(
        color: const Color(0xF20B2948),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0x2EFFFFFF)),
        boxShadow: GruhaShadows.floating,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(8),
            ),
            child: GruhaIcon(icon, size: 15, color: iconColor),
          ),
          const SizedBox(width: 9),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: _style(
                  size: 11.5,
                  weight: FontWeight.w700,
                  color: const Color(0xFFFFFFFF),
                ),
              ),
              Text(
                subtitle,
                style: _style(
                  size: 10.5,
                  weight: FontWeight.w500,
                  color: const Color(0x99FFFFFF),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
