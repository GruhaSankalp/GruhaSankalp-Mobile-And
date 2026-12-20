import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/exceptions/app_exceptions.dart';
import '../../../../core/ui/gruha_ui.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../properties/presentation/providers/favorites_provider.dart';
import '../../data/ai_remote_datasource.dart';
import '../providers/ai_provider.dart';

class _ChatMessage {
  final bool isUser;
  final String text;
  final List<AiPropertyCard> properties;
  final List<AiRelatedUrl> relatedUrls;
  final bool requiresAuth;
  final String? authUrl;

  const _ChatMessage({
    required this.isUser,
    required this.text,
    this.properties = const [],
    this.relatedUrls = const [],
    this.requiresAuth = false,
    this.authUrl,
  });
}

/// Complete Gruha AI assistant screen matching web `GruhaAI.tsx`:
/// Custom Markdown renderer · Full inline property cards (View / Save / Compare!) ·
/// Related links · `requiresAuth` banner linking `/login` & `/signup` (fixed from web `/register`!) ·
/// Pending prompt auto-send · Clear chat · Busy state · Full dark-mode support!
class GruhaAiScreen extends ConsumerStatefulWidget {
  const GruhaAiScreen({super.key});

  @override
  ConsumerState<GruhaAiScreen> createState() => _GruhaAiScreenState();
}

class _GruhaAiScreenState extends ConsumerState<GruhaAiScreen> {
  final _scrollCtrl = ScrollController();
  final _inputCtrl = TextEditingController();
  bool _thinking = false;

