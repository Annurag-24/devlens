import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/tls_provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens/color_tokens.dart';
import '../../../../core/theme/tokens/spacing_tokens.dart';
import '../../../../core/theme/tokens/typography_tokens.dart';
import '../../../../core/tls/certificate_manager.dart';

class CertificateSettingsSection extends ConsumerWidget {
  const CertificateSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    final certAsync = ref.watch(serverCertificateProvider);
    final statusAsync = ref.watch(certificateStatusProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(colors),
        const SizedBox(height: SpacingTokens.md),
        statusAsync.when(
          data: (status) => _StatusRow(status: status, colors: colors),
          loading: () => const LinearProgressIndicator(),
          error: (_, __) => _statusChip('Unknown', Colors.grey, colors),
        ),
        const SizedBox(height: SpacingTokens.sm),
        certAsync.when(
          data: (cert) => cert != null
              ? _CertDetails(cert: cert, colors: colors, ref: ref)
              : _NoCertView(colors: colors, ref: ref),
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => Text(
            'Failed to load certificate: $e',
            style: TypographyTokens.bodySmall
                .copyWith(color: colors.textSecondary),
          ),
        ),
      ],
    );
  }

  Widget _sectionHeader(DevLensColorExtension colors) {
    return Row(children: [
      Icon(Icons.lock_outline, size: 16, color: ColorTokens.accentPrimary),
      const SizedBox(width: SpacingTokens.xs),
      Text('TLS / Secure LAN',
          style:
              TypographyTokens.labelMedium.copyWith(color: colors.textPrimary)),
    ]);
  }

  Widget _statusChip(String label, Color color, DevLensColorExtension colors) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(label,
          style: TypographyTokens.labelSmall.copyWith(color: color)),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({required this.status, required this.colors});
  final CertificateStatus status;
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      CertificateStatus.valid => ('Valid', const Color(0xFF22C55E)),
      CertificateStatus.expired => ('Expired', const Color(0xFFF59E0B)),
      CertificateStatus.missing => ('Not Generated', Colors.grey),
      CertificateStatus.invalid => ('Invalid', const Color(0xFFEF4444)),
    };
    return Row(children: [
      Text('Certificate Status',
          style:
              TypographyTokens.bodySmall.copyWith(color: colors.textSecondary)),
      const SizedBox(width: SpacingTokens.sm),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Text(label,
            style: TypographyTokens.labelSmall.copyWith(color: color)),
      ),
    ]);
  }
}

class _CertDetails extends StatelessWidget {
  const _CertDetails(
      {required this.cert, required this.colors, required this.ref});
  final ServerCertificate cert;
  final DevLensColorExtension colors;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    final validUntil = cert.validUntil;
    final formatted =
        '${validUntil.year}-${validUntil.month.toString().padLeft(2, '0')}-${validUntil.day.toString().padLeft(2, '0')}';

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _DetailRow(
        label: 'Fingerprint (SHA-256)',
        value: cert.fingerprint,
        monospace: true,
        copyable: true,
        colors: colors,
      ),
      const SizedBox(height: SpacingTokens.xs),
      _DetailRow(
        label: 'Valid Until',
        value: formatted,
        colors: colors,
      ),
      const SizedBox(height: SpacingTokens.md),
      OutlinedButton.icon(
        icon: const Icon(Icons.refresh, size: 14),
        label: const Text('Regenerate Certificate'),
        onPressed: () => _confirmRotate(context, ref),
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFFEF4444),
          side: const BorderSide(color: Color(0xFFEF4444)),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          textStyle: TypographyTokens.labelSmall,
        ),
      ),
    ]);
  }

  void _confirmRotate(BuildContext context, WidgetRef ref) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Regenerate Certificate?'),
        content: const Text(
          'This will invalidate all currently paired devices.\n'
          'You will need to update the fingerprint in each SDK.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444)),
            onPressed: () async {
              Navigator.pop(ctx);
              final manager = await ref.read(certificateManagerProvider.future);
              await manager.rotate();
              ref.invalidate(serverCertificateProvider);
              ref.invalidate(certificateStatusProvider);
            },
            child: const Text('Regenerate'),
          ),
        ],
      ),
    );
  }
}

class _NoCertView extends StatelessWidget {
  const _NoCertView({required this.colors, required this.ref});
  final DevLensColorExtension colors;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(
        'No certificate generated yet. Enable TLS in transport settings to generate one.',
        style: TypographyTokens.bodySmall.copyWith(color: colors.textSecondary),
      ),
      const SizedBox(height: SpacingTokens.sm),
      FilledButton.icon(
        icon: const Icon(Icons.add_circle_outline, size: 14),
        label: const Text('Generate Certificate'),
        onPressed: () async {
          final manager = await ref.read(certificateManagerProvider.future);
          await manager.getOrCreate();
          ref.invalidate(serverCertificateProvider);
          ref.invalidate(certificateStatusProvider);
        },
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          textStyle: TypographyTokens.labelSmall,
        ),
      ),
    ]);
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    required this.colors,
    this.monospace = false,
    this.copyable = false,
  });
  final String label;
  final String value;
  final DevLensColorExtension colors;
  final bool monospace;
  final bool copyable;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 160,
          child: Text(label,
              style: TypographyTokens.bodySmall
                  .copyWith(color: colors.textSecondary)),
        ),
        Expanded(
          child: Text(
            value,
            style: monospace
                ? const TextStyle(fontFamily: 'monospace', fontSize: 11)
                : TypographyTokens.bodySmall
                    .copyWith(color: colors.textPrimary),
            overflow: TextOverflow.ellipsis,
            maxLines: 2,
          ),
        ),
        if (copyable)
          IconButton(
            iconSize: 14,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
            icon: const Icon(Icons.copy_outlined),
            tooltip: 'Copy fingerprint',
            onPressed: () => Clipboard.setData(ClipboardData(text: value)),
          ),
      ],
    );
  }
}
