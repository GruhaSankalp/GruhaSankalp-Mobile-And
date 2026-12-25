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
import '../../domain/entities/user_entity.dart';
import '../providers/auth_provider.dart';

/// Custom-UI Signup screen with explicit unchecked terms consent,
/// dev-only OTP banner, password strength meter, and 6-box OTP step.
class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  static const _roles = [
    (UserPersona.buyer, 'Buyer'),
    (UserPersona.owner, 'Owner'),
    (UserPersona.agent, 'Agent'),
    (UserPersona.builder, 'Builder'),
  ];

  UserPersona _role = UserPersona.buyer;
  final _nameC = TextEditingController();
  final _emailC = TextEditingController();
  final _phoneC = TextEditingController();
  final _pwC = TextEditingController();
  final _otpC = TextEditingController();

  bool _agreed = false; // Explicit consent (NOT pre-checked!).
  bool _otpSent = false;
  int _resendSec = 0;
  Timer? _timer;

  String? _nameErr;
  String? _emailErr;
  String? _phoneErr;
  String? _pwErr;
  String? _otpErr;

  @override
  void dispose() {
    _timer?.cancel();
    _nameC.dispose();
    _emailC.dispose();
    _phoneC.dispose();
    _pwC.dispose();
    _otpC.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _resendSec = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      if (_resendSec <= 1) {
        t.cancel();
        setState(() => _resendSec = 0);
      } else {
        setState(() => _resendSec--);
      }
    });
  }

  Future<void> _sendOtp() async {
    final ne = FormValidators.validateFullName(_nameC.text);
    final ee = FormValidators.validateEmail(_emailC.text);
    final pe = FormValidators.validatePhone(_phoneC.text);
    final pwe = FormValidators.validateSignupPassword(_pwC.text);

    setState(() {
      _nameErr = ne;
      _emailErr = ee;
      _phoneErr = pe;
      _pwErr = pwe;
    });
    if (ne != null || ee != null || pe != null || pwe != null) return;
    if (!_agreed) {
      context.showToast('Please accept the Terms & Privacy Policy', isError: true);
      return;
    }

    final sent = await ref
        .read(authNotifierProvider.notifier)
        .requestOtp(_phoneC.text.trim(), purpose: 'signup');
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

  Future<void> _verifyAndCreate() async {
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
    final ok = await notifier.signup(
      fullName: _nameC.text.trim(),
      email: _emailC.text.trim(),
      phone: _phoneC.text.trim(),
      password: _pwC.text,
      persona: _role,
      verificationToken: token,
    );
    if (!mounted) return;
    if (ok) {
      context.showToast('Account created! Welcome to GruhaSankalp.', isSuccess: true);
      context.go('/home');
    } else {
      final err = ref.read(authNotifierProvider).errorMessage;
      if (err != null) context.showToast(err, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authNotifierProvider);
    final g = context.gruha;

    return GruhaScaffold(
      topBar: const GruhaTopBar(title: 'Create Account', fallbackRoute: '/login'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Join GruhaSankalp', style: context.gType.display.copyWith(fontSize: 24)),
            const SizedBox(height: 4),
            Text(
              'Verified homes, zero spam, transparent legal workflow.',
              style: context.gType.subtext,
            ),
            const SizedBox(height: 16),
            GruhaCard(
              elevated: true,
              padding: const EdgeInsets.all(18),
              child: _otpSent ? _buildOtpStep(auth) : _buildDetailsStep(auth),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Already have an account? ', style: context.gType.subtext),
                GestureDetector(
                  onTap: () => context.go('/login'),
                  child: Text(
                    'Sign In',
                    style: context.gType.bodyStrong.copyWith(
                      color: g.isDark ? const Color(0xFFFFFFFF) : AppColors.navy900,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailsStep(AuthState auth) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('I am joining as', style: context.gType.label),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _roles
              .map(
                (r) => GruhaChip(
                  label: r.$2,
                  selected: _role == r.$1,
                  onTap: () => setState(() => _role = r.$1),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 14),
        GruhaTextField(
          controller: _nameC,
          label: 'Full Name',
          hint: 'e.g. Naveen Reddy',
          prefixIcon: GruhaIcons.user,
          textInputAction: TextInputAction.next,
          errorText: _nameErr,
          onChanged: (_) {
            if (_nameErr != null) setState(() => _nameErr = null);
          },
        ),
        const SizedBox(height: 10),
        GruhaTextField(
          controller: _emailC,
          label: 'Email Address',
          hint: 'you@example.com',
          prefixIcon: GruhaIcons.mail,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          errorText: _emailErr,
          onChanged: (_) {
            if (_emailErr != null) setState(() => _emailErr = null);
          },
        ),
        const SizedBox(height: 10),
        GruhaTextField(
          controller: _phoneC,
          label: 'Mobile Number',
          hint: '10-digit Indian mobile',
          prefixText: '+91',
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          errorText: _phoneErr,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(10),
          ],
          onChanged: (_) {
            if (_phoneErr != null) setState(() => _phoneErr = null);
          },
        ),
        const SizedBox(height: 10),
        GruhaTextField(
          controller: _pwC,
          label: 'Password',
          hint: 'Minimum 8 characters',
          prefixIcon: GruhaIcons.lock,
          obscureText: true,
          errorText: _pwErr,
          onChanged: (_) => setState(() => _pwErr = null),
        ),
        GruhaPasswordStrengthBar(password: _pwC.text),
        const SizedBox(height: 10),
        GruhaCheckbox(
          value: _agreed,
          onChanged: (v) => setState(() => _agreed = v),
          label: 'I agree to GruhaSankalp Terms of Service & Privacy Policy.',
        ),
        const SizedBox(height: 12),
        GruhaButton(
          label: 'Verify Mobile & Continue',
          variant: GruhaButtonVariant.gold,
          icon: GruhaIcons.arrowRight,
          isLoading: auth.isLoading,
          onPressed: _sendOtp,
        ),
      ],
    );
  }

  Widget _buildOtpStep(AuthState auth) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Verify +91 ${_phoneC.text.trim()}', style: context.gType.h3),
        const SizedBox(height: 4),
        Text(
          'Enter the 6-digit code sent to your mobile number.',
          style: context.gType.subtext,
        ),
        const SizedBox(height: 12),
        if (EnvConfig.isDev && auth.devOtpCode != null)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: context.gruha.amberSoft,
              borderRadius: GruhaRadius.mdAll,
              border: Border.all(
                color: AppColors.warningAmber.withValues(alpha: 0.4),
              ),
            ),
            child: Text(
              'DEV OTP Code: ${auth.devOtpCode}',
              style: context.gType.label.copyWith(color: context.gruha.amber),
            ),
          ),
        GruhaOtpInput(
          controller: _otpC,
          onCompleted: (_) => _verifyAndCreate(),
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
              child: Text('Edit details', style: context.gType.caption),
            ),
            GestureDetector(
              onTap: _resendSec > 0 ? null : _sendOtp,
              child: Text(
                _resendSec > 0 ? 'Resend in ${_resendSec}s' : 'Resend OTP',
                style: context.gType.label.copyWith(
                  color: _resendSec > 0 ? context.gruha.muted : AppColors.steel,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        GruhaButton(
          label: 'Create Account',
          variant: GruhaButtonVariant.gold,
          isLoading: auth.isLoading,
          onPressed: _verifyAndCreate,
        ),
      ],
    );
  }
}
