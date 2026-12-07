import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/layout/workspace_layout.dart';
import '../../../core/design_system/components/dl_split_pane.dart';
import '../../../core/design_system/components/dl_data_table.dart';
import '../../../core/design_system/components/dl_search_field.dart';
import '../../../core/design_system/components/dl_badge.dart';
import '../../../core/design_system/components/dl_empty_state.dart';
import '../../../core/demo/demo_data.dart';
import '../../../core/providers/demo_data_provider.dart';
import '../../../core/theme/tokens/spacing_tokens.dart';
import '../../../core/theme/app_theme.dart';
import 'widgets/request_detail_panel.dart';

class NetworkScreen extends ConsumerStatefulWidget {
  const NetworkScreen({super.key});

  @override
  ConsumerState<NetworkScreen> createState() => _NetworkScreenState();
}

class _NetworkScreenState extends ConsumerState<NetworkScreen> {
  int? _selectedIndex;
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final showDemo = ref.watch(showDemoDataProvider);
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;

    final allRequests =
        showDemo ? DemoData.networkRequests : <Map<String, dynamic>>[];
    final filtered = allRequests
        .where((r) =>
            _search.isEmpty ||
            (r['path'] as String).toLowerCase().contains(_search.toLowerCase()))
        .toList();

    final toolbar = Row(
      children: [
        SizedBox(
          width: 240,
          child: DlSearchField(
            hint: 'Search requests…',
            onChanged: (v) => setState(() {
              _search = v;
              _selectedIndex = null;
            }),
          ),
        ),
        const SizedBox(width: SpacingTokens.sm),
        if (showDemo)
          const DlBadge(label: 'DEMO DATA', variant: DlBadgeVariant.demo),
        const Spacer(),
        GestureDetector(
          onTap: () => setState(() => _selectedIndex = null),
          child: Icon(Icons.delete_sweep_outlined,
              size: 16, color: colors.textSecondary),
        ),
      ],
    );

    return DlWorkspaceLayout(
      title: 'Network',
      description: 'HTTP/S request and response inspection',
      toolbar: toolbar,
      child: DlSplitPane(
        initialRatio: 0.55,
        first: DlDataTable(
          columns: const [
            DlColumnDef(label: 'Method', flex: 1),
            DlColumnDef(label: 'Status', flex: 1),
            DlColumnDef(label: 'Path', flex: 5),
            DlColumnDef(label: 'Duration', flex: 2, mono: true),
            DlColumnDef(label: 'Size', flex: 2, mono: true),
            DlColumnDef(label: 'Time', flex: 2, mono: true),
          ],
          rows: filtered.map((r) => _requestRow(r)).toList(),
          selectedIndex: _selectedIndex,
          onRowTap: (i) => setState(() => _selectedIndex = i),
          emptyState: const DlEmptyState(
            icon: Icons.network_check_outlined,
            title: 'No requests captured',
            description:
                'Connect a device to begin intercepting network traffic.',
          ),
        ),
        second: _selectedIndex != null && _selectedIndex! < filtered.length
            ? RequestDetailPanel(request: filtered[_selectedIndex!])
            : const _NoSelectionPanel(),
      ),
    );
  }

  List<Widget> _requestRow(Map<String, dynamic> r) {
    return [
      DlMethodBadge(method: r['method'] as String),
      DlStatusBadge(status: r['status'] as int),
      Text(r['path'] as String),
      Text(r['duration'] as String),
      Text(r['size'] as String),
      Text(r['time'] as String),
    ];
  }
}

class _NoSelectionPanel extends StatelessWidget {
  const _NoSelectionPanel();

  @override
  Widget build(BuildContext context) {
    return const DlEmptyState(
      icon: Icons.touch_app_outlined,
      title: 'Select a request',
      description: 'Click a row to inspect its details.',
      compact: false,
    );
  }
}
