import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/exceptions/app_exceptions.dart';
import '../../../../core/ui/gruha_ui.dart';
import '../../../../core/validators/form_validators.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../properties/domain/entities/property_entity.dart';
import '../../../properties/presentation/providers/property_provider.dart';
import '../../data/engagement_service.dart';

/// Lets an owner change the title, price and description of a listing.
class EditListingSheet extends ConsumerWidget {
  final String propertyId;

  const EditListingSheet({super.key, required this.propertyId});

  static Future<void> show(BuildContext context, String propertyId) =>
      showGruhaSheet<void>(
        context,
        maxHeightFactor: 0.9,
        builder: (_) => EditListingSheet(propertyId: propertyId),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(propertyDetailProvider(propertyId)).when(
          loading: () => const SizedBox(
              height: 220, child: GruhaLoadingView(message: 'Loading listing…')),
          error: (_, __) => const SizedBox(
              height: 220,
              child: GruhaErrorView(message: 'Could not load this listing.')),
          data: (p) => _EditForm(property: p),
        );
  }
}

class _EditForm extends ConsumerStatefulWidget {
  final PropertyEntity property;
  const _EditForm({required this.property});

  @override
  ConsumerState<_EditForm> createState() => _EditFormState();
}

class _EditFormState extends ConsumerState<_EditForm> {
  late final _title = TextEditingController(text: widget.property.title);
  late final _price =
      TextEditingController(text: '${widget.property.price.round()}');
  late final _description =
      TextEditingController(text: widget.property.description);
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _price.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final error = FormValidators.validatePropertyTitle(_title.text) ??
        FormValidators.validatePrice(_price.text);
    if (error != null) {
      context.showToast(error, isError: true);
      return;
    }
    setState(() => _busy = true);
    try {
      final id = widget.property.id;
      // Only send what changed: a new title or description needs re-approval.
      final title = _title.text.trim();
      final description = _description.text.trim();
      final price = double.parse(_price.text.replaceAll(',', '').trim());
      await ref.read(propertyRemoteDataSourceProvider).updateProperty(id, {
        if (title != widget.property.title) 'title': title,
        if (description != widget.property.description) 'description': description,
        if (price.round() != widget.property.price.round()) 'price': price,
      });
      ref.invalidate(propertyDetailProvider(id));
      ref.invalidate(sellerPropertiesProvider);
      if (!mounted) return;
      context.showToast('Listing updated', isSuccess: true);
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      context.showToast(
          e is AppException ? e.message : 'Could not save the changes.',
          isError: true);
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
          Text('Edit listing', style: context.gType.h2),
          const SizedBox(height: 14),
          GruhaTextField(label: 'Title', controller: _title, maxLines: 2),
          const SizedBox(height: 12),
          GruhaTextField(
              label: 'Price (₹)',
              controller: _price,
              keyboardType: TextInputType.number),
          const SizedBox(height: 12),
          GruhaTextField(
              label: 'Description',
              controller: _description,
              minLines: 4,
              maxLines: 6),
          if (widget.property.verified) ...[
            const SizedBox(height: 10),
            Text(
              'Changing the title or description sends the listing for approval again.',
              style: context.gType.subtext,
            ),
          ],
          const SizedBox(height: 16),
          GruhaButton(label: 'Save changes', isLoading: _busy, onPressed: _save),
        ],
      ),
    );
  }
}
