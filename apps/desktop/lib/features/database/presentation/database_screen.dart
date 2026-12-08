import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/components/dl_badge.dart';
import '../../../core/design_system/components/dl_data_table.dart';
import '../../../core/design_system/components/dl_empty_state.dart';
import '../../../core/design_system/components/dl_search_field.dart';
import '../../../core/design_system/components/dl_split_pane.dart';
import '../../../core/design_system/components/dl_tabs.dart';
import '../../../core/layout/workspace_layout.dart';
import '../../../core/providers/storage_provider.dart';
import '../../../core/providers/transport_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens/spacing_tokens.dart';
import '../../../core/theme/tokens/typography_tokens.dart';
import '../domain/database_connection_record.dart';
import '../domain/database_query_record.dart';

final _dbSessionProvider = StateProvider<String?>((ref) => null);
final _selectedQueryIdProvider = StateProvider<String?>((ref) => null);
final _dbSearchQueryProvider = StateProvider<String>((ref) => '');
final _selectedDatabaseIdProvider = StateProvider<String?>((ref) => null);

class DatabaseScreen extends ConsumerWidget {
  const DatabaseScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeSessions = ref.watch(activeSessionsProvider);
    final sessions = activeSessions.whenOrNull(data: (s) => s) ?? [];

    if (sessions.isNotEmpty) {
      final current = ref.read(_dbSessionProvider);
      if (current == null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          ref.read(_dbSessionProvider.notifier).state =
              sessions.first.sessionId;
        });
      }
    }

    final sessionId = ref.watch(_dbSessionProvider);

    return DlWorkspaceLayout(
      title: 'Database',
      description: 'SQLite query monitoring and schema browser',
      toolbar: sessionId != null
          ? Row(
              children: [
                SizedBox(
                  width: 240,
                  child: DlSearchField(
                    hint: 'Search SQL, tables…',
                    onChanged: (v) =>
                        ref.read(_dbSearchQueryProvider.notifier).state = v,
                  ),
                ),
              ],
            )
          : null,
      child: sessionId == null
          ? const DlEmptyState(
              icon: Icons.storage_outlined,
              title: 'No active session',
              description:
                  'Connect a device with the DevLens SDK to inspect databases.',
            )
          : _DatabaseLayout(sessionId: sessionId),
    );
  }
}

class _DatabaseLayout extends ConsumerWidget {
  const _DatabaseLayout({required this.sessionId});
  final String sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    final connections =
        ref.watch(databaseConnectionsProvider(sessionId)).value ?? [];
    final selectedDbId = ref.watch(_selectedDatabaseIdProvider);

    if (connections.isNotEmpty && selectedDbId == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(_selectedDatabaseIdProvider.notifier).state =
            connections.first.databaseId;
      });
    }

    return Row(
      children: [
        _DatabaseSidebar(
          sessionId: sessionId,
          connections: connections,
          selectedDbId: selectedDbId,
          colors: colors,
        ),
        VerticalDivider(width: 1, thickness: 1, color: colors.border),
        Expanded(
          child: selectedDbId == null
              ? const DlEmptyState(
                  icon: Icons.table_chart_outlined,
                  title: 'No database selected',
                  description: 'Select a database to inspect.',
                )
              : _DatabaseDetail(sessionId: sessionId, databaseId: selectedDbId),
        ),
      ],
    );
  }
}

class _DatabaseSidebar extends ConsumerWidget {
  const _DatabaseSidebar({
    required this.sessionId,
    required this.connections,
    required this.selectedDbId,
    required this.colors,
  });

