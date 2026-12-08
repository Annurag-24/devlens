import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/components/dl_empty_state.dart';
import '../../../core/design_system/components/dl_search_field.dart';
import '../../../core/design_system/components/dl_split_pane.dart';
import '../../../core/layout/workspace_layout.dart';
import '../../../core/providers/storage_provider.dart';
import '../../../core/providers/transport_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens/color_tokens.dart';
import '../../../core/theme/tokens/spacing_tokens.dart';
import '../../../core/theme/tokens/typography_tokens.dart';
import '../../../core/timeline/timeline_event.dart';

final _timelineSessionProvider = StateProvider<String?>((ref) => null);
final _selectedTimelineEventProvider =
    StateProvider<TimelineEvent?>((ref) => null);
final _timelineModuleFilterProvider =
    StateProvider<Set<String>>((ref) => const {});
final _timelineSearchProvider = StateProvider<String>((ref) => '');

final _liveTimelineProvider = StreamProvider<List<TimelineEvent>>((ref) {
  final sessionId = ref.watch(_timelineSessionProvider);
  if (sessionId == null) return const Stream.empty();
  return ref
      .watch(timelineRepositoryProvider)
      .watchEvents(sessionId: sessionId);
});

class TimelineScreen extends ConsumerWidget {
  const TimelineScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeSessions = ref.watch(activeSessionsProvider);
    final sessions = activeSessions.whenOrNull(data: (s) => s) ?? [];

    if (sessions.isNotEmpty) {
      final currentSessionId = ref.read(_timelineSessionProvider);
      if (currentSessionId == null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          ref.read(_timelineSessionProvider.notifier).state =
              sessions.first.sessionId;
        });
      }
    }

    final timelineData = ref.watch(_liveTimelineProvider);
    final allEvents = timelineData.whenOrNull(data: (e) => e) ?? [];
    final moduleFilter = ref.watch(_timelineModuleFilterProvider);
    final search = ref.watch(_timelineSearchProvider);
    final selectedEvent = ref.watch(_selectedTimelineEventProvider);

    final filtered = _filterEvents(allEvents, moduleFilter, search);

    final toolbar = _TimelineToolbar(
      eventCount: filtered.length,
      activeModules: moduleFilter,
      onModuleToggle: (module) {
        final current = ref.read(_timelineModuleFilterProvider);
        final updated = Set<String>.from(current);
        if (updated.contains(module)) {
          updated.remove(module);
        } else {
          updated.add(module);
        }
        ref.read(_timelineModuleFilterProvider.notifier).state = updated;
      },
      onSearchChanged: (q) =>
          ref.read(_timelineSearchProvider.notifier).state = q,
      onClearFilters: () {
        ref.read(_timelineModuleFilterProvider.notifier).state = {};
        ref.read(_timelineSearchProvider.notifier).state = '';
      },
    );

    return DlWorkspaceLayout(
      title: 'Timeline',
      description: 'Correlated event stream across all modules',
      toolbar: toolbar,
      child: sessions.isEmpty
          ? const DlEmptyState(
              icon: Icons.timeline_outlined,
              title: 'No active session',
              description: 'Connect a device to record timeline events.',
            )
          : filtered.isEmpty
              ? const DlEmptyState(
                  icon: Icons.timeline_outlined,
                  title: 'No events',
                  description: 'No timeline events match the current filters.',
                )
              : DlSplitPane(
                  first: _TimelineEventList(
                    events: filtered,
                    selectedEvent: selectedEvent,
                    onSelect: (e) => ref
                        .read(_selectedTimelineEventProvider.notifier)
                        .state = e,
                  ),
                  second: _TimelineDetailPanel(event: selectedEvent),
                  initialRatio: 0.6,
                ),
    );
  }

  List<TimelineEvent> _filterEvents(
      List<TimelineEvent> events, Set<String> modules, String search) {
    var result = events;
    if (modules.isNotEmpty) {
      result = result.where((e) => modules.contains(e.sourceModule)).toList();
    }
    if (search.isNotEmpty) {
      final q = search.toLowerCase();
      result = result
          .where((e) =>
              e.title.toLowerCase().contains(q) ||
              e.summary.toLowerCase().contains(q))
          .toList();
    }
    return result;
  }
}

class _TimelineToolbar extends StatefulWidget {
  const _TimelineToolbar({
    required this.eventCount,
    required this.activeModules,
    required this.onModuleToggle,
    required this.onSearchChanged,
    required this.onClearFilters,
  });

  final int eventCount;
  final Set<String> activeModules;
  final ValueChanged<String> onModuleToggle;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearFilters;

  @override
  State<_TimelineToolbar> createState() => _TimelineToolbarState();
}

class _TimelineToolbarState extends State<_TimelineToolbar> {
  static const _modules = [
    'network',
    'logs',
    'performance',
    'device',
    'session'
  ];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return Row(
      children: [
        ..._modules.map((m) {
          final active = widget.activeModules.contains(m);
          return GestureDetector(
            onTap: () => widget.onModuleToggle(m),
            child: Container(
              margin: const EdgeInsets.only(right: SpacingTokens.xs),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: active
                    ? ColorTokens.accentPrimary.withValues(alpha: 0.12)
                    : Colors.transparent,
                border: Border.all(
                  color: active
                      ? ColorTokens.accentPrimary.withValues(alpha: 0.4)
                      : colors.border,
                ),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                m.toUpperCase(),
                style: TypographyTokens.labelSmall.copyWith(
                  color:
                      active ? ColorTokens.accentPrimary : colors.textTertiary,
                ),
              ),
            ),
          );
        }),
        const SizedBox(width: SpacingTokens.sm),
        SizedBox(
          width: 180,
          child: DlSearchField(
            hint: 'Search…',
            onChanged: widget.onSearchChanged,
          ),
        ),
        const SizedBox(width: SpacingTokens.sm),
        Text('${widget.eventCount} events',
            style: TypographyTokens.labelSmall
                .copyWith(color: colors.textSecondary)),
      ],
    );
  }
}

