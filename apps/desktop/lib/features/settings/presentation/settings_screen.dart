import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/tokens/spacing_tokens.dart';
import '../../../core/theme/tokens/typography_tokens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/settings/settings_provider.dart';
import '../../../core/providers/demo_data_provider.dart';
import '../../../core/config/app_config.dart';
import 'widgets/certificate_settings_section.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  int _selectedSection = 0;

  static const _sections = [
    'General',
    'Appearance',
    'Connections',
    'Storage',
    'Privacy & Security',
    'Developer Options',
    'About',
  ];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return Row(
      children: [
        _SettingsSidebar(
          sections: _sections,
          selectedIndex: _selectedSection,
          onSelected: (i) => setState(() => _selectedSection = i),
          colors: colors,
        ),
        VerticalDivider(width: 1, thickness: 1, color: colors.border),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(SpacingTokens.xl),
            child: _buildSection(ref, colors),
          ),
        ),
      ],
    );
  }

  Widget _buildSection(WidgetRef ref, DevLensColorExtension colors) {
    switch (_selectedSection) {
      case 0:
        return _GeneralSection(ref: ref, colors: colors);
      case 1:
        return _AppearanceSection(ref: ref, colors: colors);
      case 2:
        return _ConnectionsSection(ref: ref, colors: colors);
      case 3:
        return _StorageSection(ref: ref, colors: colors);
      case 4:
        return _PrivacySection(colors: colors);
      case 5:
        return _DeveloperSection(ref: ref, colors: colors);
      case 6:
        return _AboutSection(colors: colors);
      default:
        return const SizedBox.shrink();
    }
  }
}

class _SettingsSidebar extends StatelessWidget {
  const _SettingsSidebar({
    required this.sections,
    required this.selectedIndex,
    required this.onSelected,
    required this.colors,
  });

  final List<String> sections;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 180,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: SpacingTokens.sm),
        itemCount: sections.length,
        itemBuilder: (context, i) {
          final isSelected = i == selectedIndex;
          return GestureDetector(
            onTap: () => onSelected(i),
            child: Container(
              height: SpacingTokens.itemHeight,
              margin: const EdgeInsets.symmetric(
                  horizontal: SpacingTokens.xs, vertical: 1),
              padding: const EdgeInsets.symmetric(horizontal: SpacingTokens.sm),
              decoration: BoxDecoration(
                color:
                    isSelected ? colors.sidebarItemActive : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
              ),
              alignment: Alignment.centerLeft,
              child: Text(
                sections[i],
                style: TypographyTokens.bodyMedium.copyWith(
                  color: isSelected ? colors.textPrimary : colors.textSecondary,
                  fontWeight: isSelected ? FontWeight.w500 : FontWeight.w400,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: TypographyTokens.titleMedium
                .copyWith(color: colors.textPrimary)),
        const SizedBox(height: SpacingTokens.lg),
      ],
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.label,
    required this.value,
    required this.colors,
  });
  final String label;
  final String value;
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: SpacingTokens.md),
      child: Row(children: [
        SizedBox(
          width: 200,
          child: Text(label,
              style: TypographyTokens.bodyMedium
                  .copyWith(color: colors.textSecondary)),
        ),
        Text(value,
            style: TypographyTokens.bodyMedium
                .copyWith(color: colors.textPrimary)),
      ]),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.label,
    required this.value,
    required this.onChanged,
    required this.colors,
    this.description,
  });
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final DevLensColorExtension colors;
  final String? description;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: SpacingTokens.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            SizedBox(
              width: 200,
              child: Text(label,
                  style: TypographyTokens.bodyMedium
                      .copyWith(color: colors.textSecondary)),
            ),
            Switch(value: value, onChanged: onChanged),
          ]),
          if (description != null) ...[
            const SizedBox(height: 2),
            Padding(
              padding: const EdgeInsets.only(left: 200),
              child: Text(description!,
                  style: TypographyTokens.bodySmall
                      .copyWith(color: colors.textTertiary)),
            ),
          ],
        ],
      ),
    );
  }
}

