import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/components/dl_badge.dart';
import '../../../core/design_system/components/dl_empty_state.dart';
import '../../../core/design_system/components/dl_search_field.dart';
import '../../../core/design_system/components/dl_split_pane.dart';
import '../../../core/log_inspector/log_record.dart' show DevLensLogRecord;
import '../../../core/providers/storage_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens/color_tokens.dart';
import '../../../core/theme/tokens/spacing_tokens.dart';
import '../../../core/theme/tokens/typography_tokens.dart';

final _logSearchProvider = StateProvider<String>((ref) => '');
final _logLevelFilterProvider =
    StateProvider<Set<DevLensLogLevel>>((ref) => const {});

final _filteredLogsProvider =
    Provider<AsyncValue<List<DevLensLogRecord>>>((ref) {
  final logs = ref.watch(logRecordsProvider);
  final query = ref.watch(_logSearchProvider).toLowerCase();
  final levels = ref.watch(_logLevelFilterProvider);

  return logs.whenData((all) {
    return all.where((r) {
      if (query.isNotEmpty &&
          !r.message.toLowerCase().contains(query) &&
          !r.loggerName.toLowerCase().contains(query)) {
        return false;
      }
      if (levels.isNotEmpty && !levels.contains(r.level)) return false;
      return true;
    }).toList();
  });
});

class LogsScreen extends ConsumerWidget {
  const LogsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedLogProvider);

    return DlSplitPane(
      first: const _LogList(),
      second: selected != null
          ? _LogDetail(record: selected)
          : const DlEmptyState(
              icon: Icons.terminal,
              title: 'No log selected',
              description: 'Select a log entry to view details',
            ),
      initialRatio: 0.55,
    );
  }
}

