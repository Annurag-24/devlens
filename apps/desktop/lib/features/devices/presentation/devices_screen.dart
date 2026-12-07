import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/layout/workspace_layout.dart';
import '../../../core/design_system/components/dl_data_table.dart';
import '../../../core/design_system/components/dl_search_field.dart';
import '../../../core/design_system/components/dl_status_dot.dart';
import '../../../core/design_system/components/dl_badge.dart';
import '../../../core/design_system/components/dl_empty_state.dart';
import '../../../core/demo/demo_data.dart';
import '../../../core/providers/demo_data_provider.dart';
import '../../../core/theme/tokens/spacing_tokens.dart';
import '../../../core/theme/tokens/typography_tokens.dart';
import '../../../core/theme/app_theme.dart';

class DevicesScreen extends ConsumerStatefulWidget {
  const DevicesScreen({super.key});

  @override
  ConsumerState<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends ConsumerState<DevicesScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final showDemo = ref.watch(showDemoDataProvider);
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;

    final rows = showDemo
        ? DemoData.devices
            .where((d) =>
                _search.isEmpty ||
                d['name']!.toLowerCase().contains(_search.toLowerCase()))
            .map((d) => _deviceRow(context, d, colors))
            .toList()
        : <List<Widget>>[];

    final toolbar = Row(
      children: [
        SizedBox(
          width: 240,
          child: DlSearchField(
            hint: 'Search devices…',
            onChanged: (v) => setState(() => _search = v),
          ),
        ),
        if (showDemo) ...[
          const SizedBox(width: SpacingTokens.sm),
          const DlBadge(label: 'DEMO', variant: DlBadgeVariant.demo),
        ],
      ],
    );

    return DlWorkspaceLayout(
      title: 'Devices',
      description: 'Connected and recently seen devices',
      toolbar: toolbar,
      child: DlDataTable(
        columns: const [
          DlColumnDef(label: 'Platform', flex: 2),
          DlColumnDef(label: 'Device', flex: 3),
          DlColumnDef(label: 'OS', flex: 2),
          DlColumnDef(label: 'App', flex: 3),
          DlColumnDef(label: 'Status', flex: 2),
          DlColumnDef(label: 'Last Seen', flex: 2),
        ],
        rows: rows,
        emptyState: const DlEmptyState(
          icon: Icons.devices,
          title: 'No devices',
          description: 'Connect a device via SDK to see it appear here.',
        ),
      ),
    );
  }

  List<Widget> _deviceRow(BuildContext context, Map<String, String> d,
      DevLensColorExtension colors) {
    final status = d['status'] == 'connected'
        ? DlConnectionStatus.connected
        : DlConnectionStatus.disconnected;

    return [
      Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(_platformIcon(d['platform']!),
            size: 14, color: _platformColor(d['platform']!)),
        const SizedBox(width: 6),
        Text(d['platform']!.toUpperCase(),
            style: TypographyTokens.labelSmall
                .copyWith(color: colors.textSecondary)),
      ]),
      Text(d['name']!),
      Text(d['os']!),
      Text(d['app']!),
      DlStatusDot(status: status, showLabel: true),
      Text(d['lastSeen']!,
          style: TypographyTokens.bodyMedium
              .copyWith(color: colors.textSecondary)),
    ];
  }

  IconData _platformIcon(String p) {
    switch (p) {
      case 'flutter':
        return Icons.flutter_dash;
      case 'ios':
        return Icons.phone_iphone;
      default:
        return Icons.android;
    }
  }

  Color _platformColor(String p) {
    switch (p) {
      case 'flutter':
        return const Color(0xFF54C5F8);
      case 'ios':
        return const Color(0xFF999999);
      default:
        return const Color(0xFF3DDC84);
    }
  }
}
