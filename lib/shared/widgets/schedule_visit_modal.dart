import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/exceptions/app_exceptions.dart';
import '../../core/ui/gruha_ui.dart';
import '../../core/utils/haptics.dart';
import '../../core/validators/form_validators.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/engagement/data/engagement_service.dart';
import '../extensions/context_extensions.dart';

/// Custom-UI visit scheduler with user prefill, contact method selector,
/// custom calendar date picker, FormValidators, and scannable QR Gate Pass.
class ScheduleVisitModal extends ConsumerStatefulWidget {
  final String propertyId;
  final String propertyTitle;

  const ScheduleVisitModal({
    super.key,
    required this.propertyId,
    required this.propertyTitle,
  });

  static Future<void> show(
    BuildContext context, {
    required String propertyId,
    required String propertyTitle,
  }) {
    return showGruhaSheet(
      context,
      maxHeightFactor: 0.9,
      builder: (_) => ScheduleVisitModal(
        propertyId: propertyId,
        propertyTitle: propertyTitle,
      ),
    );
  }

  @override
  ConsumerState<ScheduleVisitModal> createState() => _ScheduleVisitModalState();
}

class _ScheduleVisitModalState extends ConsumerState<ScheduleVisitModal> {
  static const _slots = ['10:00 AM', '12:00 PM', '03:00 PM', '05:00 PM'];
  static const _methods = ['WhatsApp', 'Phone', 'Email'];

  late final TextEditingController _nameC;
  late final TextEditingController _phoneC;
  late final TextEditingController _emailC;

  DateTime _date = DateTime.now().add(const Duration(days: 1));
  String _slot = _slots[0];
  String _method = _methods[0];
  bool _loading = false;
  VisitItem? _result;

  String? _nameErr;
  String? _phoneErr;
  String? _emailErr;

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
  }

  @override
  void dispose() {
    _nameC.dispose();
    _phoneC.dispose();
    _emailC.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showGruhaDatePicker(
      context,
      initialDate: _date,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 60)),
    );
    if (picked != null && mounted) {
      setState(() => _date = picked);
    }
  }

  Future<void> _submit() async {
    final nameErr = FormValidators.validateFullName(_nameC.text);
    final phoneErr = FormValidators.validateContactPhone(_phoneC.text);
    final emailErr = FormValidators.validateEmail(_emailC.text);

    setState(() {
      _nameErr = nameErr;
      _phoneErr = phoneErr;
      _emailErr = emailErr;
    });
    if (nameErr != null || phoneErr != null || emailErr != null) return;

    Haptics.light();
    setState(() => _loading = true);
    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(_date);
      final visit = await ref.read(engagementServiceProvider).scheduleVisit(
            propertyId: widget.propertyId,
            name: _nameC.text.trim(),
            phone: _phoneC.text.trim(),
            email: _emailC.text.trim(),
            date: dateStr,
            timeSlot: _slot,
            contactMethod: _method,
          );
      ref.invalidate(myVisitsProvider);
      if (!mounted) return;
      Haptics.success();
      setState(() {
        _loading = false;
        _result = visit;
      });
    } catch (e) {
      if (!mounted) return;
      Haptics.warning();
      final msg =
          e is AppException ? e.message : 'Could not schedule site visit.';
      context.showToast(msg, isError: true);
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
      child: _result != null ? _buildSuccess() : _buildForm(),
    );
  }

  Widget _buildSuccess() {
    final g = context.gruha;
    final v = _result!;
    final pass = (v.gatePasscode?.isNotEmpty ?? false)
        ? v.gatePasscode!
        : 'GS-${v.id.substring(0, v.id.length.clamp(0, 6)).toUpperCase()}';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GruhaModalSuccess(
          title: 'Site Visit Confirmed',
          message:
              'Show this gate pass on arrival for ${widget.propertyTitle}.',
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFFFF),
            borderRadius: GruhaRadius.xlAll,
            border: Border.all(color: g.border),
          ),
          child: Column(
            children: [
              QrImageView(
                data: 'GRUHASANKALP|VISIT:${v.id}|PASS:$pass',
                size: 148,
                backgroundColor: const Color(0xFFFFFFFF),
              ),
              const SizedBox(height: 10),
              Text(
                pass,
                style: context.gType.h1.copyWith(
                  color: const Color(0xFF071E36),
                  letterSpacing: 2.2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${v.date} · ${v.timeSlot}',
                style: context.gType.subtext.copyWith(
                  color: const Color(0xFF475569),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: GruhaButton(
                label: 'Copy Passcode',
                variant: GruhaButtonVariant.outline,
                icon: GruhaIcons.copy,
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: pass));
                  context.showToast('Gate passcode copied', isSuccess: true);
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GruhaButton(
                label: 'Done',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildForm() {
    final g = context.gruha;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Schedule Free Site Visit', style: context.gType.h2),
                  const SizedBox(height: 2),
                  Text(
                    widget.propertyTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.gType.subtext.copyWith(fontSize: 12.5),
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
          onChanged: (_) {
            if (_emailErr != null) setState(() => _emailErr = null);
          },
        ),
        const SizedBox(height: 12),
        Text('Preferred Date', style: context.gType.label),
        const SizedBox(height: 6),
        GruhaSurface(
          onTap: _pickDate,
          color: g.inputBg,
          borderRadius: GruhaRadius.lgAll,
          border: Border.all(color: g.border),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              GruhaIcon(GruhaIcons.calendar, size: 17, color: g.muted),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  DateFormat('EEE, dd MMM yyyy').format(_date),
                  style: context.gType.bodyStrong.copyWith(fontSize: 13.5),
                ),
              ),
              GruhaIcon(GruhaIcons.chevronDown, size: 16, color: g.muted),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text('Time Slot', style: context.gType.label),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _slots
              .map(
                (s) => GruhaChip(
                  label: s,
                  selected: _slot == s,
                  onTap: () => setState(() => _slot = s),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 12),
        Text('Preferred Contact Method', style: context.gType.label),
        const SizedBox(height: 8),
        Row(
          children: _methods
              .map(
                (m) => Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: m == _methods.last ? 0 : 8),
                    child: GruhaSurface(
                      onTap: () {
                        Haptics.selection();
                        setState(() => _method = m);
                      },
                      color: _method == m ? g.primary : g.subtle,
                      borderRadius: GruhaRadius.mdAll,
                      border: Border.all(
                        color: _method == m ? g.primary : g.border,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      alignment: Alignment.center,
                      child: Text(
                        m,
                        style: context.gType.label.copyWith(
                          color: _method == m ? g.onPrimary : g.body,
                        ),
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 16),
        GruhaButton(
          label: 'Confirm Site Visit',
          icon: GruhaIcons.qrCode,
          isLoading: _loading,
          onPressed: _submit,
        ),
      ],
    );
  }
}
