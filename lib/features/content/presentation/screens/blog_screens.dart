import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/ui/gruha_ui.dart';
import '../../data/content_service.dart';

/// Guides & articles directory matching web `/blog`.
class BlogListScreen extends ConsumerWidget {
  const BlogListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = context.gruha;
    final asyncBlogs = ref.watch(blogListProvider);

    return GruhaScaffold(
      topBar: const GruhaTopBar(
        title: 'Guides & Insights',
        subtitle: 'Due diligence checklists & real estate wisdom',
      ),
      body: asyncBlogs.when(
        loading: () => const GruhaLoadingView(message: 'Loading guides…'),
        error: (_, __) => GruhaErrorView(
          message: 'Could not load articles right now.',
          onRetry: () => ref.invalidate(blogListProvider),
        ),
        data: (posts) {
          if (posts.isEmpty) {
            return const GruhaEmptyState(
              icon: GruhaIcons.bookOpen,
              title: 'No guides published yet',
              message: 'Check back soon for legal checklists and market guides.',
            );
          }
          return GruhaPullToRefresh(
            onRefresh: () async {
              ref.invalidate(blogListProvider);
              await ref.read(blogListProvider.future);
            },
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: posts.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) {
                final post = posts[i];
                return GruhaCard(
                  elevated: true,
                  onTap: () => context.push('/blog/${post.slug}'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const GruhaBadge(
                            label: 'Buyer Guide',
                            tone: GruhaBadgeTone.gold,
                            icon: GruhaIcons.bookOpen,
                          ),
                          const Spacer(),
                          if (post.publishedAt != null)
                            Text(
                              DateFormat('dd MMM yyyy').format(post.publishedAt!.toLocal()),
                              style: context.gType.caption,
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(post.title, style: context.gType.h3),
                      const SizedBox(height: 6),
                      Text(
                        post.excerpt,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: context.gType.subtext.copyWith(fontSize: 12.5),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Text(
                            'Read Guide',
                            style: context.gType.label.copyWith(
                              color: g.isDark ? g.accent : g.primary,
                            ),
                          ),
                          const SizedBox(width: 4),
                          GruhaIcon(
                            GruhaIcons.arrowRight,
                            size: 13,
                            color: g.isDark ? g.accent : g.primary,
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

/// Full Markdown guide reader matching web `/blog/[slug]`.
class BlogDetailScreen extends ConsumerWidget {
  final String slug;
  const BlogDetailScreen({super.key, required this.slug});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncPost = ref.watch(blogDetailProvider(slug));

    return GruhaScaffold(
      topBar: const GruhaTopBar(
        title: 'Guide',
        fallbackRoute: '/blog',
      ),
      body: asyncPost.when(
        loading: () => const GruhaLoadingView(message: 'Opening article…'),
        error: (_, __) => GruhaErrorView(
          message: 'Could not load this article.',
          onRetry: () => ref.invalidate(blogDetailProvider(slug)),
        ),
        data: (post) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const GruhaBadge(
                label: 'GruhaSankalp Guide',
                tone: GruhaBadgeTone.gold,
                icon: GruhaIcons.bookOpen,
              ),
              const SizedBox(height: 10),
              Text(post.title, style: context.gType.display.copyWith(fontSize: 24)),
              if (post.publishedAt != null) ...[
                const SizedBox(height: 6),
                Text(
                  'Published ${DateFormat('dd MMMM yyyy').format(post.publishedAt!.toLocal())}',
                  style: context.gType.caption,
                ),
              ],
              const SizedBox(height: 14),
              const GruhaDivider(),
              const SizedBox(height: 14),
              GruhaMarkdown(
                data: post.content,
                onLinkTap: (url) {
                  if (url.startsWith('/')) {
                    context.push(url);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

