import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/layout/workspace_layout.dart';
import '../../../core/design_system/components/dl_connection_banner.dart';
import '../../../core/design_system/components/dl_empty_state.dart';
import '../../../core/design_system/components/dl_tabs.dart';
import '../../../core/theme/tokens/spacing_tokens.dart';
import '../../../core/theme/tokens/typography_tokens.dart';
import '../../../core/theme/app_theme.dart';

class DatabaseScreen extends ConsumerStatefulWidget {
  const DatabaseScreen({super.key});

  @override
  ConsumerState<DatabaseScreen> createState() => _DatabaseScreenState();
}

class _DatabaseScreenState extends ConsumerState<DatabaseScreen> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return DlWorkspaceLayout(
      title: 'Database',
      description: 'Inspect connected databases and query records',
      child: Row(
        children: [
          _DatabaseSidebar(colors: colors),
          VerticalDivider(width: 1, thickness: 1, color: colors.border),
          Expanded(
            child: Column(
              children: [
                const Padding(
                  padding: EdgeInsets.all(SpacingTokens.lg),
                  child: DlConnectionBanner(
                    message: 'No database connected',
                    detail:
                        'Database inspection requires an active SDK connection. Connect a device to begin.',
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: colors.border)),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: SpacingTokens.md),
                  child: DlTabBar(
                    tabs: const ['Data', 'Schema'],
                    selectedIndex: _tabIndex,
                    onTabSelected: (i) => setState(() => _tabIndex = i),
                  ),
                ),
                const Expanded(
                  child: DlEmptyState(
                    icon: Icons.table_chart_outlined,
                    title: 'No table selected',
                    description:
                        'Select a database and table to browse records.',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DatabaseSidebar extends StatelessWidget {
  const _DatabaseSidebar({required this.colors});
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(SpacingTokens.md),
            child: Text('DATABASES',
                style: TypographyTokens.labelSmall
                    .copyWith(color: colors.textTertiary)),
          ),
          const Divider(height: 1),
          const Expanded(
            child: DlEmptyState(
              icon: Icons.storage_outlined,
              title: 'No databases',
              description: 'Connect a device to inspect databases.',
              compact: true,
            ),
          ),
        ],
      ),
    );
  }
}