class _GeneralSection extends StatelessWidget {
  const _GeneralSection({required this.ref, required this.colors});
  final WidgetRef ref;
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _SectionTitle('General'),
      _SettingsRow(
          label: 'Application', value: AppConfig.appName, colors: colors),
      _SettingsRow(label: 'Version', value: AppConfig.version, colors: colors),
      _ToggleRow(
        label: 'Auto-start server',
        value: settings.autoStartServer,
        onChanged: (v) =>
            ref.read(settingsProvider.notifier).setAutoStartServer(v),
        colors: colors,
        description: 'Start the WebSocket server automatically on launch.',
      ),
    ]);
  }
}

class _AppearanceSection extends StatelessWidget {
  const _AppearanceSection({required this.ref, required this.colors});
  final WidgetRef ref;
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _SectionTitle('Appearance'),
      Text('Theme',
          style: TypographyTokens.bodyMedium
              .copyWith(color: colors.textSecondary)),
      const SizedBox(height: SpacingTokens.sm),
      SegmentedButton<ThemeMode>(
        segments: const [
          ButtonSegment(value: ThemeMode.system, label: Text('System')),
          ButtonSegment(value: ThemeMode.light, label: Text('Light')),
          ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
        ],
        selected: {settings.themeMode},
        onSelectionChanged: (s) =>
            ref.read(settingsProvider.notifier).setThemeMode(s.first),
      ),
    ]);
  }
}

class _ConnectionsSection extends ConsumerStatefulWidget {
  const _ConnectionsSection({required this.ref, required this.colors});
  final WidgetRef ref;
  final DevLensColorExtension colors;

  @override
  ConsumerState<_ConnectionsSection> createState() =>
      _ConnectionsSectionState();
}

class _ConnectionsSectionState extends ConsumerState<_ConnectionsSection> {
  late TextEditingController _portController;

  @override
  void initState() {
    super.initState();
    final port = ref.read(settingsProvider).defaultPort;
    _portController = TextEditingController(text: port.toString());
  }

  @override
  void dispose() {
    _portController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _SectionTitle('Connections'),
      Padding(
        padding: const EdgeInsets.only(bottom: SpacingTokens.md),
        child: Row(children: [
          SizedBox(
            width: 200,
            child: Text('WebSocket Port',
                style: TypographyTokens.bodyMedium
                    .copyWith(color: colors.textSecondary)),
          ),
          SizedBox(
            width: 100,
            child: TextField(
              controller: _portController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onSubmitted: (v) {
                final port = int.tryParse(v);
                if (port != null && port > 1024 && port < 65535) {
                  ref.read(settingsProvider.notifier).setDefaultPort(port);
                }
              },
              style: TypographyTokens.bodyMedium,
              decoration: InputDecoration(
                isDense: true,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
              ),
            ),
          ),
        ]),
      ),
      _SettingsRow(
        label: 'Connection Timeout',
        value: '${AppConfig.connectionTimeout.inSeconds}s',
        colors: colors,
      ),
      const SizedBox(height: SpacingTokens.xl),
      const CertificateSettingsSection(),
    ]);
  }
}

class _StorageSection extends StatelessWidget {
  const _StorageSection({required this.ref, required this.colors});
  final WidgetRef ref;
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _SectionTitle('Storage'),
      _SettingsRow(label: 'Data Location', value: '~/.devlens', colors: colors),
      Padding(
        padding: const EdgeInsets.only(bottom: SpacingTokens.md),
        child: Row(children: [
          SizedBox(
            width: 200,
            child: Text('Max Sessions',
                style: TypographyTokens.bodyMedium
                    .copyWith(color: colors.textSecondary)),
          ),
          _IntStepper(
            value: settings.maxRetainedSessions,
            min: 10,
            max: 500,
            step: 10,
            onChanged: (v) =>
                ref.read(settingsProvider.notifier).setMaxRetainedSessions(v),
            colors: colors,
          ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.only(bottom: SpacingTokens.md),
        child: Row(children: [
          SizedBox(
            width: 200,
            child: Text('Storage Limit (MB)',
                style: TypographyTokens.bodyMedium
                    .copyWith(color: colors.textSecondary)),
          ),
          _IntStepper(
            value: settings.maxStorageMb,
            min: 100,
            max: 5000,
            step: 100,
            onChanged: (v) =>
                ref.read(settingsProvider.notifier).setMaxStorageMb(v),
            colors: colors,
          ),
        ]),
      ),
    ]);
  }
}

