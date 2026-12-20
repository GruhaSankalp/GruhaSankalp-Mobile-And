import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/env_config.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/ui/gruha_ui.dart';
import '../../../../core/validators/form_validators.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../providers/auth_provider.dart';

/// Custom-UI Login screen matching web `AuthCard.tsx` (`LoginForm` + `PhoneLoginForm`).
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  int _mode = 0; // 0 = Password, 1 = Phone OTP
  final _emailC = TextEditingController();
  final _pwC = TextEditingController();
  final _phoneC = TextEditingController();
  final _otpC = TextEditingController();

  bool _rememberMe = true;
  bool _otpSent = false;
  int _resendSec = 0;
  Timer? _resendTimer;

  String? _emailErr;
  String? _pwErr;
  String? _phoneErr;
  String? _otpErr;

  @override
  void dispose() {
    _resendTimer?.cancel();
    _emailC.dispose();
    _pwC.dispose();
    _phoneC.dispose();
    _otpC.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _resendTimer?.cancel();
    setState(() => _resendSec = 30);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      if (_resendSec <= 1) {
        t.cancel();
        setState(() => _resendSec = 0);
      } else {
        setState(() => _resendSec--);
      }
    });
  }

  Future<void> _submitPassword() async {
    final ee = FormValidators.validateEmailOrPhone(_emailC.text);
    final pe = FormValidators.validateLoginPassword(_pwC.text);
    setState(() {
      _emailErr = ee;
      _pwErr = pe;
    });
    if (ee != null || pe != null) return;

    final ok = await ref.read(authNotifierProvider.notifier).loginWithPassword(
          emailOrPhone: _emailC.text.trim(),
          password: _pwC.text,
          rememberMe: _rememberMe,
        );
    if (!mounted) return;
    if (ok) {
      context.showToast('Welcome back!', isSuccess: true);
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/home');
      }
    } else {
      final err = ref.read(authNotifierProvider).errorMessage;
      if (err != null) context.showToast(err, isError: true);
    }
  }

  Future<void> _sendOtp() async {
    final pe = FormValidators.validatePhone(_phoneC.text);
    setState(() => _phoneErr = pe);
    if (pe != null) return;

    final sent = await ref
        .read(authNotifierProvider.notifier)
        .requestOtp(_phoneC.text.trim(), purpose: 'login');
    if (!mounted) return;
    if (sent) {
      setState(() => _otpSent = true);
      _startCooldown();
      final devCode = ref.read(authNotifierProvider).devOtpCode;
      if (EnvConfig.isDev && devCode != null) {
        context.showToast('DEV OTP: $devCode', isWarning: true);
      } else {
        context.showToast('OTP sent to +91 ${_phoneC.text.trim()}', isSuccess: true);
      }
    } else {
      final err = ref.read(authNotifierProvider).errorMessage;
      if (err != null) context.showToast(err, isError: true);
    }
  }

  Future<void> _verifyAndLogin() async {
    final oe = FormValidators.validateOtp(_otpC.text);
    setState(() => _otpErr = oe);
    if (oe != null) return;

    final notifier = ref.read(authNotifierProvider.notifier);
    final token = await notifier.verifyOtp(_phoneC.text.trim(), _otpC.text.trim());
    if (!mounted || token == null) {
      final err = ref.read(authNotifierProvider).errorMessage;
      if (mounted && err != null) context.showToast(err, isError: true);
      return;
    }
    final ok = await notifier.loginWithPhone(verificationToken: token);
    if (!mounted) return;
    if (ok) {
      context.showToast('Signed in successfully!', isSuccess: true);
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/home');
      }
    } else {
      final err = ref.read(authNotifierProvider).errorMessage;
      if (err != null) context.showToast(err, isError: true);
    }
  }

  void _openForgotSheet() {
    showGruhaDialog(
      context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Reset / Recover Access', style: ctx.gType.h2),
            const SizedBox(height: 8),
            Text(
              'You can sign in instantly using the Phone OTP tab, or contact our help desk to reset your password.',
              style: ctx.gType.subtext.copyWith(fontSize: 13),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: GruhaButton(
                    label: 'Use OTP Login',
                    variant: GruhaButtonVariant.gold,
                    size: GruhaButtonSize.sm,
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      setState(() => _mode = 1);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: GruhaButton(
                    label: 'Help Desk',
                    variant: GruhaButtonVariant.outline,
                    size: GruhaButtonSize.sm,
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      context.push('/support?tab=callback');
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authNotifierProvider);
    final g = context.gruha;

    return GruhaScaffold(
      topBar: const GruhaTopBar(title: 'Sign In', fallbackRoute: '/home'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GruhaLogo(
              darkBackground: g.isDark,
              showTagline: true,
              markSize: 42,
              fontSize: 21,
            ),
            const SizedBox(height: 16),
            Text('Welcome Back', style: context.gType.display.copyWith(fontSize: 24)),
            const SizedBox(height: 4),
            Text(
              'Access saved properties, QR gate passes, seller hub & Gruha AI.',
              style: context.gType.subtext,
            ),
            const SizedBox(height: 20),
            GruhaSegmentedTabs(
              tabs: const ['Email / Password', 'Phone OTP'],
              activeIndex: _mode,
              onChanged: (i) {
                ref.read(authNotifierProvider.notifier).clearError();
                setState(() => _mode = i);
              },
            ),
            const SizedBox(height: 18),
            GruhaCard(
              elevated: true,
              padding: const EdgeInsets.all(18),
              child: _mode == 0 ? _buildPasswordForm(auth) : _buildOtpForm(auth),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('New to GruhaSankalp? ', style: context.gType.subtext),
                GestureDetector(
                  onTap: () => context.push('/signup'),
                  child: Text(
                    'Create Account',
                    style: context.gType.bodyStrong.copyWith(
                      color: g.isDark ? AppColors.gold400 : AppColors.navy900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            GruhaButton(
              label: 'Explore homes as guest',
              variant: GruhaButtonVariant.outline,
              icon: GruhaIcons.compass,
              onPressed: () => context.go('/home'),
            ),
            const SizedBox(height: 14),
            Center(
              child: GestureDetector(
                onTap: () => context.push('/support?tab=legal'),
                child: Text(
                  'By continuing, you agree to our Terms & Privacy Policy',
                  textAlign: TextAlign.center,
                  style: context.gType.caption.copyWith(
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPasswordForm(AuthState auth) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GruhaTextField(
          controller: _emailC,
          label: 'Email or Mobile Number',
          hint: 'you@example.com or 98XXXXXXXX',
          prefixIcon: GruhaIcons.mail,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          errorText: _emailErr,
          onChanged: (_) {
            if (_emailErr != null) setState(() => _emailErr = null);
          },
        ),
        const SizedBox(height: 12),
        GruhaTextField(
          controller: _pwC,
          label: 'Password',
          hint: 'Enter your password',
          prefixIcon: GruhaIcons.lock,
          obscureText: true,
          errorText: _pwErr,
          onSubmitted: (_) => _submitPassword(),
          onChanged: (_) {
            if (_pwErr != null) setState(() => _pwErr = null);
          },
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: GruhaCheckbox(
                value: _rememberMe,
                onChanged: (v) => setState(() => _rememberMe = v),
                label: 'Remember me',
              ),
            ),
            GestureDetector(
              onTap: _openForgotSheet,
              child: Text(
                'Forgot?',
                style: context.gType.label.copyWith(color: AppColors.gold600),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        GruhaButton(
          label: 'Sign In',
          icon: GruhaIcons.arrowRight,
          isLoading: auth.isLoading,
          onPressed: _submitPassword,
        ),
      ],
    );
  }

  Widget _buildOtpForm(AuthState auth) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GruhaTextField(
          controller: _phoneC,
          label: 'Indian Mobile Number',
          hint: '10-digit number',
          prefixText: '+91',
          keyboardType: TextInputType.phone,
          readOnly: _otpSent,
          errorText: _phoneErr,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(10),
          ],
          onChanged: (_) {
            if (_phoneErr != null) setState(() => _phoneErr = null);
          },
        ),
        if (_otpSent) ...[
          const SizedBox(height: 14),
          if (EnvConfig.isDev && auth.devOtpCode != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: context.gruha.amberSoft,
                borderRadius: GruhaRadius.mdAll,
                border: Border.all(color: AppColors.warningAmber.withValues(alpha: 0.4)),
              ),
              child: Text(
                'DEV OTP Code: ${auth.devOtpCode}',
                style: context.gType.label.copyWith(color: context.gruha.amber),
              ),
            ),
          Text('Enter 6-digit OTP', style: context.gType.label),
          const SizedBox(height: 8),
          GruhaOtpInput(
            controller: _otpC,
            onCompleted: (_) => _verifyAndLogin(),
          ),
          if (_otpErr != null) ...[
            const SizedBox(height: 6),
            Text(
              _otpErr!,
              style: context.gType.caption.copyWith(color: context.gruha.danger),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                onTap: () => setState(() {
                  _otpSent = false;
                  _otpC.clear();
                }),
                child: Text('Change number', style: context.gType.caption),
              ),
              GestureDetector(
                onTap: _resendSec > 0 ? null : _sendOtp,
                child: Text(
                  _resendSec > 0 ? 'Resend in ${_resendSec}s' : 'Resend OTP',
                  style: context.gType.label.copyWith(
                    color: _resendSec > 0 ? context.gruha.muted : AppColors.gold600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          GruhaButton(
            label: 'Verify & Sign In',
            variant: GruhaButtonVariant.gold,
            isLoading: auth.isLoading,
            onPressed: _verifyAndLogin,
          ),
        ] else ...[
          const SizedBox(height: 14),
          GruhaButton(
            label: 'Send OTP',
            icon: GruhaIcons.send,
            isLoading: auth.isLoading,
            onPressed: _sendOtp,
          ),
        ],
      ],
    );
  }
}
