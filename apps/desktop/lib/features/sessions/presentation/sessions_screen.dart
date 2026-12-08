import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/layout/workspace_layout.dart';
import '../../../core/design_system/components/dl_split_pane.dart';
import '../../../core/design_system/components/dl_data_table.dart';
import '../../../core/design_system/components/dl_badge.dart';
import '../../../core/design_system/components/dl_empty_state.dart';
import '../../../core/demo/demo_data.dart';
import '../../../core/providers/demo_data_provider.dart';
import '../../../core/theme/tokens/spacing_tokens.dart';
import '../../../core/theme/tokens/typography_tokens.dart';
import '../../../core/theme/app_theme.dart';

class SessionsScreen extends ConsumerStatefulWidget {
  const SessionsScreen({super.key});

  @override
  ConsumerState<SessionsScreen> createState() => _SessionsScreenState();
}

class _SessionsScreenState extends ConsumerState<SessionsScreen> {
  int? _selectedIndex;

  @override
  Widget build(BuildContext context) {
    final showDemo = ref.watch(showDemoDataProvider);
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;

    final sessions = showDemo ? DemoData.sessions : <Map<String, dynamic>>[];

    return DlWorkspaceLayout(
      title: 'Sessions',
      description: 'Past and active debugging sessions',
      child: DlSplitPane(
        initialRatio: 0.6,
        first: Column(
          children: [
            if (showDemo)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    SpacingTokens.md, SpacingTokens.sm, SpacingTokens.md, 0),
                child: Row(children: const [
                  DlBadge(label: 'DEMO', variant: DlBadgeVariant.demo)
                ]),
              ),
            Expanded(
              child: DlDataTable(
                columns: const [
                  DlColumnDef(label: 'App', flex: 2),
                  DlColumnDef(label: 'Platform', flex: 2),
                  DlColumnDef(label: 'Device', flex: 3),
                  DlColumnDef(label: 'Start', flex: 2, mono: true),
                  DlColumnDef(label: 'Duration', flex: 2, mono: true),
                  DlColumnDef(label: 'Events', flex: 1, mono: true),
                  DlColumnDef(label: 'Status', flex: 1),
                ],
                rows: sessions.map((s) => _sessionRow(s, colors)).toList(),
                selectedIndex: _selectedIndex,
                onRowTap: (i) => setState(
                    () => _selectedIndex = i == _selectedIndex ? null : i),
                emptyState: const DlEmptyState(
                  icon: Icons.folder_open_outlined,
                  title: 'No sessions',
                  description:
                      'Sessions are recorded when a device is connected.',
                ),
              ),
            ),
          ],
        ),
        second: _selectedIndex != null && _selectedIndex! < sessions.length
            ? _SessionDetail(session: sessions[_selectedIndex!], colors: colors)
            : const DlEmptyState(
                icon: Icons.info_outline,
                title: 'Select a session',
                description: 'Click a row to view session details.',
              ),
      ),
    );
  }

  List<Widget> _sessionRow(
      Map<String, dynamic> s, DevLensColorExtension colors) {
    final statusVariant = s['status'] == 'active'
        ? DlBadgeVariant.success
        : DlBadgeVariant.neutral;
    return [
      Text(s['app'] as String),
      Text((s['platform'] as String).toUpperCase(),
          style: TypographyTokens.labelSmall
              .copyWith(color: colors.textSecondary)),
      Text(s['device'] as String),
      Text(s['start'] as String),
      Text(s['duration'] as String),
      Text(s['events'].toString()),
      DlBadge(
          label: (s['status'] as String).toUpperCase(), variant: statusVariant),
    ];
  }
}

class _SessionDetail extends StatelessWidget {
  const _SessionDetail({required this.session, required this.colors});
  final Map<String, dynamic> session;
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(SpacingTokens.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Session Details',
              style: TypographyTokens.titleSmall
                  .copyWith(color: colors.textPrimary)),
          const SizedBox(height: SpacingTokens.lg),
          _DetailRow(
              label: 'Application',
              value: session['app'] as String,
              colors: colors),
          _DetailRow(
              label: 'Platform',
              value: session['platform'] as String,
              colors: colors),
          _DetailRow(
              label: 'Device',
              value: session['device'] as String,
              colors: colors),
          _DetailRow(
              label: 'Start',
              value: session['start'] as String,
              colors: colors),
          _DetailRow(
              label: 'Duration',
              value: session['duration'] as String,
              colors: colors),
          _DetailRow(
              label: 'Events',
              value: session['events'].toString(),
              colors: colors),
          _DetailRow(
              label: 'Status',
              value: (session['status'] as String).toUpperCase(),
              colors: colors),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(
      {required this.label, required this.value, required this.colors});
  final String label;
  final String value;
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: SpacingTokens.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(label,
                style: TypographyTokens.bodySmall
                    .copyWith(color: colors.textTertiary)),
          ),
          Expanded(
            child: Text(value,
                style: TypographyTokens.bodyMedium
                    .copyWith(color: colors.textPrimary)),
          ),
        ],
      ),
    );
  }
}
