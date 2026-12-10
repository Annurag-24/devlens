import 'dart:async';

import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/components/dl_empty_state.dart';
import '../../../core/design_system/components/dl_search_field.dart';
import '../../../core/design_system/components/dl_split_pane.dart';
import '../../../core/design_system/components/dl_status_dot.dart';
import '../../../core/demo/demo_data.dart';
import '../../../core/layout/workspace_layout.dart';
import '../../../core/pairing/pairing_service.dart';
import '../../../core/providers/demo_data_provider.dart';
import '../../../core/providers/storage_provider.dart';
import '../../../core/providers/transport_provider.dart';
import '../../../core/session/debug_session.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens/color_tokens.dart';
import '../../../core/theme/tokens/spacing_tokens.dart';
import '../../../core/theme/tokens/typography_tokens.dart';
import '../../../core/transport/transport_state.dart';

// Tracks the latest DeviceInfoEvent per sessionId
final _deviceMetadataProvider =
    StateProvider<Map<String, DeviceInfoEvent>>((ref) => {});

final _selectedSessionIdProvider = StateProvider<String?>((ref) => null);

class DevicesScreen extends ConsumerStatefulWidget {
  const DevicesScreen({super.key});

  @override
  ConsumerState<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends ConsumerState<DevicesScreen> {
  String _search = '';

  @override
  void initState() {
    super.initState();
    // Pre-populate with any events that arrived before this screen was opened.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final cached = ref.read(deviceEventProcessorProvider).latestMetadata;
      if (cached.isNotEmpty) {
        ref.read(_deviceMetadataProvider.notifier).state = Map.from(cached);
      }
    });
    _listenForDeviceEvents();
  }

  @override
  void dispose() {
    _deviceSub?.cancel();
    super.dispose();
  }

  StreamSubscription<DeviceInfoEvent>? _deviceSub;

  void _listenForDeviceEvents() {
    final processor = ref.read(deviceEventProcessorProvider);
    _deviceSub = processor.deviceInfoStream.listen((event) {
      if (!mounted) return;
      ref.read(_deviceMetadataProvider.notifier).update((state) {
        return {...state, event.sessionId: event};
      });
    });
  }

  Future<void> _toggleServer() async {
    final server = ref.read(transportServerProvider);
    final state = server.currentState;
    if (state is TransportListening) {
      await server.stop();
    } else if (state is TransportStopped || state is TransportError) {
      await server.start();
    }
  }

  void _togglePairing() {
    final pairing = ref.read(pairingServiceProvider);
    final pairingState = ref.read(pairingStateProvider).valueOrNull;
    if (pairingState == PairingState.open) {
      pairing.closePairingWindow();
      ref.read(currentPairingTokenProvider.notifier).state = null;
    } else {
      pairing.openPairingWindow();
      ref.read(currentPairingTokenProvider.notifier).state =
          pairing.currentToken;
    }
  }

  @override
  Widget build(BuildContext context) {
    final showDemo = ref.watch(showDemoDataProvider);
    final transportState = ref.watch(transportStateProvider);
    final pairingState = ref.watch(pairingStateProvider);
    final pairingToken = ref.watch(currentPairingTokenProvider);
    final activeSessions = ref.watch(activeSessionsProvider);
    final deviceMetadata = ref.watch(_deviceMetadataProvider);
    final selectedSessionId = ref.watch(_selectedSessionIdProvider);
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;

    final isListening =
        transportState.whenOrNull(data: (s) => s is TransportListening) ??
            false;
    final isPairingOpen =
        pairingState.whenOrNull(data: (s) => s == PairingState.open) ?? false;

    final sessions = activeSessions.whenOrNull(data: (s) => s) ?? [];
    // Demo data only shown when server is not running — once server starts,
    // show the real state so users see "waiting for connection" not fake devices.
    final effectiveShowDemo = showDemo && !isListening;
    final filteredSessions = sessions
        .where((s) =>
            _search.isEmpty ||
            s.deviceInfo.displayName
                .toLowerCase()
                .contains(_search.toLowerCase()) ||
            s.appInfo.appName.toLowerCase().contains(_search.toLowerCase()))
        .toList();

    final selectedSession = selectedSessionId != null
        ? sessions.where((s) => s.sessionId == selectedSessionId).firstOrNull
        : null;
    final selectedMetadata =
        selectedSessionId != null ? deviceMetadata[selectedSessionId] : null;

    final toolbar = Row(
      children: [
        SizedBox(
          width: 240,
          child: DlSearchField(
            hint: 'Search devices…',
            onChanged: (v) => setState(() => _search = v),
          ),
        ),
        const SizedBox(width: SpacingTokens.sm),
        _ServerToggleButton(isListening: isListening, onTap: _toggleServer),
        if (isListening) ...[
          const SizedBox(width: SpacingTokens.sm),
          _PairingButton(
            isPairingOpen: isPairingOpen,
            token: pairingToken?.value,
            onTap: _togglePairing,
          ),
        ],
        if (effectiveShowDemo && sessions.isEmpty) ...[
          const SizedBox(width: SpacingTokens.sm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
              border: Border.all(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.4)),
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Text('DEMO',
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFF59E0B))),
          ),
        ],
      ],
    );

    final deviceList = _buildDeviceList(
      context,
      showDemo: effectiveShowDemo,
      sessions: filteredSessions,
      selectedSessionId: selectedSessionId,
      colors: colors,
    );

    return DlWorkspaceLayout(
      title: 'Device Inspector',
      description: 'Connected devices and runtime metadata',
      toolbar: toolbar,
      child: DlSplitPane(
        first: deviceList,
        second: selectedSession != null
            ? _DeviceDetailPanel(
                session: selectedSession,
                metadata: selectedMetadata,
              )
            : const Center(
                child: Text('Select a device to inspect'),
              ),
        initialRatio: 0.35,
      ),
    );
  }

  Widget _buildDeviceList(
    BuildContext context, {
    required bool showDemo,
    required List<DebugSession> sessions,
    required String? selectedSessionId,
    required DevLensColorExtension colors,
  }) {
    if (sessions.isEmpty && (!showDemo)) {
      return const DlEmptyState(
        icon: Icons.devices,
        title: 'No devices',
        description: 'Connect a device via SDK to see it appear here.',
      );
    }

    final items = showDemo && sessions.isEmpty
        ? DemoData.devices
            .where((d) =>
                _search.isEmpty ||
                d['name']!.toLowerCase().contains(_search.toLowerCase()))
            .map<Widget>((d) => _demoDeviceItem(context, d, colors))
            .toList()
        : sessions
            .map<Widget>(
                (s) => _sessionItem(context, s, selectedSessionId, colors))
            .toList();

    return ListView(children: items);
  }

  Widget _sessionItem(BuildContext context, DebugSession session,
      String? selectedSessionId, DevLensColorExtension colors) {
    final selected = session.sessionId == selectedSessionId;
    return InkWell(
      onTap: () => ref.read(_selectedSessionIdProvider.notifier).state =
          session.sessionId,
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: SpacingTokens.md, vertical: SpacingTokens.sm),
        color:
            selected ? ColorTokens.accentPrimary.withValues(alpha: 0.08) : null,
        child: Row(
          children: [
            Icon(
              _platformIcon(session.deviceInfo.platform),
              size: 16,
              color: _platformColor(session.deviceInfo.platform),
            ),
            const SizedBox(width: SpacingTokens.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(session.deviceInfo.displayName,
                      style: TypographyTokens.bodyMedium
                          .copyWith(color: colors.textPrimary)),
                  Text(
                    '${session.appInfo.appName} ${session.appInfo.appVersion}',
                    style: TypographyTokens.labelSmall
                        .copyWith(color: colors.textSecondary),
                  ),
                ],
              ),
            ),
            const DlStatusDot(
                status: DlConnectionStatus.connected, showLabel: false),
          ],
        ),
      ),
    );
  }

  Widget _demoDeviceItem(BuildContext context, Map<String, String> d,
      DevLensColorExtension colors) {
    final status = d['status'] == 'connected'
        ? DlConnectionStatus.connected
        : DlConnectionStatus.disconnected;
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: SpacingTokens.md, vertical: SpacingTokens.sm),
      child: Row(
        children: [
          Icon(_platformIcon(d['platform']!),
              size: 16, color: _platformColor(d['platform']!)),
          const SizedBox(width: SpacingTokens.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(d['name']!,
                    style: TypographyTokens.bodyMedium
                        .copyWith(color: colors.textPrimary)),
                Text(d['app']!,
                    style: TypographyTokens.labelSmall
                        .copyWith(color: colors.textSecondary)),
              ],
            ),
          ),
          DlStatusDot(status: status, showLabel: false),
        ],
      ),
    );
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