  final List<_ChatMessage> _messages = [
    const _ChatMessage(
      isUser: false,
      text:
          'Hi! I\'m **Gruha AI**, your property clearinghouse assistant.\nAsk me to shortlist homes, compare localities, inspect exclusive deals, or check your saved properties and visits.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _consumePendingPrompt());
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _inputCtrl.dispose();
    super.dispose();
  }

  void _consumePendingPrompt() {
    final pending = ref.read(pendingAiPromptProvider);
    if (pending != null && pending.trim().isNotEmpty) {
      ref.read(pendingAiPromptProvider.notifier).state = null;
      _send(pending);
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  Future<void> _send(String raw) async {
    final query = raw.trim();
    if (query.isEmpty || _thinking) return;
    _inputCtrl.clear();
    setState(() {
      _messages.add(_ChatMessage(isUser: true, text: query));
      _thinking = true;
    });
    _scrollToEnd();

    try {
      final res = await ref.read(aiRemoteDataSourceProvider).ask(query);
      if (!mounted) return;
      setState(() {
        _messages.add(
          _ChatMessage(
            isUser: false,
            text: res.text.isNotEmpty
                ? res.text
                : 'Here is what I found for your query.',
            properties: res.properties,
            relatedUrls: res.relatedUrls,
            requiresAuth: res.requiresAuth,
            authUrl: res.authUrl,
          ),
        );
        _thinking = false;
      });
      _scrollToEnd();
    } catch (e) {
      if (!mounted) return;
      final msg = e is AppException
          ? e.message
          : 'Could not reach Gruha AI right now. Please try again.';
      setState(() {
        _messages.add(_ChatMessage(isUser: false, text: msg));
        _thinking = false;
      });
      _scrollToEnd();
    }
  }

  void _clearChat() {
    setState(() {
      _messages
        ..clear()
        ..add(
          const _ChatMessage(
            isUser: false,
            text:
                'Chat cleared! Ask me anything about verified properties, deals, PG options, or real estate guidance.',
          ),
        );
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String?>(pendingAiPromptProvider, (_, next) {
      if (next != null && next.trim().isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _consumePendingPrompt());
      }
    });

    final g = context.gruha;
    final prompts = ref.watch(quickPromptsProvider).valueOrNull ?? const [];
    final topPad = MediaQuery.paddingOf(context).top;
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final kb = MediaQuery.viewInsetsOf(context).bottom;

    return GruhaScaffold(
      resizeForKeyboard: false,
      body: Column(
        children: [
          Container(
            padding: EdgeInsets.fromLTRB(16, topPad + 10, 16, 12),
            decoration: BoxDecoration(
              color: g.surface,
              border: Border(bottom: BorderSide(color: g.border)),
            ),
            child: Row(
              children: [
                GruhaIconButton(
                  icon: GruhaIcons.arrowLeft,
                  size: 34,
                  iconSize: 17,
                  semanticLabel: 'Back',
                  onPressed: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/home');
                    }
                  },
                ),
                const SizedBox(width: 10),
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.navy950, AppColors.navy800],
                    ),
                    borderRadius: GruhaRadius.lgAll,
                    border: Border.all(
                      color: AppColors.gold500.withValues(alpha: 0.6),
                    ),
                  ),
                  child: const GruhaIcon(
                    GruhaIcons.sparkles,
                    size: 18,
                    color: AppColors.gold400,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text('Gruha AI', style: context.gType.h2),
                          const SizedBox(width: 6),
                          const GruhaBadge(
                            label: 'ASSISTANT',
                            tone: GruhaBadgeTone.gold,
                          ),
                        ],
                      ),
                      Text(
                        'Search homes, compare areas & legal help',
                        style: context.gType.caption,
                      ),
                    ],
                  ),
                ),
                GruhaIconButton(
                  icon: GruhaIcons.trash,
                  size: 34,
                  iconSize: 15,
                  semanticLabel: 'Clear chat',
                  onPressed: _clearChat,
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              controller: _scrollCtrl,
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
              children: [
                for (final m in _messages) _MessageBubble(msg: m),
                if (_thinking)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: GruhaCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const GruhaSpinner(
                              size: 14,
                              color: AppColors.gold500,
                              strokeWidth: 2,
                            ),
                            const SizedBox(width: 8),
                            Text('Thinking…', style: context.gType.subtext),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (_messages.length <= 2 && prompts.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text('Quick Prompts', style: context.gType.label),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: prompts
                        .map(
                          (q) => GruhaChip(
                            label: q,
                            icon: GruhaIcons.sparkles,
                            onTap: _thinking ? null : () => _send(q),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(
              14,
              10,
              14,
              kb > 0 ? kb + 10 : (bottomPad > 0 ? bottomPad + 10 : 14),
            ),
            decoration: BoxDecoration(
              color: g.surface,
              border: Border(top: BorderSide(color: g.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GruhaTextField(
                    controller: _inputCtrl,
                    hint: 'Ask about 2BHKs, deals, stamp duty…',
                    textInputAction: TextInputAction.send,
                    enabled: !_thinking,
                    onSubmitted: _send,
                  ),
                ),
                const SizedBox(width: 8),
                GruhaIconButton(
                  icon: GruhaIcons.send,
                  circle: true,
                  size: 44,
                  iconSize: 18,
                  backgroundColor: _thinking ? g.subtle : AppColors.gold500,
                  color: _thinking ? g.muted : AppColors.navy950,
                  border: Border.all(
                    color: _thinking ? g.border : AppColors.gold500,
                  ),
                  onPressed: _thinking ? null : () => _send(_inputCtrl.text),
                  semanticLabel: 'Send message',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends ConsumerWidget {
  final _ChatMessage msg;
  const _MessageBubble({required this.msg});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = context.gruha;

    if (msg.isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10, left: 48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: g.isDark ? AppColors.gold500 : AppColors.navy950,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(GruhaRadius.xl),
              topRight: Radius.circular(GruhaRadius.xl),
              bottomLeft: Radius.circular(GruhaRadius.xl),
              bottomRight: Radius.circular(GruhaRadius.xs),
            ),
          ),
          child: Text(
            msg.text,
            style: context.gType.body.copyWith(
              color: g.isDark ? AppColors.navy950 : const Color(0xFFFFFFFF),
              fontSize: 13.5,
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12, right: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GruhaCard(
            padding: const EdgeInsets.all(13),
            child: GruhaMarkdown(
              data: msg.text,
              onLinkTap: (url) {
                if (url.startsWith('/')) {
                  context.push(url);
                }
              },
            ),
          ),
          if (msg.requiresAuth) ...[
            const SizedBox(height: 8),
            GruhaCard(
              color: g.accentSoft,
              border: Border.all(color: g.accentBorder),
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Sign in required to view personal data', style: context.gType.label),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: GruhaButton(
                          label: 'Sign In',
                          size: GruhaButtonSize.sm,
                          onPressed: () => context.push(
                            (msg.authUrl?.startsWith('/') ?? false)
                                ? msg.authUrl!
                                : '/login',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: GruhaButton(
                          label: 'Sign Up',
                          variant: GruhaButtonVariant.gold,
                          size: GruhaButtonSize.sm,
                          onPressed: () => context.push('/signup'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          if (msg.properties.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (final p in msg.properties) ...[
              _AiPropTile(card: p),
              const SizedBox(height: 8),
            ],
          ],
          if (msg.relatedUrls.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: msg.relatedUrls.map((u) {
                return GruhaChip(
                  label: u.title,
                  icon: GruhaIcons.externalLink,
                  onTap: () {
                    if (u.url.startsWith('/property/')) {
                      context.push('/properties/${u.url.split('/').last}');
                    } else if (u.url.startsWith('/')) {
                      context.push(u.url);
                    }
                  },
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _AiPropTile extends ConsumerWidget {
  final AiPropertyCard card;
  const _AiPropTile({required this.card});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = context.gruha;
    final saved = ref.watch(favoritesProvider.select((s) => s.contains(card.id)));
    final comparing = ref.watch(compareSetProvider.select((s) => s.contains(card.id)));

    return GruhaCard(
      padding: const EdgeInsets.all(10),
      onTap: () => context.push('/properties/${card.id}'),
      child: Column(
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: GruhaRadius.mdAll,
                child: SizedBox(
                  width: 68,
                  height: 62,
                  child: (card.imageUrl?.isNotEmpty ?? false)
                      ? CachedNetworkImage(
                          imageUrl: card.imageUrl!,
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) => ColoredBox(
                            color: g.subtle,
                            child: Center(
                              child: GruhaIcon(GruhaIcons.home, size: 18, color: g.muted),
                            ),
                          ),
                        )
                      : ColoredBox(
                          color: g.subtle,
                          child: Center(
                            child: GruhaIcon(GruhaIcons.home, size: 18, color: g.muted),
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            card.priceFormatted ??
                                CurrencyFormatter.formatCompact(card.price),
                            style: context.gType.h3.copyWith(
                              color: g.isDark ? AppColors.gold400 : AppColors.navy950,
                            ),
                          ),
                        ),
                        if (card.isDeal)
                          const GruhaBadge(
                            label: 'DEAL',
                            tone: GruhaBadgeTone.gold,
                            solid: true,
                          ),
                      ],
                    ),
                    Text(
                      card.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.gType.label,
                    ),
                    Text(
                      [
                        if (card.bedrooms != null && card.bedrooms! > 0)
                          '${card.bedrooms} BHK',
                        if (card.area != null && card.area! > 0)
                          '${card.area!.round()} sq.ft',
                        if (card.locality.isNotEmpty) card.locality,
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.gType.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: GruhaButton(
                  label: 'View',
                  size: GruhaButtonSize.sm,
                  onPressed: () => context.push('/properties/${card.id}'),
                ),
              ),
              const SizedBox(width: 6),
              GruhaIconButton(
                icon: saved ? GruhaIcons.heartFilled : GruhaIcons.heart,
                size: 34,
                iconSize: 15,
                color: saved ? AppColors.rose600 : g.heading,
                onPressed: () async {
                  final ok = await ref.read(favoritesProvider.notifier).toggle(card.id);
                  if (!ok && context.mounted) {
                    context.showToast('Could not sync favorite', isError: true);
                  }
                },
              ),
              const SizedBox(width: 6),
              GruhaIconButton(
                icon: GruhaIcons.scale,
                size: 34,
                iconSize: 15,
                color: comparing ? AppColors.gold600 : g.heading,
                onPressed: () => ref.read(compareSetProvider.notifier).toggle(card.id),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
