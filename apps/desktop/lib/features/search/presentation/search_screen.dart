import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/components/dl_empty_state.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/providers/storage_provider.dart';
import '../../../core/search/search_query.dart';
import '../../../core/search/search_result.dart';
import '../../../core/search/search_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens/color_tokens.dart';
import '../../../core/theme/tokens/spacing_tokens.dart';
import '../../../core/theme/tokens/typography_tokens.dart';

final _searchTextProvider = StateProvider<String>((ref) => '');
final _searchScopeProvider =
    StateProvider<SearchScope>((ref) => SearchScope.all);

final _searchResultsProvider =
    FutureProvider.autoDispose<List<SearchResult>>((ref) async {
  final text = ref.watch(_searchTextProvider);
  final scope = ref.watch(_searchScopeProvider);
  if (text.trim().isEmpty) return [];

  final db = ref.watch(appDatabaseProvider);
  final service = SearchService(db: db, log: AppLogger.get('SearchService'));
  return service.search(SearchQuery(text: text, scope: scope));
});

class SearchScreen extends ConsumerWidget {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    final text = ref.watch(_searchTextProvider);
    final scope = ref.watch(_searchScopeProvider);
    final results = ref.watch(_searchResultsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SearchHeader(colors: colors, text: text, scope: scope),
        Expanded(
          child: results.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Search error: $e')),
            data: (items) {
              if (text.trim().isEmpty) {
                return const DlEmptyState(
                  icon: Icons.search_outlined,
                  title: 'Search across your session',
                  description:
                      'Find network requests, logs, database queries, and custom events',
                );
              }
              if (items.isEmpty) {
                return DlEmptyState(
                  icon: Icons.search_off_outlined,
                  title: 'No results',
                  description: 'No matches for "$text"',
                );
              }
              return _ResultsList(items: items, colors: colors);
            },
          ),
        ),
      ],
    );
  }
}

class _SearchHeader extends ConsumerWidget {
  const _SearchHeader(
      {required this.colors, required this.text, required this.scope});

  final DevLensColorExtension colors;
  final String text;
  final SearchScope scope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.all(SpacingTokens.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Search',
              style: TypographyTokens.titleMedium
                  .copyWith(color: colors.textPrimary)),
          const SizedBox(height: SpacingTokens.sm),
          TextField(
            autofocus: true,
            decoration: InputDecoration(
              hintText: 'Search network, logs, database, events...',
              prefixIcon: const Icon(Icons.search, size: 18),
              suffixIcon: text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 16),
                      onPressed: () =>
                          ref.read(_searchTextProvider.notifier).state = '',
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: colors.border),
              ),
              filled: true,
              fillColor: colors.surface100,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: SpacingTokens.md,
                vertical: SpacingTokens.sm,
              ),
            ),
            onChanged: (v) => ref.read(_searchTextProvider.notifier).state = v,
          ),
          const SizedBox(height: SpacingTokens.sm),
          _ScopeChips(scope: scope, colors: colors),
        ],
      ),
    );
  }
}

class _ScopeChips extends ConsumerWidget {
  const _ScopeChips({required this.scope, required this.colors});

  final SearchScope scope;
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Wrap(
      spacing: SpacingTokens.xs,
      children: SearchScope.values.map((s) {
        final active = scope == s;
        return FilterChip(
          label: Text(_scopeLabel(s), style: TypographyTokens.labelSmall),
          selected: active,
          onSelected: (_) => ref.read(_searchScopeProvider.notifier).state = s,
          backgroundColor: colors.surface100,
          selectedColor: ColorTokens.accentPrimary.withValues(alpha: 0.1),
          side: BorderSide(
              color: active ? ColorTokens.accentPrimary : colors.border),
          padding: const EdgeInsets.symmetric(horizontal: 4),
        );
      }).toList(),
    );
  }

  String _scopeLabel(SearchScope s) => switch (s) {
        SearchScope.all => 'All',
        SearchScope.network => 'Network',
        SearchScope.logs => 'Logs',
        SearchScope.database => 'Database',
        SearchScope.custom => 'Events',
      };
}

class _ResultsList extends StatelessWidget {
  const _ResultsList({required this.items, required this.colors});

  final List<SearchResult> items;
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: SpacingTokens.lg),
      itemCount: items.length,
      separatorBuilder: (_, __) => Divider(height: 1, color: colors.border),
      itemBuilder: (context, i) => _ResultTile(item: items[i], colors: colors),
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.item, required this.colors});

  final SearchResult item;
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: SpacingTokens.sm),
      child: Row(
        children: [
          _ModuleBadge(module: item.module),
          const SizedBox(width: SpacingTokens.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: TypographyTokens.bodyMedium
                      .copyWith(color: colors.textPrimary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  item.excerpt,
                  style: TypographyTokens.bodySmall
                      .copyWith(color: colors.textSecondary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ModuleBadge extends StatelessWidget {
  const _ModuleBadge({required this.module});

  final String module;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: ColorTokens.accentPrimary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        module,
        style: TypographyTokens.labelSmall
            .copyWith(color: ColorTokens.accentPrimary),
      ),
    );
  }
}
