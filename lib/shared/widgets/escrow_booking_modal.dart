import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_colors.dart';
import '../../core/exceptions/app_exceptions.dart';
import '../../core/ui/gruha_ui.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/haptics.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/engagement/data/engagement_service.dart';
import '../extensions/context_extensions.dart';

/// Custom-UI escrow token advance sheet matching web `EscrowBookingModal.tsx`.
class EscrowBookingModal extends ConsumerStatefulWidget {
  final String propertyId;
  final String propertyTitle;

  const EscrowBookingModal({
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
      maxHeightFactor: 0.88,
      builder: (_) => EscrowBookingModal(
        propertyId: propertyId,
        propertyTitle: propertyTitle,
      ),
    );
  }

  @override
  ConsumerState<EscrowBookingModal> createState() => _EscrowBookingModalState();
}

class _EscrowBookingModalState extends ConsumerState<EscrowBookingModal> {
  static const _presets = [10000, 25000, 50000, 100000];
  int _amount = 10000;
  late final TextEditingController _amountC;
  bool _termsAccepted = false;
  bool _loading = false;
  String? _amountError;
  EscrowItem? _result;

  @override
  void initState() {
    super.initState();
    _amountC = TextEditingController(text: '$_amount');
  }

  @override
  void dispose() {
    _amountC.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final authed = ref.read(authNotifierProvider).isAuthenticated;
    if (!authed) {
      Navigator.of(context).pop();
      context.showToast('Sign in to hold an escrow token advance', isError: true);
      context.push('/login');
      return;
    }

    final parsed = int.tryParse(_amountC.text.trim()) ?? 0;
    if (parsed < 1000 || parsed > 500000) {
      setState(() => _amountError = 'Enter an amount between ₹1,000 and ₹5,00,000');
      return;
    }
    setState(() => _amountError = null);

    if (!_termsAccepted) {
      context.showToast('Please accept the Safe-Escrow Terms to proceed',
          isError: true);
      return;
    }

    Haptics.light();
    setState(() {
      _amount = parsed;
      _loading = true;
    });
    try {
      final res = await ref.read(engagementServiceProvider).holdTokenAdvance(
            propertyId: widget.propertyId,
            amount: parsed,
          );
      if (!mounted) return;
      Haptics.success();
      setState(() {
        _loading = false;
        _result = res;
      });
    } catch (e) {
      if (!mounted) return;
      Haptics.warning();
      final msg =
          e is AppException ? e.message : 'Could not hold escrow advance.';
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
    final e = _result!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 8),
        GruhaModalSuccess(
          title: 'Token Advance Locked',
          message:
              '${CurrencyFormatter.formatFull(_amount)} is safely recorded in GruhaSankalp Escrow.',
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: g.subtle,
            borderRadius: GruhaRadius.lgAll,
            border: Border.all(color: g.border),
          ),
          child: Column(
            children: [
              _row('Reference ID', e.id),
              const GruhaDivider(spacing: 8),
              _row('Status', e.status.isEmpty ? 'HELD' : e.status.toUpperCase()),
              const GruhaDivider(spacing: 8),
              _row('Refund Policy', '100% Refundable'),
            ],
          ),
        ),
        const SizedBox(height: 18),
        GruhaButton(
          label: 'Done',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }

  Widget _row(String k, String v) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: context.gType.subtext.copyWith(fontSize: 12)),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              v,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.gType.bodyStrong.copyWith(fontSize: 12.5),
            ),
          ),
        ],
      );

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
                  Text('Escrow Token Advance', style: context.gType.h2),
                  const SizedBox(height: 2),
                  Text(
                    'Reserve ${widget.propertyTitle}',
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
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: g.accentSoft,
            borderRadius: GruhaRadius.lgAll,
            border: Border.all(color: g.accentBorder),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const GruhaIcon(GruhaIcons.lock, size: 17, color: AppColors.gold600),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Your token stays held in escrow until documents and physical verification are completed. 100% refundable prior to agreement signing.',
                  style: context.gType.subtext.copyWith(
                    color: g.body,
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text('Select amount', style: context.gType.label),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 3.1,
          children: _presets.map((p) {
            final active = _amount == p;
            return GruhaSurface(
              onTap: () {
                Haptics.selection();
                setState(() {
                  _amount = p;
                  _amountError = null;
                  _amountC.text = '$p';
                });
              },
              color: active ? g.primary : g.subtle,
              borderRadius: GruhaRadius.mdAll,
              border: Border.all(color: active ? g.primary : g.border),
              alignment: Alignment.center,
              child: Text(
                CurrencyFormatter.formatFull(p),
                style: context.gType.bodyStrong.copyWith(
                  fontSize: 13,
                  color: active ? g.onPrimary : g.heading,
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        GruhaTextField(
          controller: _amountC,
          label: 'Custom amount (₹1,000 – ₹5,00,000)',
          prefixText: '₹',
          keyboardType: TextInputType.number,
          errorText: _amountError,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: (v) => setState(() {
            _amount = int.tryParse(v.trim()) ?? 0;
            _amountError = null;
          }),
        ),
        const SizedBox(height: 10),
        GruhaCheckbox(
          value: _termsAccepted,
          onChanged: (v) => setState(() => _termsAccepted = v),
          label:
              'I agree to the GruhaSankalp Safe-Escrow Terms and refund policy.',
        ),
        const SizedBox(height: 14),
        GruhaButton(
          label:
              'Hold Advance (${CurrencyFormatter.formatFull(_amount > 0 ? _amount : 0)})',
          variant: GruhaButtonVariant.gold,
          icon: GruhaIcons.shieldCheck,
          isLoading: _loading,
          onPressed: _submit,
        ),
      ],
    );
  }
}