  final String sessionId;
  final List<DatabaseConnectionRecord> connections;
  final String? selectedDbId;
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      width: 200,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(SpacingTokens.md,
                SpacingTokens.md, SpacingTokens.md, SpacingTokens.sm),
            child: Text('DATABASES',
                style: TypographyTokens.labelSmall
                    .copyWith(color: colors.textTertiary)),
          ),
          if (connections.isEmpty)
            const Padding(
              padding: EdgeInsets.all(SpacingTokens.md),
              child: DlEmptyState(
                icon: Icons.storage_outlined,
                title: 'No databases',
                description: 'Connect a device to inspect databases.',
                compact: true,
              ),
            )
          else
            Expanded(
              child: ListView.builder(
                itemCount: connections.length,
                itemBuilder: (context, i) {
                  final conn = connections[i];
                  final isSelected = conn.databaseId == selectedDbId;
                  return GestureDetector(
                    onTap: () {
                      ref.read(_selectedDatabaseIdProvider.notifier).state =
                          conn.databaseId;
                    },
                    child: Container(
                      color: isSelected
                          ? colors.surface100.withValues(alpha: 0.5)
                          : Colors.transparent,
                      padding: const EdgeInsets.symmetric(
                        horizontal: SpacingTokens.md,
                        vertical: SpacingTokens.sm,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            conn.status == 'connected'
                                ? Icons.circle
                                : Icons.circle_outlined,
                            size: 8,
                            color: conn.status == 'connected'
                                ? Colors.green
                                : colors.textTertiary,
                          ),
                          const SizedBox(width: SpacingTokens.xs),
                          Expanded(
                            child: Text(
                              conn.databaseName,
                              style: TypographyTokens.bodySmall.copyWith(
                                color: isSelected
                                    ? colors.textPrimary
                                    : colors.textSecondary,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _DatabaseDetail extends ConsumerStatefulWidget {
  const _DatabaseDetail({required this.sessionId, required this.databaseId});

  final String sessionId;
  final String databaseId;

  @override
  ConsumerState<_DatabaseDetail> createState() => _DatabaseDetailState();
}

class _DatabaseDetailState extends ConsumerState<_DatabaseDetail> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;

    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: colors.border)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: SpacingTokens.md),
          child: DlTabBar(
            tabs: const ['Overview', 'Schema', 'Query History', 'Slow Queries'],
            selectedIndex: _tabIndex,
            onTabSelected: (i) => setState(() => _tabIndex = i),
          ),
        ),
        Expanded(
          child: switch (_tabIndex) {
            0 => _OverviewTab(
                sessionId: widget.sessionId, databaseId: widget.databaseId),
            1 => _SchemaTab(
                sessionId: widget.sessionId, databaseId: widget.databaseId),
            2 => _QueryHistoryTab(
                sessionId: widget.sessionId, databaseId: widget.databaseId),
            3 => _SlowQueriesTab(
                sessionId: widget.sessionId, databaseId: widget.databaseId),
            _ => const SizedBox.shrink(),
          },
        ),
      ],
    );
  }
}

class _OverviewTab extends ConsumerWidget {
  const _OverviewTab({required this.sessionId, required this.databaseId});

  final String sessionId;
  final String databaseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    final queries = ref.watch(databaseQueriesProvider(sessionId)).value ?? [];
    final filtered = queries.where((q) => q.databaseId == databaseId).toList();
    final slow =
        filtered.where((q) => q.slowQueryLevel != SlowQueryLevel.normal).length;
    final errors =
        filtered.where((q) => q.status == DatabaseQueryStatus.error).length;
    final avgMs = filtered.isEmpty
        ? 0
        : (filtered.fold(0, (sum, q) => sum + q.durationMs) ~/ filtered.length);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(SpacingTokens.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Overview',
              style: TypographyTokens.titleLarge
                  .copyWith(color: colors.textPrimary)),
          const SizedBox(height: SpacingTokens.lg),
          Wrap(
            spacing: SpacingTokens.md,
            runSpacing: SpacingTokens.md,
            children: [
              _StatCard(label: 'Total Queries', value: '${filtered.length}'),
              _StatCard(label: 'Slow Queries', value: '$slow'),
              _StatCard(label: 'Errors', value: '$errors'),
              _StatCard(label: 'Avg Duration', value: '${avgMs}ms'),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return Container(
      width: 150,
      padding: const EdgeInsets.all(SpacingTokens.md),
      decoration: BoxDecoration(
        color: colors.surface100,
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value,
              style: TypographyTokens.titleLarge
                  .copyWith(color: colors.textPrimary)),
          const SizedBox(height: SpacingTokens.xs),
          Text(label,
              style: TypographyTokens.bodySmall
                  .copyWith(color: colors.textSecondary)),
        ],
      ),
    );
  }
}

