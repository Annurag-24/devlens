import 'package:flutter/material.dart';

import '../../../../core/design_system/components/dl_badge.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens/color_tokens.dart';
import '../../../../core/theme/tokens/spacing_tokens.dart';
import '../../../../core/theme/tokens/typography_tokens.dart';
import '../../domain/network_record.dart';
import 'body_tab.dart';
import 'headers_tab.dart';
import 'overview_tab.dart';
import 'timing_tab.dart';

class RequestDetailPanel extends StatelessWidget {
  const RequestDetailPanel({super.key, required this.record});

  final NetworkRecord record;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;

    return DefaultTabController(
      length: 5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PanelHeader(record: record),
          TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            indicatorColor: ColorTokens.accentPrimary,
            labelColor: colors.textPrimary,
            unselectedLabelColor: colors.textSecondary,
            labelStyle: TypographyTokens.labelSmall,
            tabs: const [
              Tab(text: 'Overview'),
              Tab(text: 'Headers'),
              Tab(text: 'Request'),
              Tab(text: 'Response'),
              Tab(text: 'Timing'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                OverviewTab(record: record),
                HeadersTab(record: record),
                BodyTab(
                  label: 'request',
                  body: record.requestBody,
                  truncated: record.requestBodyTruncated,
                  bodySize: record.requestBodySize,
                ),
                BodyTab(
                  label: 'response',
                  body: record.responseBody,
                  truncated: record.responseBodyTruncated,
                  bodySize: record.responseBodySize,
                ),
                TimingTab(record: record),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PanelHeader extends StatelessWidget {
  const _PanelHeader({required this.record});

  final NetworkRecord record;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
          SpacingTokens.md, SpacingTokens.sm, SpacingTokens.md, 0),
      child: Row(
        children: [
          DlMethodBadge(method: record.method),
          const SizedBox(width: SpacingTokens.xs),
          Expanded(
            child: Text(
              record.path.isEmpty ? '/' : record.path,
              style: TypographyTokens.bodySmall
                  .copyWith(color: colors.textPrimary),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (record.statusCode != null) ...[
            const SizedBox(width: SpacingTokens.xs),
            DlStatusBadge(status: record.statusCode!),
          ],
        ],
      ),
    );
  }
}
