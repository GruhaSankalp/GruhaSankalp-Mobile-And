import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/exceptions/app_exceptions.dart';
import '../../core/ui/gruha_ui.dart';
import '../../core/utils/haptics.dart';
import '../../core/validators/form_validators.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/engagement/data/engagement_service.dart';
import '../extensions/context_extensions.dart';

/// Custom-UI enquiry sheet matching web `ContactOwnerModal.tsx` (listings) and
/// `ProjectEnquiryModal.tsx` (builder projects). Exactly one id is set.
class SendEnquiryModal extends ConsumerStatefulWidget {
  final String? propertyId;
  final String? projectId;

  /// Name of the listing or project.
  final String propertyTitle;
  final String? initialMessage;

  const SendEnquiryModal({
    super.key,
    this.propertyId,
    this.projectId,
    required this.propertyTitle,
    this.initialMessage,
  }) : assert((propertyId == null) != (projectId == null));

  static Future<void> show(
    BuildContext context, {
    String? propertyId,
    String? projectId,
    required String propertyTitle,
    String? initialMessage,
  }) {
    return showGruhaSheet(
      context,
      maxHeightFactor: 0.88,
      builder: (_) => SendEnquiryModal(
        propertyId: propertyId,
        projectId: projectId,
        propertyTitle: propertyTitle,
        initialMessage: initialMessage,
      ),
    );
  }

  @override
  ConsumerState<SendEnquiryModal> createState() => _SendEnquiryModalState();
}

class _SendEnquiryModalState extends ConsumerState<SendEnquiryModal> {
  late final TextEditingController _nameC;
  late final TextEditingController _phoneC;
  late final TextEditingController _emailC;
  late final TextEditingController _msgC;

  bool _loading = false;
  bool _sent = false;

  String? _nameErr;
  String? _phoneErr;
  String? _emailErr;
  String? _msgErr;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authNotifierProvider).user;
    final cleanPhone = (user?.phoneNumber ?? '')
        .replaceAll(RegExp(r'^\+91'), '')
        .replaceAll(RegExp(r'\D'), '');
    _nameC = TextEditingController(text: user?.fullName ?? '');
    _phoneC = TextEditingController(
      text: cleanPhone.length > 10
          ? cleanPhone.substring(cleanPhone.length - 10)
          : cleanPhone,
    );
    _emailC = TextEditingController(text: user?.email ?? '');
    _msgC = TextEditingController(
      text: widget.initialMessage ??
          'Hi, I am interested in "${widget.propertyTitle}". Please share details and availability for a visit.',
    );
  }

  @override
  void dispose() {
    _nameC.dispose();
    _phoneC.dispose();
    _emailC.dispose();
    _msgC.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final nameErr = FormValidators.validateFullName(_nameC.text);
    final phoneErr = FormValidators.validateContactPhone(_phoneC.text);
    final emailErr = FormValidators.validateEmail(_emailC.text);
    final msgErr = FormValidators.validateEnquiryMessage(_msgC.text);

    setState(() {
      _nameErr = nameErr;
      _phoneErr = phoneErr;
      _emailErr = emailErr;
      _msgErr = msgErr;
    });
    if (nameErr != null ||
        phoneErr != null ||
        emailErr != null ||
        msgErr != null) {
      return;
    }

    Haptics.light();
    setState(() => _loading = true);
    try {
      await ref.read(engagementServiceProvider).sendEnquiry(
            propertyId: widget.propertyId,
            projectId: widget.projectId,
            name: _nameC.text.trim(),
            phone: _phoneC.text.trim(),
            email: _emailC.text.trim(),
            message: _msgC.text.trim(),
          );
      ref.invalidate(ownerEnquiriesProvider);
      if (!mounted) return;
      Haptics.success();
      setState(() {
        _loading = false;
        _sent = true;
      });
    } catch (e) {
      if (!mounted) return;
      Haptics.warning();
      final msg = e is AppException ? e.message : 'Could not send enquiry.';
      context.showToast(msg, isError: true);
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
      child: _sent
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 8),
                GruhaModalSuccess(
                  title: 'Enquiry Sent',
                  message:
                      'The ${widget.projectId != null ? 'builder' : 'property lister'} has been notified about your interest in ${widget.propertyTitle}.',
                ),
                const SizedBox(height: 18),
                GruhaButton(
                  label: 'Done',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.projectId != null
                                ? 'Contact Builder'
                                : 'Send Direct Enquiry',
                            style: context.gType.h2,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.propertyTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                context.gType.subtext.copyWith(fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                    GruhaIconButton(
                      icon: GruhaIcons.close,
                      size: 34,
                      iconSize: 16,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                GruhaTextField(
                  controller: _nameC,
                  label: 'Full Name',
                  hint: 'Enter your name',
                  prefixIcon: GruhaIcons.user,
                  errorText: _nameErr,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) {
                    if (_nameErr != null) setState(() => _nameErr = null);
                  },
                ),
                const SizedBox(height: 10),
                GruhaTextField(
                  controller: _phoneC,
                  label: 'Mobile Number',
                  hint: '10-digit mobile number',
                  prefixText: '+91',
                  keyboardType: TextInputType.phone,
                  errorText: _phoneErr,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  textInputAction: TextInputAction.next,
                  onChanged: (_) {
                    if (_phoneErr != null) setState(() => _phoneErr = null);
                  },
                ),
                const SizedBox(height: 10),
                GruhaTextField(
                  controller: _emailC,
                  label: 'Email Address',
                  hint: 'you@example.com',
                  prefixIcon: GruhaIcons.mail,
                  keyboardType: TextInputType.emailAddress,
                  errorText: _emailErr,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) {
                    if (_emailErr != null) setState(() => _emailErr = null);
                  },
                ),
                const SizedBox(height: 10),
                GruhaTextField(
                  controller: _msgC,
                  label: 'Message',
                  hint: 'Ask about price, documents, or visit slots...',
                  minLines: 3,
                  maxLines: 5,
                  maxLength: 500,
                  errorText: _msgErr,
                  onChanged: (_) {
                    if (_msgErr != null) setState(() => _msgErr = null);
                  },
                ),
                const SizedBox(height: 14),
                GruhaButton(
                  label: 'Send Enquiry',
                  icon: GruhaIcons.send,
                  isLoading: _loading,
                  onPressed: _submit,
                ),
              ],
            ),
    );
  }
}