class _LogList extends ConsumerWidget {
  const _LogList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    final filtered = ref.watch(_filteredLogsProvider);
    final selectedId = ref.watch(selectedLogIdProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Toolbar(colors: colors),
        Expanded(
          child: filtered.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error: $e')),
            data: (logs) {
              if (logs.isEmpty) {
                return const DlEmptyState(
                  icon: Icons.list_alt,
                  title: 'No logs captured',
                  description:
                      'Logs will appear here once your app is connected',
                );
              }
              return ListView.builder(
                itemCount: logs.length,
                itemBuilder: (context, index) {
                  final record = logs[index];
                  return _LogRow(
                    record: record,
                    selected: record.logId == selectedId,
                    onTap: () => ref
                        .read(selectedLogIdProvider.notifier)
                        .state = record.logId,
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Toolbar extends ConsumerWidget {
  const _Toolbar({required this.colors});

  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final levels = ref.watch(_logLevelFilterProvider);

    return Container(
      padding: const EdgeInsets.all(SpacingTokens.md),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: colors.border, width: 0.5),
        ),
      ),
      child: Column(
        children: [
          DlSearchField(
            hint: 'Search logs…',
            onChanged: (v) => ref.read(_logSearchProvider.notifier).state = v,
          ),
          const SizedBox(height: SpacingTokens.sm),
          Row(
            children: [
              ...DevLensLogLevel.values.map((level) {
                final active = levels.contains(level);
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: GestureDetector(
                    onTap: () {
                      final current = Set<DevLensLogLevel>.from(levels);
                      if (active) {
                        current.remove(level);
                      } else {
                        current.add(level);
                      }
                      ref.read(_logLevelFilterProvider.notifier).state =
                          current;
                    },
                    child: Opacity(
                      opacity: active || levels.isEmpty ? 1.0 : 0.4,
                      child: _LevelChip(level: level),
                    ),
                  ),
                );
              }),
              const Spacer(),
              TextButton(
                onPressed: () => ref.read(logRepositoryProvider).clear(),
                child: Text(
                  'Clear',
                  style: TypographyTokens.labelSmall
                      .copyWith(color: ColorTokens.accentDanger),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LevelChip extends StatelessWidget {
  const _LevelChip({required this.level});

  final DevLensLogLevel level;

  @override
  Widget build(BuildContext context) {
    return DlBadge(label: _label, variant: _variant);
  }

  String get _label => switch (level) {
        DevLensLogLevel.verbose => 'VERBOSE',
        DevLensLogLevel.debug => 'DEBUG',
        DevLensLogLevel.info => 'INFO',
        DevLensLogLevel.warning => 'WARN',
        DevLensLogLevel.error => 'ERROR',
        DevLensLogLevel.fatal => 'FATAL',
      };

  DlBadgeVariant get _variant => switch (level) {
        DevLensLogLevel.verbose => DlBadgeVariant.neutral,
        DevLensLogLevel.debug => DlBadgeVariant.info,
        DevLensLogLevel.info => DlBadgeVariant.success,
        DevLensLogLevel.warning => DlBadgeVariant.warning,
        DevLensLogLevel.error => DlBadgeVariant.danger,
        DevLensLogLevel.fatal => DlBadgeVariant.danger,
      };
}

class _LogRow extends ConsumerWidget {
  const _LogRow({
    required this.record,
    required this.selected,
    required this.onTap,
  });

  final DevLensLogRecord record;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: SpacingTokens.lg,
          vertical: SpacingTokens.sm,
        ),
        decoration: BoxDecoration(
          color: selected
              ? ColorTokens.accentPrimary.withValues(alpha: 0.08)
              : null,
          border: Border(
            bottom: BorderSide(color: colors.border, width: 0.5),
            left: selected
                ? BorderSide(color: ColorTokens.accentPrimary, width: 2)
                : BorderSide(color: Colors.transparent, width: 2),
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 56,
              child: _LevelChip(level: record.level),
            ),
            const SizedBox(width: SpacingTokens.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    record.message,
                    style: TypographyTokens.bodySmall.copyWith(
                      color: colors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    record.loggerName,
                    style: TypographyTokens.labelSmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: SpacingTokens.sm),
            Text(
              _formatTime(record.timestamp),
              style: TypographyTokens.bodyMediumMono.copyWith(
                fontSize: 11,
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:${t.second.toString().padLeft(2, '0')}.${(t.millisecond ~/ 10).toString().padLeft(2, '0')}';
}

class _LogDetail extends StatelessWidget {
  const _LogDetail({required this.record});

  final DevLensLogRecord record;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(SpacingTokens.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _LevelChip(level: record.level),
              const SizedBox(width: SpacingTokens.sm),
              Text(
                record.loggerName,
                style: TypographyTokens.labelSmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const Spacer(),
              Text(
                record.timestamp.toIso8601String(),
                style: TypographyTokens.bodyMediumMono.copyWith(
                  fontSize: 11,
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: SpacingTokens.lg),
          _Section(
            title: 'Message',
            child: SelectableText(
              record.message,
              style: TypographyTokens.bodyMedium.copyWith(
                color: colors.textPrimary,
              ),
            ),
          ),
          if (record.errorMessage != null) ...[
            const SizedBox(height: SpacingTokens.lg),
            _Section(
              title: 'Error',
              child: SelectableText(
                record.errorMessage!,
                style: TypographyTokens.bodyMediumMono.copyWith(
                  color: ColorTokens.accentDanger,
                  fontSize: 12,
                ),
              ),
            ),
          ],
          if (record.errorStackTrace != null) ...[
            const SizedBox(height: SpacingTokens.lg),
            _Section(
              title: 'Stack Trace',
              child: SelectableText(
                record.errorStackTrace!,
                style: TypographyTokens.bodyMediumMono.copyWith(
                  fontSize: 11,
                  color: colors.textSecondary,
                ),
              ),
            ),
          ],
          if (record.extra != null && record.extra!.isNotEmpty) ...[
            const SizedBox(height: SpacingTokens.lg),
            _Section(
              title: 'Extra',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: record.extra!.entries
                    .map((e) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 120,
                                child: Text(
                                  e.key,
                                  style: TypographyTokens.labelSmall.copyWith(
                                    color: colors.textSecondary,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: SelectableText(
                                  '${e.value}',
                                  style:
                                      TypographyTokens.bodyMediumMono.copyWith(
                                    fontSize: 12,
                                    color: colors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ))
                    .toList(),
              ),
            ),
          ],
          const SizedBox(height: SpacingTokens.lg),
          _Section(
            title: 'Metadata',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _MetaRow('Session ID', record.sessionId),
                _MetaRow('Device ID', record.deviceId),
                _MetaRow('Sequence', '${record.sequenceNumber}'),
                _MetaRow('Log ID', record.logId),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title.toUpperCase(),
          style: TypographyTokens.labelSmall.copyWith(
            color: colors.textSecondary,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: SpacingTokens.xs),
        child,
      ],
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: TypographyTokens.labelSmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: TypographyTokens.bodyMediumMono.copyWith(
                fontSize: 11,
                color: colors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
