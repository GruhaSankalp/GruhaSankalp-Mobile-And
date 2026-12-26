import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/exceptions/app_exceptions.dart';
import '../../../../core/ui/gruha_ui.dart';
import '../../../../core/utils/text_cleaner.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../content/data/content_service.dart';
import '../../../properties/presentation/providers/property_provider.dart';
import '../../data/engagement_service.dart';

/// Lead pipeline for owners, agents and builders, matching web `/agent`.
class AgentLeadsScreen extends ConsumerStatefulWidget {
  const AgentLeadsScreen({super.key});

  @override
  ConsumerState<AgentLeadsScreen> createState() => _AgentLeadsScreenState();
}

class _AgentLeadsScreenState extends ConsumerState<AgentLeadsScreen> {
  String _stageFilter = '';
  bool _loading = true;
  String? _error;
  AgentLeadsData? _data;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Same rules as the server: no return to New, and a closed lead has to be
  /// reopened first.
  static bool _canMove(String from, String to) {
    if (from == to) return true;
    if (to == 'New') return false;
    return !const {'Converted', 'Lost'}.contains(from) ||
        const {'Contacted', 'Negotiation'}.contains(to);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ref
          .read(contentServiceProvider)
          .getAgentLeads(stageId: _stageFilter.isEmpty ? null : _stageFilter);
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is AppException ? e.message : 'Could not load leads.';
        _loading = false;
      });
    }
  }

  Future<void> _updateStage(AgentLeadItem lead, String stageId) async {
    try {
      final updatedName = await ref
          .read(engagementServiceProvider)
          .setLeadStage(lead.id, stageId);
      if (!mounted) return;
      context.showToast(
        'Stage updated to ${updatedName.isNotEmpty ? updatedName : "selected stage"}',
        isSuccess: true,
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      context.showToast(
        e is AppException ? e.message : 'Failed to update lead stage.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authNotifierProvider).user;
    if (user == null || !user.isLister) {
      return GruhaScaffold(
        topBar: const GruhaTopBar(title: 'Lead Pipeline'),
        body: GruhaEmptyState(
          icon: GruhaIcons.users,
          title: 'For owners, agents and builders',
          message:
              'Leads come from your own listings. Change your role in Profile to list a property.',
          actionLabel: user == null ? 'Sign In' : 'Open Profile',
          onAction: () => context.push(user == null ? '/login' : '/profile'),
        ),
      );
    }

    final stagesMap =
        ref.watch(lookupMapsProvider).valueOrNull?.leadStages ?? const {};
    final stageEntries = stagesMap.entries.toList();

    return GruhaScaffold(
      topBar: const GruhaTopBar(
        title: 'Lead Pipeline',
        subtitle: 'Manage active buyer enquiries & conversion stages',
      ),
      body: _loading
          ? const GruhaLoadingView(message: 'Loading pipeline…')
          : _error != null
              ? GruhaErrorView(message: _error!, onRetry: _load)
              : GruhaPullToRefresh(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (_data != null)
                        Row(
                          children: [
                            Expanded(
                                child: _StatBox(
                                    label: 'Active',
                                    value: '${_data!.activeLeads}')),
                            const SizedBox(width: 8),
                            Expanded(
                                child: _StatBox(
                                    label: 'Negotiating',
                                    value: '${_data!.negotiating}')),
                            const SizedBox(width: 8),
                            Expanded(
                                child: _StatBox(
                                    label: 'Closed',
                                    value: '${_data!.closed}')),
                          ],
                        ),
                      if (stageEntries.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 40,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: [
                              GruhaChip(
                                label: 'All Stages',
                                selected: _stageFilter.isEmpty,
                                onTap: () {
                                  setState(() => _stageFilter = '');
                                  _load();
                                },
                              ),
                              for (final e in stageEntries) ...[
                                const SizedBox(width: 8),
                                GruhaChip(
                                  label: TextCleaner.words(e.value),
                                  selected: _stageFilter == e.key,
                                  onTap: () {
                                    setState(() => _stageFilter = e.key);
                                    _load();
                                  },
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      if (_data == null || _data!.leads.isEmpty)
                        const GruhaEmptyState(
                          icon: GruhaIcons.users,
                          title: 'No leads in this stage',
                          message:
                              'New buyer enquiries will populate your pipeline here.',
                        )
                      else
                        for (final lead in _data!.leads) ...[
                          GruhaCard(
                            elevated: true,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(lead.name,
                                          style: context.gType.h3),
                                    ),
                                    GruhaBadge(
                                      label: lead.stageName == 'New'
                                          ? 'New Lead'
                                          : lead.stageName == 'Converted'
                                              ? 'Closed Deal'
                                              : TextCleaner.words(
                                                  lead.stageName),
                                      tone: lead.stageName == 'Converted'
                                          ? GruhaBadgeTone.emerald
                                          : lead.stageName == 'Lost'
                                              ? GruhaBadgeTone.danger
                                              : GruhaBadgeTone.gold,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(lead.propertyTitle,
                                    style: context.gType.subtext),
                                if (lead.message.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(lead.message,
                                      style: context.gType.body
                                          .copyWith(fontSize: 13)),
                                ],
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: GruhaButton(
                                        label: lead.phone.isNotEmpty
                                            ? lead.phone
                                            : 'Copy Email',
                                        variant: GruhaButtonVariant.outline,
                                        size: GruhaButtonSize.sm,
                                        icon: GruhaIcons.phone,
                                        onPressed: () {
                                          final val = lead.phone.isNotEmpty
                                              ? lead.phone
                                              : lead.email;
                                          Clipboard.setData(
                                              ClipboardData(text: val));
                                          context.showToast('Copied $val',
                                              isSuccess: true);
                                        },
                                      ),
                                    ),
                                    if (stageEntries.isNotEmpty) ...[
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: GruhaDropdownField<String>(
                                          hint: 'Move Stage',
                                          value: stagesMap.containsKey(
                                                  lead.stageId.toLowerCase())
                                              ? lead.stageId.toLowerCase()
                                              : null,
                                          items: stageEntries
                                              .where((e) => _canMove(
                                                  lead.stageName, e.value))
                                              .map((e) => e.key)
                                              .toList(),
                                          itemLabel: (id) =>
                                              TextCleaner.words(
                                                  stagesMap[id] ?? id),
                                          onChanged: (nextId) =>
                                              _updateStage(lead, nextId),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                    ],
                  ),
                ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  const _StatBox({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return GruhaCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: Column(
        children: [
          Text(
            value,
            style: context.gType.h1.copyWith(color: AppColors.steel),
          ),
          Text(label, style: context.gType.caption),
        ],
      ),
    );
  }
}

