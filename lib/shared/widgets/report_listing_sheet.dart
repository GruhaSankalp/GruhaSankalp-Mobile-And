import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/ui/gruha_ui.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/content/data/content_service.dart';
import '../extensions/context_extensions.dart';

/// Sends a problem with a listing to the team as a support ticket.
class ReportListingSheet extends ConsumerStatefulWidget {
  final String propertyId;
  final String title;

  const ReportListingSheet({super.key, required this.propertyId, required this.title});

  static Future<void> show(BuildContext context,
          {required String propertyId, required String title}) =>
      showGruhaSheet<void>(
        context,
        builder: (_) => ReportListingSheet(propertyId: propertyId, title: title),
      );

  @override
  ConsumerState<ReportListingSheet> createState() => _ReportListingSheetState();
}

class _ReportListingSheetState extends ConsumerState<ReportListingSheet> {
  static const _reasons = [
    'Wrong price or details',
    'Already sold or rented',
    'Photos are misleading',
    'Suspected fraud',
    'Duplicate listing',
    'Something else',
  ];

  late final _user = ref.read(authNotifierProvider).user;
  late final _name = TextEditingController(text: _user?.fullName ?? '');
  late final _email = TextEditingController(text: _user?.email ?? '');
  final _details = TextEditingController();
  String _reason = _reasons.first;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _details.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final name = _name.text.trim();
    final email = _email.text.trim();
    if (name.isEmpty || !email.contains('@')) {
      context.showToast('Enter your name and email', isError: true);
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(contentServiceProvider).createSupportTicket(
            name: name,
            email: email,
            subject: 'Listing report: $_reason',
            message:
                'Listing: ${widget.title}\nListing ID: ${widget.propertyId}\n\n${_details.text.trim()}',
          );
      if (!mounted) return;
      context.showToast('Report sent. Our team will check it.', isSuccess: true);
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      context.showToast('Could not send the report. Try again.', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Report this listing', style: context.gType.h2),
          const SizedBox(height: 14),
          GruhaDropdownField<String>(
            label: 'Reason',
            hint: 'Reason',
            value: _reason,
            items: _reasons,
            itemLabel: (r) => r,
            onChanged: (r) => setState(() => _reason = r),
          ),
          if (_user == null || (_user.email ?? '').isEmpty) ...[
            const SizedBox(height: 12),
            GruhaTextField(label: 'Your name', controller: _name),
            const SizedBox(height: 12),
            GruhaTextField(
              label: 'Your email',
              controller: _email,
              keyboardType: TextInputType.emailAddress,
            ),
          ],
          const SizedBox(height: 12),
          GruhaTextField(
            label: 'Details (optional)',
            controller: _details,
            minLines: 3,
            maxLines: 4,
          ),
          const SizedBox(height: 16),
          GruhaButton(label: 'Send report', isLoading: _busy, onPressed: _send),
        ],
      ),
    );
  }
}
