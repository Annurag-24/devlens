import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens/spacing_tokens.dart';
import '../../../../core/theme/tokens/typography_tokens.dart';
import '../../domain/network_record.dart';

class OverviewTab extends StatelessWidget {
  const OverviewTab({super.key, required this.record});

  final NetworkRecord record;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(SpacingTokens.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _section(context, 'General', [
            _row(colors, 'URL', record.url),
            _row(colors, 'Method', record.method),
            _row(colors, 'Status',
                record.statusCode?.toString() ?? _statusLabel(record)),
            _row(colors, 'Duration',
                record.durationMs != null ? '${record.durationMs}ms' : '—'),
            _row(colors, 'Platform', record.platform),
            _row(colors, 'SDK Version', record.sdkVersion),
            _row(colors, 'App Version', record.appVersion),
            _row(colors, 'Adapter', record.captureAdapter),
          ]),
          if (record.failureType != null) ...[
            const SizedBox(height: SpacingTokens.lg),
            _section(context, 'Error', [
              _row(colors, 'Type', record.failureType!.name),
              if (record.errorMessage != null)
                _row(colors, 'Message', record.errorMessage!),
            ]),
          ],
        ],
      ),
    );
  }

  String _statusLabel(NetworkRecord r) {
    switch (r.status) {
      case NetworkRecordStatus.pending:
        return 'Pending';
      case NetworkRecordStatus.failure:
        return 'Failed';
      case NetworkRecordStatus.success:
        return 'Success';
    }
  }

  Widget _section(BuildContext context, String title, List<Widget> rows) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: TypographyTokens.labelSmall
                .copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: SpacingTokens.xs),
        ...rows,
      ],
    );
  }

  Widget _row(DevLensColorExtension colors, String key, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(key,
                style: TypographyTokens.bodySmall
                    .copyWith(color: colors.textSecondary)),
          ),
          Expanded(
            child: SelectableText(value,
                style: TypographyTokens.bodySmall
                    .copyWith(fontFamily: 'monospace')),
          ),
        ],
      ),
    );
  }
}