class _DeviceDetailPanel extends StatelessWidget {
  const _DeviceDetailPanel({required this.session, this.metadata});

  final DebugSession session;
  final DeviceInfoEvent? metadata;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(SpacingTokens.lg),
      children: [
        _InfoSection(title: 'Device Hardware', rows: [
          ('Platform', metadata?.platform ?? session.deviceInfo.platform),
          ('Model', metadata?.model ?? session.deviceInfo.deviceModel),
          ('Manufacturer', metadata?.manufacturer ?? '—'),
          ('OS Version', metadata?.osVersion ?? session.deviceInfo.osVersion),
          (
            'Device Name',
            metadata?.deviceName ?? session.deviceInfo.displayName
          ),
        ]),
        const SizedBox(height: SpacingTokens.lg),
        _InfoSection(title: 'Screen', rows: [
          (
            'Physical',
            _screenSize(
                metadata?.physicalScreenWidth, metadata?.physicalScreenHeight)
          ),
          (
            'Logical',
            _screenSize(
                metadata?.logicalScreenWidth, metadata?.logicalScreenHeight)
          ),
          (
            'Pixel Ratio',
            metadata?.devicePixelRatio?.toStringAsFixed(2) ?? '—'
          ),
          ('Orientation', metadata?.screenOrientation ?? '—'),
        ]),
        const SizedBox(height: SpacingTokens.lg),
        _InfoSection(title: 'Locale & Time', rows: [
          ('Locale', metadata?.locale ?? '—'),
          ('Language', metadata?.languageCode ?? '—'),
          ('Country', metadata?.countryCode ?? '—'),
          ('Timezone', metadata?.timezone ?? '—'),
        ]),
        const SizedBox(height: SpacingTokens.lg),
        _InfoSection(title: 'Application', rows: [
          ('Name', metadata?.appName ?? session.appInfo.appName),
          ('Version', metadata?.appVersion ?? session.appInfo.appVersion),
          ('Build', metadata?.buildNumber ?? '—'),
          ('Package', metadata?.packageId ?? '—'),
          ('Build Mode', metadata?.buildMode ?? '—'),
        ]),
        const SizedBox(height: SpacingTokens.lg),
        _InfoSection(title: 'Session', rows: [
          ('Session ID', session.sessionId),
          ('Started', session.startedAt.toLocal().toString().substring(0, 19)),
          ('Protocol', session.protocolVersion),
          ('SDK Version', session.sdkVersion),
        ]),
        if (metadata != null) ...[
          const SizedBox(height: SpacingTokens.sm),
          Text(
            'Metadata updated ${metadata!.timestamp.toLocal().toString().substring(0, 19)}',
            style: TypographyTokens.labelSmall
                .copyWith(color: const Color(0xFF888888)),
          ),
        ],
      ],
    );
  }

  String _screenSize(double? w, double? h) {
    if (w == null || h == null) return '—';
    return '${w.toInt()} × ${h.toInt()}';
  }
}

