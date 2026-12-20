import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/exceptions/app_exceptions.dart';
import '../../../../core/ui/gruha_ui.dart';
import '../../../../core/validators/form_validators.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../engagement/data/engagement_service.dart';
import '../../data/content_service.dart';

/// Unified Support, Callback Request, Legal Policies & Verification Framework screen.
/// Replaces every stub snackbar from Footer, Login, Profile, and Settings!
class SupportScreen extends ConsumerStatefulWidget {
  final String initialTab; // help | callback | legal
  const SupportScreen({super.key, this.initialTab = 'help'});

  @override
  ConsumerState<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends ConsumerState<SupportScreen> {
  static const _tabs = ['Support Ticket', 'Callback', 'FAQ & Legal'];
  late int _tabIdx;

  late final TextEditingController _nameC;
  late final TextEditingController _emailC;
  final _subjectC = TextEditingController();
  final _messageC = TextEditingController();
  late final TextEditingController _callbackPhoneC;

  bool _sendingTicket = false;
  bool _sendingCallback = false;
  int _openFaq = 0;

  String? _nameErr;
  String? _emailErr;
  String? _subjErr;
  String? _msgErr;
  String? _cbErr;

  @override
  void initState() {
    super.initState();
    _tabIdx = switch (widget.initialTab) {
      'callback' => 1,
      'legal' => 2,
      _ => 0,
    };
    final u = ref.read(authNotifierProvider).user;
    final cleanPhone = (u?.phoneNumber ?? '')
        .replaceAll(RegExp(r'^\+91'), '')
        .replaceAll(RegExp(r'\D'), '');
    _nameC = TextEditingController(text: u?.fullName ?? '');
    _emailC = TextEditingController(text: u?.email ?? '');
    _callbackPhoneC = TextEditingController(
      text: cleanPhone.length > 10
          ? cleanPhone.substring(cleanPhone.length - 10)
          : cleanPhone,
    );
  }

  @override
  void dispose() {
    _nameC.dispose();
    _emailC.dispose();
    _subjectC.dispose();
    _messageC.dispose();
    _callbackPhoneC.dispose();
    super.dispose();
  }

  Future<void> _submitTicket() async {
    final ne = FormValidators.validateFullName(_nameC.text);
    final ee = FormValidators.validateEmail(_emailC.text);
    final se = _subjectC.text.trim().length < 4
        ? 'Subject must be at least 4 characters'
        : null;
    final me = _messageC.text.trim().length < 10
        ? 'Please describe your issue (min 10 characters)'
        : null;

    setState(() {
      _nameErr = ne;
      _emailErr = ee;
      _subjErr = se;
      _msgErr = me;
    });
    if (ne != null || ee != null || se != null || me != null) return;

    setState(() => _sendingTicket = true);
    try {
      await ref.read(contentServiceProvider).createSupportTicket(
            name: _nameC.text.trim(),
            email: _emailC.text.trim(),
            subject: _subjectC.text.trim(),
            message: _messageC.text.trim(),
          );
      if (!mounted) return;
      _subjectC.clear();
      _messageC.clear();
      setState(() => _sendingTicket = false);
      context.showToast('Support ticket submitted!', isSuccess: true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _sendingTicket = false);
      context.showToast(
        e is AppException ? e.message : 'Could not raise ticket.',
        isError: true,
      );
    }
  }

  Future<void> _submitCallback() async {
    final pe = FormValidators.validateContactPhone(_callbackPhoneC.text);
    setState(() => _cbErr = pe);
    if (pe != null) return;

    setState(() => _sendingCallback = true);
    try {
      await ref.read(engagementServiceProvider).requestCallback(
            phone: _callbackPhoneC.text.trim(),
            source: 'mobile-support',
          );
      if (!mounted) return;
      setState(() => _sendingCallback = false);
      context.showToast('Callback requested! Our desk will call shortly.',
          isSuccess: true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _sendingCallback = false);
      context.showToast(
        e is AppException ? e.message : 'Could not queue callback.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    return GruhaScaffold(
      topBar: const GruhaTopBar(
        title: 'Help, Support & Legal',
        subtitle: '+91 98174 36891 · support@gruhasankalp.com',
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            color: g.surface,
            child: GruhaSegmentedTabs(
              tabs: _tabs,
              activeIndex: _tabIdx,
              onChanged: (i) => setState(() => _tabIdx = i),
            ),
          ),
          const GruhaDivider(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: switch (_tabIdx) {
                0 => _buildTicketForm(),
                1 => _buildCallbackForm(),
                _ => _buildLegalPolicies(),
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTicketForm() {
    return GruhaCard(
      elevated: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Raise a Support Ticket', style: context.gType.h2),
          const SizedBox(height: 4),
          Text(
            'Need help with a listing, escrow hold, or verification case?',
            style: context.gType.subtext,
          ),
          const SizedBox(height: 14),
          GruhaTextField(
            controller: _nameC,
            label: 'Full Name',
            prefixIcon: GruhaIcons.user,
            errorText: _nameErr,
          ),
          const SizedBox(height: 10),
          GruhaTextField(
            controller: _emailC,
            label: 'Email',
            prefixIcon: GruhaIcons.mail,
            keyboardType: TextInputType.emailAddress,
            errorText: _emailErr,
          ),
          const SizedBox(height: 10),
          GruhaTextField(
            controller: _subjectC,
            label: 'Subject',
            hint: 'e.g. Verification document upload issue',
            errorText: _subjErr,
          ),
          const SizedBox(height: 10),
          GruhaTextField(
            controller: _messageC,
            label: 'Details',
            hint: 'Tell us what happened…',
            minLines: 4,
            maxLines: 6,
            errorText: _msgErr,
          ),
          const SizedBox(height: 14),
          GruhaButton(
            label: 'Submit Ticket',
            icon: GruhaIcons.send,
            isLoading: _sendingTicket,
            onPressed: _submitTicket,
          ),
        ],
      ),
    );
  }

  Widget _buildCallbackForm() {
    return GruhaCard(
      elevated: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const GruhaBadge(
            label: 'Help Desk',
            tone: GruhaBadgeTone.gold,
            icon: GruhaIcons.phone,
          ),
          const SizedBox(height: 10),
          Text('Request a Free Callback', style: context.gType.h2),
          const SizedBox(height: 4),
          Text(
            'Enter your 10-digit Indian number and a GruhaSankalp advisor will call you back.',
            style: context.gType.subtext,
          ),
          const SizedBox(height: 14),
          GruhaTextField(
            controller: _callbackPhoneC,
            label: 'Mobile Number',
            prefixText: '+91',
            hint: '98XXXXXXXX',
            keyboardType: TextInputType.phone,
            errorText: _cbErr,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
          ),
          const SizedBox(height: 14),
          GruhaButton(
            label: 'Request Callback',
            variant: GruhaButtonVariant.gold,
            icon: GruhaIcons.phone,
            isLoading: _sendingCallback,
            onPressed: _submitCallback,
          ),
          const SizedBox(height: 14),
          const GruhaDivider(),
          const SizedBox(height: 12),
          GruhaListRow(
            padding: EdgeInsets.zero,
            leading: const GruhaIcon(GruhaIcons.phone, size: 17),
            title: '+91 98174 36891',
            subtitle: 'Tap to copy phone number',
            onTap: () {
              Clipboard.setData(const ClipboardData(text: '+919817436891'));
              context.showToast('Phone number copied', isSuccess: true);
            },
          ),
          const SizedBox(height: 8),
          GruhaListRow(
            padding: EdgeInsets.zero,
            leading: const GruhaIcon(GruhaIcons.mail, size: 17),
            title: 'support@gruhasankalp.com',
            subtitle: 'Tap to copy email',
            onTap: () {
              Clipboard.setData(
                const ClipboardData(text: 'support@gruhasankalp.com'),
              );
              context.showToast('Email copied', isSuccess: true);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLegalPolicies() {
    const items = [
      (
        'How does GruhaSankalp 3-Gate Verification work?',
        'Gate 1: Initial listing screening by our field/agent team (requests required proofs or rejects spam). Document Stage: Owner uploads Ownership Proof, RERA Certificate, Tax Receipt, or Encumbrance Certificate. Gate 2: Agent verifies documents before final admin approval turns the property Verified.',
      ),
      (
        'Are there brokerage charges on Direct Owner homes?',
        'No. Listings marked Direct Owner connect you straight to the verified owner with 0% brokerage fees.',
      ),
      (
        'How many steps does posting a property take?',
        '5 guided steps: Category & Type, Location & Price (with map pin), Specifications & Amenities, Title & AI Description, and Photos & Publish.',
      ),
      (
        'Escrow Safety & Refund Policy',
        'Token advances held through GruhaSankalp remain in Held status until verification and document milestones are met. Advances are 100% refundable prior to signing a sale or lease agreement.',
      ),
      (
        'Privacy Policy',
        'We store access tokens and preferences securely in encrypted device storage. Owner contact phone and email are hidden from public feeds and revealed only to authenticated users on explicit request.',
      ),
      (
        'Terms of Service',
        'By posting or enquiring on GruhaSankalp, users agree to provide accurate property information, valid contact details, and authentic ownership documentation when requested.',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          GruhaAccordion(
            title: items[i].$1,
            content: items[i].$2,
            expanded: _openFaq == i,
            onToggle: () => setState(() => _openFaq = _openFaq == i ? -1 : i),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

