import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/layout/workspace_layout.dart';
import '../../../core/design_system/components/dl_split_pane.dart';
import '../../../core/design_system/components/dl_search_field.dart';
import '../../../core/design_system/components/dl_badge.dart';
import '../../../core/design_system/components/dl_dropdown.dart';
import '../../../core/design_system/components/dl_empty_state.dart';
import '../../../core/demo/demo_data.dart';
import '../../../core/providers/demo_data_provider.dart';
import '../../../core/theme/tokens/color_tokens.dart';
import '../../../core/theme/tokens/spacing_tokens.dart';
import '../../../core/theme/tokens/typography_tokens.dart';
import '../../../core/theme/app_theme.dart';

class LogsScreen extends ConsumerStatefulWidget {
  const LogsScreen({super.key});

  @override
  ConsumerState<LogsScreen> createState() => _LogsScreenState();
}

class _LogsScreenState extends ConsumerState<LogsScreen> {
  String _search = '';
  String? _levelFilter;
  int? _selectedIndex;

  static const _levels = [
    'verbose',
    'debug',
    'info',
    'warning',
    'error',
    'fatal'
  ];

  @override
  Widget build(BuildContext context) {
    final showDemo = ref.watch(showDemoDataProvider);
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;

    final entries = showDemo ? DemoData.logEntries : <Map<String, dynamic>>[];
    final filtered = entries.where((e) {
      final matchSearch = _search.isEmpty ||
          (e['message'] as String)
              .toLowerCase()
              .contains(_search.toLowerCase()) ||
          (e['tag'] as String).toLowerCase().contains(_search.toLowerCase());
      final matchLevel = _levelFilter == null || e['level'] == _levelFilter;
      return matchSearch && matchLevel;
    }).toList();

    final toolbar = Row(
      children: [
        SizedBox(
          width: 240,
          child: DlSearchField(
            hint: 'Search logs…',
            onChanged: (v) => setState(() {
              _search = v;
              _selectedIndex = null;
            }),
          ),
        ),
        const SizedBox(width: SpacingTokens.sm),
        DlDropdown<String>(
          hint: 'All Levels',
          value: _levelFilter,
          items: _levels
              .map((l) => DlDropdownItem(label: l.toUpperCase(), value: l))
              .toList(),
          onChanged: (v) => setState(() => _levelFilter = v),
        ),
        const SizedBox(width: SpacingTokens.sm),
        if (showDemo)
          const DlBadge(label: 'DEMO', variant: DlBadgeVariant.demo),
      ],
    );

    return DlWorkspaceLayout(
      title: 'Logs',
      description: 'Application log stream',
      toolbar: toolbar,
      child: DlSplitPane(
        axis: Axis.vertical,
        initialRatio: 0.65,
        first: filtered.isEmpty
            ? const DlEmptyState(
                icon: Icons.article_outlined,
                title: 'No log entries',
                description: 'Connect a device to stream logs.',
              )
            : ListView.builder(
                itemCount: filtered.length,
                itemBuilder: (context, i) {
                  final e = filtered[i];
                  final isSelected = _selectedIndex == i;
                  return GestureDetector(
                    onTap: () =>
                        setState(() => _selectedIndex = isSelected ? null : i),
                    child: Container(
                      height: SpacingTokens.itemHeight,
                      color: isSelected
                          ? ColorTokens.accentPrimary.withValues(alpha: 0.08)
                          : Colors.transparent,
                      padding: const EdgeInsets.symmetric(
                          horizontal: SpacingTokens.md),
                      child: Row(children: [
                        SizedBox(
                          width: 80,
                          child: Text(
                            e['timestamp'] as String,
                            style: TypographyTokens.bodyMediumMono.copyWith(
                              color: colors.textTertiary,
                            ),
                          ),
                        ),
                        const SizedBox(width: SpacingTokens.sm),
                        SizedBox(
                          width: 70,
                          child: DlBadge(
                            label: (e['level'] as String).toUpperCase(),
                            variant: _levelVariant(e['level'] as String),
                          ),
                        ),
                        const SizedBox(width: SpacingTokens.sm),
                        SizedBox(
                          width: 80,
                          child: Text(
                            e['tag'] as String,
                            style: TypographyTokens.bodySmall.copyWith(
                              color: colors.textSecondary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: SpacingTokens.sm),
                        Expanded(
                          child: Text(
                            e['message'] as String,
                            style: TypographyTokens.bodyMedium.copyWith(
                              color: colors.textPrimary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ]),
                    ),
                  );
                },
              ),
        second: _selectedIndex != null && _selectedIndex! < filtered.length
            ? _LogDetail(entry: filtered[_selectedIndex!])
            : const DlEmptyState(
                icon: Icons.info_outline,
                title: 'Select a log entry',
                description: 'Tap a row to see details.',
                compact: true,
              ),
      ),
    );
  }

  DlBadgeVariant _levelVariant(String level) {
    switch (level) {
      case 'error':
      case 'fatal':
        return DlBadgeVariant.danger;
      case 'warning':
        return DlBadgeVariant.warning;
      case 'info':
        return DlBadgeVariant.info;
      default:
        return DlBadgeVariant.neutral;
    }
  }
}

class _LogDetail extends StatelessWidget {
  const _LogDetail({required this.entry});
  final Map<String, dynamic> entry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return Padding(
      padding: const EdgeInsets.all(SpacingTokens.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Log Detail',
              style: TypographyTokens.titleSmall
                  .copyWith(color: colors.textPrimary)),
          const SizedBox(height: SpacingTokens.md),
          Text(entry['message'] as String,
              style: TypographyTokens.bodyMedium
                  .copyWith(color: colors.textPrimary)),
          const SizedBox(height: SpacingTokens.sm),
          Text('Tag: ${entry['tag']}  •  ${entry['timestamp']}',
              style: TypographyTokens.bodySmall
                  .copyWith(color: colors.textSecondary)),
        ],
      ),
    );
  }
}