class _SchemaTab extends ConsumerWidget {
  const _SchemaTab({required this.sessionId, required this.databaseId});

  final String sessionId;
  final String databaseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schemaFuture = ref.watch(
      _latestSchemaProvider((sessionId: sessionId, databaseId: databaseId)),
    );

    return schemaFuture.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => DlEmptyState(
        icon: Icons.error_outline,
        title: 'Error loading schema',
        description: e.toString(),
      ),
      data: (schema) => schema == null
          ? const DlEmptyState(
              icon: Icons.schema_outlined,
              title: 'No schema captured',
              description: 'Schema is captured on database open.',
            )
          : _SchemaView(schema: schema),
    );
  }
}

final _latestSchemaProvider = FutureProvider.family<DatabaseSchemaEvent?,
    ({String sessionId, String databaseId})>((ref, params) {
  return ref
      .watch(databaseInspectorRepositoryProvider)
      .getLatestSchema(params.sessionId, params.databaseId);
});

class _SchemaView extends StatefulWidget {
  const _SchemaView({required this.schema});

  final DatabaseSchemaEvent schema;

  @override
  State<_SchemaView> createState() => _SchemaViewState();
}

class _SchemaViewState extends State<_SchemaView> {
  int? _selectedTableIndex;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    final tables = widget.schema.tables;

