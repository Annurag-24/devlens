import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens/spacing_tokens.dart';
import '../../../../core/theme/tokens/typography_tokens.dart';
import '../../domain/network_record.dart';

class HeadersTab extends StatelessWidget {
  const HeadersTab({super.key, required this.record});

  final NetworkRecord record;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(SpacingTokens.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _HeaderSection(
              title: 'Request Headers', headers: record.requestHeaders),
          if (record.responseHeaders != null) ...[
            const SizedBox(height: SpacingTokens.lg),
            _HeaderSection(
                title: 'Response Headers', headers: record.responseHeaders!),
          ],
        ],
      ),
    );
  }
}

class _HeaderSection extends StatelessWidget {
  const _HeaderSection({required this.title, required this.headers});

  final String title;
  final Map<String, String> headers;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: TypographyTokens.labelSmall
                .copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: SpacingTokens.xs),
        if (headers.isEmpty)
          Text('None',
              style: TypographyTokens.bodySmall
                  .copyWith(color: colors.textSecondary))
        else
          ...headers.entries.map((e) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 160,
                      child: SelectableText(e.key,
                          style: TypographyTokens.bodySmall.copyWith(
                              color: colors.textSecondary,
                              fontFamily: 'monospace')),
                    ),
                    Expanded(
                      child: SelectableText(e.value,
                          style: TypographyTokens.bodySmall
                              .copyWith(fontFamily: 'monospace')),
                    ),
                  ],
                ),
              )),
      ],
    );
  }
}