class _InfoSection extends StatelessWidget {
  const _InfoSection({required this.title, required this.rows});

  final String title;
  final List<(String, String?)> rows;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: TypographyTokens.labelSmall.copyWith(
                color: ColorTokens.accentPrimary, fontWeight: FontWeight.w600)),
        const SizedBox(height: SpacingTokens.xs),
        ...rows.map((row) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  SizedBox(
                    width: 110,
                    child: Text(row.$1,
                        style: TypographyTokens.bodyMedium
                            .copyWith(color: colors.textSecondary)),
                  ),
                  Expanded(
                    child: Text(
                      row.$2 ?? '—',
                      style: TypographyTokens.bodyMedium
                          .copyWith(color: colors.textPrimary),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            )),
      ],
    );
  }
}

class _ServerToggleButton extends StatelessWidget {
  const _ServerToggleButton({required this.isListening, required this.onTap});

  final bool isListening;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: SpacingTokens.md, vertical: SpacingTokens.xs),
        decoration: BoxDecoration(
          color: isListening
              ? ColorTokens.accentPrimary.withValues(alpha: 0.1)
              : colors.surface100,
          border: Border.all(
              color: isListening ? ColorTokens.accentPrimary : colors.border),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isListening
                  ? Icons.stop_circle_outlined
                  : Icons.play_circle_outline,
              size: 14,
              color: isListening
                  ? ColorTokens.accentPrimary
                  : colors.textSecondary,
            ),
            const SizedBox(width: SpacingTokens.xs),
            Text(
              isListening ? 'Stop Server' : 'Start Server',
              style: TypographyTokens.bodyMedium.copyWith(
                color: isListening
                    ? ColorTokens.accentPrimary
                    : colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PairingButton extends StatelessWidget {
  const _PairingButton({
    required this.isPairingOpen,
    required this.token,
    required this.onTap,
  });

  final bool isPairingOpen;
  final String? token;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    final displayToken = token != null && token!.length >= 6
        ? token!.substring(token!.length - 6)
        : null;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(
                horizontal: SpacingTokens.md, vertical: SpacingTokens.xs),
            decoration: BoxDecoration(
              color: isPairingOpen
                  ? const Color(0xFF10B981).withValues(alpha: 0.1)
                  : colors.surface100,
              border: Border.all(
                  color:
                      isPairingOpen ? const Color(0xFF10B981) : colors.border),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.link,
                    size: 14,
                    color: isPairingOpen
                        ? const Color(0xFF10B981)
                        : colors.textSecondary),
                const SizedBox(width: SpacingTokens.xs),
                Text(
                  isPairingOpen ? 'Pairing Open' : 'Enable Pairing',
                  style: TypographyTokens.bodyMedium.copyWith(
                    color: isPairingOpen
                        ? const Color(0xFF10B981)
                        : colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (isPairingOpen && displayToken != null) ...[
          const SizedBox(width: SpacingTokens.xs),
          GestureDetector(
            onTap: () {
              Clipboard.setData(ClipboardData(text: token!));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Pairing token copied'),
                    duration: Duration(seconds: 2)),
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: SpacingTokens.sm, vertical: SpacingTokens.xs),
              decoration: BoxDecoration(
                color: colors.surface100,
                border: Border.all(color: colors.border),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('…$displayToken',
                      style: TypographyTokens.labelSmall.copyWith(
                          fontFamily: 'monospace',
                          color: colors.textSecondary)),
                  const SizedBox(width: 4),
                  Icon(Icons.copy, size: 10, color: colors.textSecondary),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