    return DlSplitPane(
      initialRatio: 0.3,
      first: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(SpacingTokens.md,
                SpacingTokens.md, SpacingTokens.md, SpacingTokens.sm),
            child: Text('TABLES',
                style: TypographyTokens.labelSmall
                    .copyWith(color: colors.textTertiary)),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: tables.length,
              itemBuilder: (context, i) {
                final t = tables[i];
                final isSelected = _selectedTableIndex == i;
                return GestureDetector(
                  onTap: () => setState(() => _selectedTableIndex = i),
                  child: Container(
                    color: isSelected
                        ? colors.surface100.withValues(alpha: 0.5)
                        : Colors.transparent,
                    padding: const EdgeInsets.symmetric(
                        horizontal: SpacingTokens.md,
                        vertical: SpacingTokens.sm),
                    child: Text(t.name,
                        style: TypographyTokens.bodySmall.copyWith(
                            color: isSelected
                                ? colors.textPrimary
                                : colors.textSecondary)),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      second: _selectedTableIndex == null
          ? const DlEmptyState(
              icon: Icons.table_rows_outlined,
              title: 'Select a table',
              description: 'View column and index definitions.',
            )
          : _TableSchemaDetail(table: tables[_selectedTableIndex!]),
    );
  }
}

class _TableSchemaDetail extends StatelessWidget {
  const _TableSchemaDetail({required this.table});

  final DatabaseTableSchema table;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(SpacingTokens.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(table.name,
              style: TypographyTokens.titleMedium
                  .copyWith(color: colors.textPrimary)),
          const SizedBox(height: SpacingTokens.md),
          Text('COLUMNS',
              style: TypographyTokens.labelSmall
                  .copyWith(color: colors.textTertiary)),
          const SizedBox(height: SpacingTokens.sm),
          DlDataTable(
            columns: const [
              DlColumnDef(label: 'Name', flex: 3),
              DlColumnDef(label: 'Type', flex: 2),
              DlColumnDef(label: 'Nullable', flex: 1),
              DlColumnDef(label: 'PK', flex: 1),
            ],
            rows: table.columns
                .map((c) => [
                      Text(c.name),
                      Text(c.declaredType),
                      Text(c.isNullable ? 'YES' : 'NO'),
                      c.isPrimaryKey
                          ? const DlBadge(
                              label: 'PK', variant: DlBadgeVariant.info)
                          : const SizedBox.shrink(),
                    ])
                .toList(),
          ),
          if (table.indexes.isNotEmpty) ...[
            const SizedBox(height: SpacingTokens.lg),
            Text('INDEXES',
                style: TypographyTokens.labelSmall
                    .copyWith(color: colors.textTertiary)),
            const SizedBox(height: SpacingTokens.sm),
            DlDataTable(
              columns: const [
                DlColumnDef(label: 'Name', flex: 3),
                DlColumnDef(label: 'Unique', flex: 1),
                DlColumnDef(label: 'Columns', flex: 3),
              ],
              rows: table.indexes
                  .map((idx) => [
                        Text(idx.name),
                        idx.isUnique
                            ? const DlBadge(
                                label: 'YES', variant: DlBadgeVariant.success)
                            : const Text('NO'),
                        Text(idx.columns.join(', ')),
                      ])
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _QueryHistoryTab extends ConsumerWidget {
  const _QueryHistoryTab({required this.sessionId, required this.databaseId});

  final String sessionId;
  final String databaseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allQueries =
        ref.watch(databaseQueriesProvider(sessionId)).value ?? [];
    final queries =
        allQueries.where((q) => q.databaseId == databaseId).toList();
    final search = ref.watch(_dbSearchQueryProvider).toLowerCase();
    final filtered = search.isEmpty
        ? queries
        : queries
            .where((q) =>
                (q.normalizedSql?.toLowerCase().contains(search) ?? false) ||
                q.tableNames.any((t) => t.contains(search)))
            .toList();

    final selectedId = ref.watch(_selectedQueryIdProvider);
    final selectedQuery = selectedId != null
        ? filtered.where((q) => q.queryId == selectedId).firstOrNull
        : null;

    return DlSplitPane(
      initialRatio: 0.6,
      first: DlDataTable(
        columns: const [
          DlColumnDef(label: 'Op', flex: 1),
          DlColumnDef(label: 'SQL', flex: 5),
          DlColumnDef(label: 'Duration', flex: 2, mono: true),
          DlColumnDef(label: 'Status', flex: 1),
        ],
        rows: filtered
            .map((q) => [
                  DlBadge(
                      label: q.operation.name.toUpperCase().substring(0, 3)),
                  Text(
                    q.normalizedSql ?? '(no sql)',
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text('${q.durationMs}ms',
                      style: TextStyle(
                          color: _durationColor(q.slowQueryLevel, context))),
                  q.status == DatabaseQueryStatus.error
                      ? const DlBadge(
                          label: 'ERR', variant: DlBadgeVariant.danger)
                      : const DlBadge(
                          label: 'OK', variant: DlBadgeVariant.success),
                ])
            .toList(),
        selectedIndex: selectedId != null
            ? filtered
                .indexWhere((q) => q.queryId == selectedId)
                .let((i) => i == -1 ? null : i)
            : null,
        onRowTap: (i) {
          if (i < filtered.length) {
            ref.read(_selectedQueryIdProvider.notifier).state =
                filtered[i].queryId;
          }
        },
        emptyState: const DlEmptyState(
          icon: Icons.search_outlined,
          title: 'No queries',
          description: 'Queries will appear here as your app runs.',
        ),
      ),
      second: selectedQuery != null
          ? _QueryDetailPanel(query: selectedQuery)
          : const DlEmptyState(
              icon: Icons.query_stats,
              title: 'Select a query',
              description: 'View full SQL and metadata.',
            ),
    );
  }

  Color _durationColor(SlowQueryLevel level, BuildContext context) {
    switch (level) {
      case SlowQueryLevel.verySlow:
        return Colors.red;
      case SlowQueryLevel.slow:
        return Colors.orange;
      case SlowQueryLevel.normal:
        return Theme.of(context)
            .extension<DevLensColorExtension>()!
            .textPrimary;
    }
  }
}

class _QueryDetailPanel extends StatelessWidget {
  const _QueryDetailPanel({required this.query});

  final DatabaseQueryRecord query;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(SpacingTokens.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DlBadge(label: query.operation.name.toUpperCase()),
              const SizedBox(width: SpacingTokens.sm),
              Text('${query.durationMs}ms',
                  style: TypographyTokens.bodyMediumMono
                      .copyWith(color: colors.textSecondary)),
              if (query.slowQueryLevel != SlowQueryLevel.normal) ...[
                const SizedBox(width: SpacingTokens.sm),
                DlBadge(
                  label: query.slowQueryLevel == SlowQueryLevel.verySlow
                      ? 'VERY SLOW'
                      : 'SLOW',
                  variant: DlBadgeVariant.warning,
                ),
              ],
            ],
          ),
          const SizedBox(height: SpacingTokens.md),
          if (query.normalizedSql != null) ...[
            Text('NORMALIZED SQL',
                style: TypographyTokens.labelSmall
                    .copyWith(color: colors.textTertiary)),
            const SizedBox(height: SpacingTokens.xs),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(SpacingTokens.md),
              decoration: BoxDecoration(
                color: colors.surface100,
                border: Border.all(color: colors.border),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                query.normalizedSql!,
                style: TypographyTokens.bodyMediumMono
                    .copyWith(color: colors.textPrimary, fontSize: 12),
              ),
            ),
            const SizedBox(height: SpacingTokens.md),
          ],
          if (query.tableNames.isNotEmpty) ...[
            Text('TABLES',
                style: TypographyTokens.labelSmall
                    .copyWith(color: colors.textTertiary)),
            const SizedBox(height: SpacingTokens.xs),
            Wrap(
              spacing: SpacingTokens.xs,
              children: query.tableNames.map((t) => DlBadge(label: t)).toList(),
            ),
            const SizedBox(height: SpacingTokens.md),
          ],
          if (query.status == DatabaseQueryStatus.error &&
              query.errorMessage != null) ...[
            Text('ERROR',
                style: TypographyTokens.labelSmall
                    .copyWith(color: colors.textTertiary)),
            const SizedBox(height: SpacingTokens.xs),
            Text(query.errorMessage!,
                style: TypographyTokens.bodySmall.copyWith(color: Colors.red)),
          ],
        ],
      ),
    );
  }
}

