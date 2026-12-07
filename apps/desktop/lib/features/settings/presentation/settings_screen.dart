import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/tokens/spacing_tokens.dart';
import '../../../core/theme/tokens/typography_tokens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/providers/demo_data_provider.dart';
import '../../../core/config/app_config.dart';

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
        return _GeneralSection(colors: colors);
      case 1:
        return _AppearanceSection(ref: ref, colors: colors);
      case 2:
        return _ConnectionsSection(colors: colors);
      case 3:
        return _StorageSection(colors: colors);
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
          width: 180,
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

class _GeneralSection extends StatelessWidget {
  const _GeneralSection({required this.colors});
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _SectionTitle('General'),
      _SettingsRow(
          label: 'Application', value: AppConfig.appName, colors: colors),
      _SettingsRow(label: 'Language', value: 'English', colors: colors),
    ]);
  }
}

class _AppearanceSection extends StatelessWidget {
  const _AppearanceSection({required this.ref, required this.colors});
  final WidgetRef ref;
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    final mode = ref.watch(themeModeProvider);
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
        selected: {mode},
        onSelectionChanged: (s) =>
            ref.read(themeModeProvider.notifier).state = s.first,
      ),
    ]);
  }
}

class _ConnectionsSection extends StatelessWidget {
  const _ConnectionsSection({required this.colors});
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _SectionTitle('Connections'),
      _SettingsRow(
          label: 'WebSocket Port',
          value: AppConfig.defaultWebSocketPort.toString(),
          colors: colors),
      _SettingsRow(
          label: 'Connection Timeout',
          value: '${AppConfig.connectionTimeout.inSeconds}s',
          colors: colors),
    ]);
  }
}

class _StorageSection extends StatelessWidget {
  const _StorageSection({required this.colors});
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _SectionTitle('Storage'),
      _SettingsRow(label: 'Data Location', value: '~/.devlens', colors: colors),
      _SettingsRow(
          label: 'Session Retention', value: '30 days', colors: colors),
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
        'No debugging data is transmitted outside your local network.',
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
    final showDemo = ref.watch(showDemoDataProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _SectionTitle('Developer Options'),
      Row(children: [
        SizedBox(
          width: 180,
          child: Text('Show Demo Data',
              style: TypographyTokens.bodyMedium
                  .copyWith(color: colors.textSecondary)),
        ),
        Switch(
          value: showDemo,
          onChanged: (v) => ref.read(showDemoDataProvider.notifier).state = v,
        ),
      ]),
      const SizedBox(height: SpacingTokens.xs),
      Text(
        'Populates screens with sample data to preview the UI.',
        style: TypographyTokens.bodySmall.copyWith(color: colors.textSecondary),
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
    ]);
  }
}
