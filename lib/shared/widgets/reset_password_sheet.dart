import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/config/env_config.dart';
import '../../core/exceptions/app_exceptions.dart';
import '../../core/ui/gruha_ui.dart';
import '../../core/validators/form_validators.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../extensions/context_extensions.dart';

/// Forgot password: mobile number → OTP → new password.
class ResetPasswordSheet extends ConsumerStatefulWidget {
  const ResetPasswordSheet({super.key});

  static Future<void> show(BuildContext context) => showGruhaSheet(
        context,
        maxHeightFactor: 0.85,
        builder: (_) => const ResetPasswordSheet(),
      );

  @override
  ConsumerState<ResetPasswordSheet> createState() => _ResetPasswordSheetState();
}

class _ResetPasswordSheetState extends ConsumerState<ResetPasswordSheet> {
  final _phoneC = TextEditingController();
  final _otpC = TextEditingController();
  final _passwordC = TextEditingController();
  bool _codeSent = false;
  bool _busy = false;

  @override
  void dispose() {
    _phoneC.dispose();
    _otpC.dispose();
    _passwordC.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) {
        context.showToast(
          e is AppException ? e.message : 'Something went wrong. Try again.',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendCode() async {
    final error = FormValidators.validatePhone(_phoneC.text);
    if (error != null) return context.showToast(error, isError: true);
    await _run(() async {
      final result = await ref
          .read(authRemoteDataSourceProvider)
          .requestOtp(normalizeIndianPhone(_phoneC.text), purpose: 'reset');
      if (!mounted) return;
      setState(() => _codeSent = true);
      if (EnvConfig.isDev && result.devCode != null) {
        context.showToast('DEV OTP: ${result.devCode}', isWarning: true);
      }
    });
  }

  Future<void> _save() async {
    final error = FormValidators.validateOtp(_otpC.text) ??
        FormValidators.validateSignupPassword(_passwordC.text);
    if (error != null) return context.showToast(error, isError: true);
    await _run(() async {
      final remote = ref.read(authRemoteDataSourceProvider);
      final token = await remote.verifyOtp(
          normalizeIndianPhone(_phoneC.text), _otpC.text.trim());
      await remote.resetPassword(token, _passwordC.text);
      if (!mounted) return;
      context.showToast('Password updated. Please sign in.', isSuccess: true);
      Navigator.of(context).pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Reset password', style: context.gType.h2),
          const SizedBox(height: 4),
          Text(
            _codeSent
                ? 'Enter the code we sent and choose a new password.'
                : 'We will send a code to your registered mobile number.',
            style: context.gType.subtext,
          ),
          const SizedBox(height: 16),
          GruhaTextField(
            controller: _phoneC,
            label: 'Mobile number',
            prefixText: '+91',
            keyboardType: TextInputType.phone,
            readOnly: _codeSent,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
          ),
          if (_codeSent) ...[
            const SizedBox(height: 14),
            GruhaOtpInput(controller: _otpC, onCompleted: (_) {}),
            const SizedBox(height: 14),
            GruhaTextField(
              controller: _passwordC,
              label: 'New password',
              hint: 'At least 8 characters',
              obscureText: true,
            ),
          ],
          const SizedBox(height: 18),
          GruhaButton(
            label: _codeSent ? 'Update password' : 'Send code',
            isLoading: _busy,
            onPressed: _codeSent ? _save : _sendCode,
          ),
        ],
      ),
    );
  }
}
