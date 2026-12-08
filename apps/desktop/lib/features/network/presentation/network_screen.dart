import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/components/dl_badge.dart';
import '../../../core/design_system/components/dl_data_table.dart';
import '../../../core/design_system/components/dl_empty_state.dart';
import '../../../core/design_system/components/dl_search_field.dart';
import '../../../core/design_system/components/dl_split_pane.dart';
import '../../../core/layout/workspace_layout.dart';
import '../../../core/providers/network_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens/spacing_tokens.dart';
import '../domain/network_record.dart';
import 'widgets/request_detail_panel.dart';

class NetworkScreen extends ConsumerWidget {
  const NetworkScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;

    final toolbar = Row(
      children: [
        SizedBox(
          width: 240,
          child: DlSearchField(
            hint: 'Search requests…',
            onChanged: (v) =>
                ref.read(networkSearchQueryProvider.notifier).state = v,
          ),
        ),
        const SizedBox(width: SpacingTokens.sm),
        const Spacer(),
        GestureDetector(
          onTap: () {
            ref.read(networkRepositoryProvider).clear();
            ref.read(selectedNetworkRecordIdProvider.notifier).state = null;
          },
          child: Tooltip(
            message: 'Clear all',
            child: Icon(Icons.delete_sweep_outlined,
                size: 16, color: colors.textSecondary),
          ),
        ),
      ],
    );

    return DlWorkspaceLayout(
      title: 'Network',
      description: 'HTTP/S request and response inspection',
      toolbar: toolbar,
      child: const _NetworkSplitPane(),
    );
  }
}

class _NetworkSplitPane extends ConsumerWidget {
  const _NetworkSplitPane();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filtered = ref.watch(filteredNetworkRecordsProvider);
    final selectedId = ref.watch(selectedNetworkRecordIdProvider);
    final selectedRecord = ref.watch(selectedNetworkRecordProvider);

    final records = filtered.value ?? [];

    return DlSplitPane(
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
        rows: records.map((r) => _buildRow(r)).toList(),
        selectedIndex: selectedId != null
            ? records
                .indexWhere((r) => r.requestId == selectedId)
                .let((i) => i == -1 ? null : i)
            : null,
        onRowTap: (i) {
          if (i < records.length) {
            ref.read(selectedNetworkRecordIdProvider.notifier).state =
                records[i].requestId;
          }
        },
        emptyState: const DlEmptyState(
          icon: Icons.network_check_outlined,
          title: 'No requests captured',
          description:
              'Connect a device to begin intercepting network traffic.',
        ),
      ),
      second: selectedRecord != null
          ? RequestDetailPanel(record: selectedRecord)
          : const _NoSelectionPanel(),
    );
  }

  List<Widget> _buildRow(NetworkRecord r) {
    return [
      DlMethodBadge(method: r.method),
      _buildStatusCell(r),
      Text(r.path.isEmpty ? '/' : r.path, overflow: TextOverflow.ellipsis),
      Text(r.durationMs != null ? '${r.durationMs}ms' : '—'),
      Text(
          r.responseBodySize != null ? _formatBytes(r.responseBodySize!) : '—'),
      Text(_formatTime(r.requestTimestamp)),
    ];
  }

  Widget _buildStatusCell(NetworkRecord r) {
    if (r.status == NetworkRecordStatus.pending) {
      return const SizedBox(
        width: 14,
        height: 14,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }
    if (r.status == NetworkRecordStatus.failure && r.statusCode == null) {
      return const DlBadge(label: 'ERR', variant: DlBadgeVariant.danger);
    }
    if (r.statusCode != null) {
      return DlStatusBadge(status: r.statusCode!);
    }
    return const SizedBox.shrink();
  }

  static String _formatTime(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:'
      '${dt.minute.toString().padLeft(2, '0')}:'
      '${dt.second.toString().padLeft(2, '0')}';

  static String _formatBytes(int bytes) {
    if (bytes < 1024) return '${bytes}B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)}KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)}MB';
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

extension<T> on T {
  R let<R>(R Function(T) f) => f(this);
}