class _SlowQueriesTab extends ConsumerWidget {
  const _SlowQueriesTab({required this.sessionId, required this.databaseId});

  final String sessionId;
  final String databaseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allQueries =
        ref.watch(databaseSlowQueriesProvider(sessionId)).value ?? [];
    final queries =
        allQueries.where((q) => q.databaseId == databaseId).toList();

    return DlDataTable(
      columns: const [
        DlColumnDef(label: 'Level', flex: 1),
        DlColumnDef(label: 'SQL', flex: 5),
        DlColumnDef(label: 'Duration', flex: 2, mono: true),
        DlColumnDef(label: 'Op', flex: 1),
      ],
      rows: queries
          .map((q) => [
                DlBadge(
                  label: q.slowQueryLevel == SlowQueryLevel.verySlow
                      ? 'VERY SLOW'
                      : 'SLOW',
                  variant: q.slowQueryLevel == SlowQueryLevel.verySlow
                      ? DlBadgeVariant.danger
                      : DlBadgeVariant.warning,
                ),
                Text(q.normalizedSql ?? '(no sql)',
                    overflow: TextOverflow.ellipsis),
                Text('${q.durationMs}ms'),
                DlBadge(label: q.operation.name.toUpperCase().substring(0, 3)),
              ])
          .toList(),
      emptyState: const DlEmptyState(
        icon: Icons.speed_outlined,
        title: 'No slow queries',
        description: 'All queries are running within normal thresholds.',
      ),
    );
  }
}

extension<T> on T {
  R let<R>(R Function(T) fn) => fn(this);
}
