import 'package:flutter/material.dart';
import '../../../../core/design_system/components/dl_tabs.dart';
import '../../../../core/design_system/components/dl_badge.dart';
import '../../../../core/theme/tokens/spacing_tokens.dart';
import '../../../../core/theme/tokens/typography_tokens.dart';
import '../../../../core/theme/app_theme.dart';

class RequestDetailPanel extends StatefulWidget {
  const RequestDetailPanel({super.key, required this.request});

  final Map<String, dynamic> request;

  @override
  State<RequestDetailPanel> createState() => _RequestDetailPanelState();
}

class _RequestDetailPanelState extends State<RequestDetailPanel> {
  int _tabIndex = 0;
  final _tabs = const ['Overview', 'Headers', 'Request', 'Response', 'Timing'];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: SpacingTokens.md),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: colors.border)),
          ),
          child: DlTabBar(
            tabs: _tabs,
            selectedIndex: _tabIndex,
            onTabSelected: (i) => setState(() => _tabIndex = i),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(SpacingTokens.lg),
            child: _tabContent(colors),
          ),
        ),
      ],
    );
  }

  Widget _tabContent(DevLensColorExtension colors) {
    switch (_tabIndex) {
      case 0:
        return _OverviewTab(request: widget.request, colors: colors);
      default:
        return Center(
          child: Text(
            '${_tabs[_tabIndex]} — no data captured',
            style: TypographyTokens.bodyMedium
                .copyWith(color: colors.textTertiary),
          ),
        );
    }
  }
}

class _OverviewTab extends StatelessWidget {
  const _OverviewTab({required this.request, required this.colors});

  final Map<String, dynamic> request;
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          DlMethodBadge(method: request['method'] as String),
          const SizedBox(width: SpacingTokens.sm),
          DlStatusBadge(status: request['status'] as int),
        ]),
        const SizedBox(height: SpacingTokens.sm),
        Text(
          request['path'] as String,
          style: TypographyTokens.bodyMediumMono
              .copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: SpacingTokens.lg),
        _Row(
            label: 'Duration',
            value: request['duration'] as String,
            colors: colors),
        _Row(label: 'Size', value: request['size'] as String, colors: colors),
        _Row(label: 'Time', value: request['time'] as String, colors: colors),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, required this.colors});
  final String label;
  final String value;
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: SpacingTokens.xs),
      child: Row(children: [
        SizedBox(
          width: 80,
          child: Text(label,
              style: TypographyTokens.bodySmall
                  .copyWith(color: colors.textTertiary)),
        ),
        Text(value,
            style: TypographyTokens.bodyMediumMono
                .copyWith(color: colors.textPrimary)),
      ]),
    );
  }
}