class _TimelineEventList extends StatelessWidget {
  const _TimelineEventList({
    required this.events,
    required this.selectedEvent,
    required this.onSelect,
  });

  final List<TimelineEvent> events;
  final TimelineEvent? selectedEvent;
  final ValueChanged<TimelineEvent> onSelect;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: events.length,
      itemBuilder: (context, i) {
        final event = events[i];
        return _TimelineEventItem(
          event: event,
          selected: selectedEvent?.id == event.id,
          onTap: () => onSelect(event),
        );
      },
    );
  }
}

class _TimelineEventItem extends StatelessWidget {
  const _TimelineEventItem({
    required this.event,
    required this.selected,
    required this.onTap,
  });

  final TimelineEvent event;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    final severityColor = _severityColor(event.severity);

    return InkWell(
      onTap: onTap,
      child: Container(
        height: 32,
        color:
            selected ? ColorTokens.accentPrimary.withValues(alpha: 0.08) : null,
        child: Row(
          children: [
            Container(width: 3, color: severityColor),
            const SizedBox(width: SpacingTokens.sm),
            Icon(_moduleIcon(event.sourceModule),
                size: 12, color: colors.textSecondary),
            const SizedBox(width: SpacingTokens.xs),
            SizedBox(
              width: 80,
              child: Text(
                _formatTime(event.timestamp),
                style: TypographyTokens.bodyMediumMono
                    .copyWith(color: colors.textTertiary, fontSize: 11),
              ),
            ),
            Expanded(
              child: Text(
                event.title,
                style: TypographyTokens.bodyMedium
                    .copyWith(color: colors.textPrimary),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (event.correlationId != null) ...[
              const SizedBox(width: SpacingTokens.xs),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: const Color(0xFF8B5CF6).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Text(
                  '…${event.correlationId!.substring(event.correlationId!.length.clamp(6, event.correlationId!.length) - 6)}',
                  style: const TextStyle(
                      fontSize: 9,
                      fontFamily: 'monospace',
                      color: Color(0xFF8B5CF6)),
                ),
              ),
            ],
            const SizedBox(width: SpacingTokens.sm),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime t) {
    return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:${t.second.toString().padLeft(2, '0')}';
  }

  IconData _moduleIcon(String module) {
    switch (module) {
      case 'network':
        return Icons.cloud_outlined;
      case 'logs':
        return Icons.article_outlined;
      case 'performance':
        return Icons.speed_outlined;
      case 'device':
        return Icons.phone_android_outlined;
      case 'session':
        return Icons.play_circle_outline;
      default:
        return Icons.circle_outlined;
    }
  }

  Color _severityColor(TimelineSeverityLevel severity) {
    switch (severity) {
      case TimelineSeverityLevel.debug:
        return const Color(0xFF888888);
      case TimelineSeverityLevel.info:
        return const Color(0xFF3B82F6);
      case TimelineSeverityLevel.warning:
        return const Color(0xFFF59E0B);
      case TimelineSeverityLevel.error:
        return const Color(0xFFEF4444);
    }
  }
}

class _TimelineDetailPanel extends StatelessWidget {
  const _TimelineDetailPanel({required this.event});

  final TimelineEvent? event;

  @override
  Widget build(BuildContext context) {
    if (event == null) {
      return const Center(
        child: Text('Select an event to inspect'),
      );
    }

    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    final e = event!;

    return ListView(
      padding: const EdgeInsets.all(SpacingTokens.lg),
      children: [
        Text(e.title,
            style: TypographyTokens.bodyMedium.copyWith(
                color: colors.textPrimary, fontWeight: FontWeight.w600)),
        const SizedBox(height: SpacingTokens.xs),
        Text(e.summary,
            style: TypographyTokens.bodyMedium
                .copyWith(color: colors.textSecondary)),
        const SizedBox(height: SpacingTokens.lg),
        _detailRow(context, 'Type', e.eventType),
        _detailRow(context, 'Module', e.sourceModule),
        _detailRow(context, 'Timestamp',
            e.timestamp.toLocal().toString().substring(0, 23)),
        _detailRow(context, 'Severity', e.severity.name),
        if (e.correlationId != null)
          _detailRow(context, 'Correlation', e.correlationId!),
        _detailRow(context, 'Session', e.sessionId),
        const SizedBox(height: SpacingTokens.lg),
        Text('Metadata',
            style: TypographyTokens.labelSmall.copyWith(
                color: ColorTokens.accentPrimary, fontWeight: FontWeight.w600)),
        const SizedBox(height: SpacingTokens.xs),
        Container(
          padding: const EdgeInsets.all(SpacingTokens.sm),
          decoration: BoxDecoration(
            color: colors.surface100,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            e.metadataJson,
            style: TypographyTokens.bodyMediumMono
                .copyWith(color: colors.textSecondary, fontSize: 11),
          ),
        ),
      ],
    );
  }

  Widget _detailRow(BuildContext context, String label, String value) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(label,
                style: TypographyTokens.bodyMedium
                    .copyWith(color: colors.textSecondary)),
          ),
          Expanded(
            child: Text(
              value,
              style: TypographyTokens.bodyMedium
                  .copyWith(color: colors.textPrimary),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