class _IntStepper extends StatelessWidget {
  const _IntStepper({
    required this.value,
    required this.min,
    required this.max,
    required this.step,
    required this.onChanged,
    required this.colors,
  });

  final int value;
  final int min;
  final int max;
  final int step;
  final ValueChanged<int> onChanged;
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      IconButton(
        iconSize: 16,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
        onPressed: value > min ? () => onChanged(value - step) : null,
        icon: const Icon(Icons.remove),
      ),
      SizedBox(
        width: 48,
        child: Text(
          value.toString(),
          textAlign: TextAlign.center,
          style:
              TypographyTokens.bodyMedium.copyWith(color: colors.textPrimary),
        ),
      ),
      IconButton(
        iconSize: 16,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
        onPressed: value < max ? () => onChanged(value + step) : null,
        icon: const Icon(Icons.add),
      ),
    ]);
  }
}

class _PrivacySection extends StatelessWidget {
  const _PrivacySection({required this.colors});
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _SectionTitle('Privacy & Security'),
      _SettingsRow(
          label: 'Release Build Protection',
          value: 'Enabled by default',
          colors: colors),
      const SizedBox(height: SpacingTokens.sm),
      Text(
        'DevLens SDK is automatically disabled in release builds. '
        'No debugging data is transmitted outside your local network.\n\n'
        'Default redacted headers: Authorization, Cookie, Set-Cookie, '
        'X-Api-Key, X-Auth-Token, Proxy-Authorization and others.',
        style: TypographyTokens.bodySmall.copyWith(color: colors.textSecondary),
      ),
    ]);
  }
}

class _DeveloperSection extends StatelessWidget {
  const _DeveloperSection({required this.ref, required this.colors});
  final WidgetRef ref;
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final showDemo = ref.watch(showDemoDataProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _SectionTitle('Developer Options'),
      _ToggleRow(
        label: 'Show Demo Data',
        value: showDemo,
        onChanged: (v) => ref.read(showDemoDataProvider.notifier).state = v,
        colors: colors,
        description: 'Populates screens with sample data to preview the UI.',
      ),
      Padding(
        padding: const EdgeInsets.only(bottom: SpacingTokens.md),
        child: Row(children: [
          SizedBox(
            width: 200,
            child: Text('Slow Query Threshold (ms)',
                style: TypographyTokens.bodyMedium
                    .copyWith(color: colors.textSecondary)),
          ),
          _IntStepper(
            value: settings.slowQueryThresholdMs,
            min: 10,
            max: 5000,
            step: 50,
            onChanged: (v) =>
                ref.read(settingsProvider.notifier).setSlowQueryThresholdMs(v),
            colors: colors,
          ),
        ]),
      ),
      _ToggleRow(
        label: 'Network Capture Default',
        value: settings.networkCaptureDefault,
        onChanged: (v) =>
            ref.read(settingsProvider.notifier).setNetworkCaptureDefault(v),
        colors: colors,
      ),
      _ToggleRow(
        label: 'Log Capture Default',
        value: settings.logCaptureDefault,
        onChanged: (v) =>
            ref.read(settingsProvider.notifier).setLogCaptureDefault(v),
        colors: colors,
      ),
      _ToggleRow(
        label: 'Performance Capture Default',
        value: settings.performanceCaptureDefault,
        onChanged: (v) =>
            ref.read(settingsProvider.notifier).setPerformanceCaptureDefault(v),
        colors: colors,
      ),
      _ToggleRow(
        label: 'Database Capture Default',
        value: settings.databaseCaptureDefault,
        onChanged: (v) =>
            ref.read(settingsProvider.notifier).setDatabaseCaptureDefault(v),
        colors: colors,
      ),
    ]);
  }
}

class _AboutSection extends StatelessWidget {
  const _AboutSection({required this.colors});
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _SectionTitle('About DevLens'),
      _SettingsRow(label: 'Version', value: AppConfig.version, colors: colors),
      _SettingsRow(
          label: 'Protocol', value: AppConfig.protocolVersion, colors: colors),
      _SettingsRow(label: 'License', value: 'Apache 2.0', colors: colors),
      _SettingsRow(
          label: 'Source', value: 'github.com/devlens/devlens', colors: colors),
    ]);
  }
}
