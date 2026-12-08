import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/settings/settings_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens/color_tokens.dart';
import '../../../core/theme/tokens/spacing_tokens.dart';
import '../../../core/theme/tokens/typography_tokens.dart';

final _localIpProvider = FutureProvider<String>((ref) async {
  try {
    final interfaces =
        await NetworkInterface.list(type: InternetAddressType.IPv4);
    for (final iface in interfaces) {
      for (final addr in iface.addresses) {
        if (!addr.isLoopback) return addr.address;
      }
    }
  } catch (_) {}
  return '127.0.0.1';
});

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _currentPage = 0;

  static const _pageCount = 5;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_currentPage < _pageCount - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _finish() async {
    await ref.read(settingsProvider.notifier).completeOnboarding();
    if (mounted) context.go(AppRoutes.overview);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    final localIp = ref.watch(_localIpProvider);
    final ip = localIp.valueOrNull ?? '...';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Column(
        children: [
          Expanded(
            child: PageView(
              controller: _controller,
              onPageChanged: (i) => setState(() => _currentPage = i),
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _WelcomePage(onNext: _next, colors: colors),
                _HowItWorksPage(onNext: _next, colors: colors),
                _FlutterSetupPage(onNext: _next, ip: ip, colors: colors),
                _NativeSetupPage(onNext: _next, ip: ip, colors: colors),
                _ReadyPage(onFinish: _finish, colors: colors),
              ],
            ),
          ),
          _PageIndicator(
              current: _currentPage, total: _pageCount, colors: colors),
          const SizedBox(height: SpacingTokens.xl),
        ],
      ),
    );
  }
}

class _PageIndicator extends StatelessWidget {
  const _PageIndicator({
    required this.current,
    required this.total,
    required this.colors,
  });

  final int current;
  final int total;
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(total, (i) {
        final active = i == current;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: active ? 20 : 6,
          height: 6,
          decoration: BoxDecoration(
            color: active ? ColorTokens.accentPrimary : colors.border,
            borderRadius: BorderRadius.circular(3),
          ),
        );
      }),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.body,
    required this.action,
    required this.colors,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Widget body;
  final Widget action;
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 580),
        child: Padding(
          padding: const EdgeInsets.all(SpacingTokens.xxl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 26),
              ),
              const SizedBox(height: SpacingTokens.lg),
              Text(title,
                  style: TypographyTokens.titleLarge
                      .copyWith(color: colors.textPrimary)),
              const SizedBox(height: SpacingTokens.xs),
              Text(subtitle,
                  style: TypographyTokens.bodyMedium
                      .copyWith(color: colors.textSecondary)),
              const SizedBox(height: SpacingTokens.xl),
              body,
              const SizedBox(height: SpacingTokens.xl),
              action,
            ],
          ),
        ),
      ),
    );
  }
}

class _WelcomePage extends StatelessWidget {
  const _WelcomePage({required this.onNext, required this.colors});
  final VoidCallback onNext;
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    return _OnboardingPage(
      icon: Icons.search_rounded,
      iconColor: ColorTokens.accentPrimary,
      title: 'Welcome to DevLens',
      subtitle: 'Your local-first mobile debugging and inspection platform.',
      colors: colors,
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _FeatureRow(
            icon: Icons.wifi_outlined,
            label: 'Runs fully on your machine — no cloud'),
        const SizedBox(height: SpacingTokens.sm),
        _FeatureRow(
            icon: Icons.network_check_outlined,
            label: 'Inspect network, logs, and performance'),
        const SizedBox(height: SpacingTokens.sm),
        _FeatureRow(
            icon: Icons.storage_outlined,
            label: 'Query and browse SQLite databases'),
        const SizedBox(height: SpacingTokens.sm),
        _FeatureRow(
            icon: Icons.flutter_dash, label: 'Flutter, iOS, and Android SDKs'),
      ]),
      action: _NextButton(label: "Let's go", onPressed: onNext),
    );
  }
}

class _HowItWorksPage extends StatelessWidget {
  const _HowItWorksPage({required this.onNext, required this.colors});
  final VoidCallback onNext;
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    return _OnboardingPage(
      icon: Icons.cable_outlined,
      iconColor: const Color(0xFF7C3AED),
      title: 'How it works',
      subtitle:
          'DevLens runs a local WebSocket server your mobile app connects to.',
      colors: colors,
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _StepRow(
            step: '1',
            label:
                'Desktop app starts a WebSocket server on port ${AppConfig.defaultWebSocketPort}',
            colors: colors),
        const SizedBox(height: SpacingTokens.md),
        _StepRow(
            step: '2',
            label: 'Mobile SDK connects over your local Wi-Fi network',
            colors: colors),
        const SizedBox(height: SpacingTokens.md),
        _StepRow(
            step: '3',
            label:
                'Events stream in real-time — network, logs, performance, database',
            colors: colors),
        const SizedBox(height: SpacingTokens.md),
        _StepRow(
            step: '4',
            label:
                'All data stays on your machine. Nothing leaves your network.',
            colors: colors),
      ]),
      action: _NextButton(label: 'Next', onPressed: onNext),
    );
  }
}

class _FlutterSetupPage extends StatelessWidget {
  const _FlutterSetupPage(
      {required this.onNext, required this.ip, required this.colors});
  final VoidCallback onNext;
  final String ip;
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    final snippet = '''dependencies:
  devlens_flutter: ^0.1.0

# In your main():
await DevLens.init(
  host: '$ip',
  port: ${AppConfig.defaultWebSocketPort},
);''';

    return _OnboardingPage(
      icon: Icons.flutter_dash,
      iconColor: const Color(0xFF54C5F8),
      title: 'Flutter integration',
      subtitle: 'Add the SDK to your Flutter app in two steps.',
      colors: colors,
      body: _CodeBlock(code: snippet, colors: colors),
      action: _NextButton(label: 'Next', onPressed: onNext),
    );
  }
}

class _NativeSetupPage extends StatelessWidget {
  const _NativeSetupPage(
      {required this.onNext, required this.ip, required this.colors});
  final VoidCallback onNext;
  final String ip;
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    return _OnboardingPage(
      icon: Icons.smartphone_outlined,
      iconColor: const Color(0xFF3DDC84),
      title: 'Native SDK setup',
      subtitle: 'iOS and Android SDKs are available for native apps.',
      colors: colors,
      body: _NativeTabsView(ip: ip, colors: colors),
      action: _NextButton(label: 'Next', onPressed: onNext),
    );
  }
}

class _ReadyPage extends StatelessWidget {
  const _ReadyPage({required this.onFinish, required this.colors});
  final VoidCallback onFinish;
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    return _OnboardingPage(
      icon: Icons.check_circle_outline,
      iconColor: const Color(0xFF22C55E),
      title: "You're ready",
      subtitle: 'Start the server and connect your first app.',
      colors: colors,
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
          'DevLens will start a WebSocket server when you click '
          '"Start Server" in the Overview screen. '
          'Your mobile app will appear automatically once connected.',
          style:
              TypographyTokens.bodyMedium.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: SpacingTokens.md),
        Text(
          'You can revisit this guide anytime from Settings > About.',
          style:
              TypographyTokens.bodySmall.copyWith(color: colors.textTertiary),
        ),
      ]),
      action: _NextButton(label: 'Open DevLens', onPressed: onFinish),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return Row(children: [
      Icon(icon, size: 16, color: ColorTokens.accentPrimary),
      const SizedBox(width: SpacingTokens.sm),
      Text(label,
          style:
              TypographyTokens.bodyMedium.copyWith(color: colors.textPrimary)),
    ]);
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow(
      {required this.step, required this.label, required this.colors});
  final String step;
  final String label;
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: ColorTokens.accentPrimary,
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.center,
        child: Text(step,
            style: TypographyTokens.labelSmall.copyWith(color: Colors.white)),
      ),
      const SizedBox(width: SpacingTokens.sm),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Text(label,
              style: TypographyTokens.bodyMedium
                  .copyWith(color: colors.textPrimary)),
        ),
      ),
    ]);
  }
}

class _CodeBlock extends StatelessWidget {
  const _CodeBlock({required this.code, required this.colors});
  final String code;
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(SpacingTokens.md),
      decoration: BoxDecoration(
        color: colors.surface100,
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              code,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          ),
          IconButton(
            iconSize: 14,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
            icon: const Icon(Icons.copy_outlined),
            tooltip: 'Copy',
            onPressed: () => Clipboard.setData(ClipboardData(text: code)),
          ),
        ],
      ),
    );
  }
}

class _NativeTabsView extends StatefulWidget {
  const _NativeTabsView({required this.ip, required this.colors});
  final String ip;
  final DevLensColorExtension colors;

  @override
  State<_NativeTabsView> createState() => _NativeTabsViewState();
}

class _NativeTabsViewState extends State<_NativeTabsView> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final androidSnippet = '''// build.gradle (app)
dependencies {
    implementation 'io.devlens:devlens-android:0.1.0'
}

// Application.onCreate()
DevLensAndroid.init(
    context = this,
    config = DevLensConfig(
        host = "${widget.ip}",
        port = ${AppConfig.defaultWebSocketPort},
    )
)''';

    final iosSnippet = '''// Package.swift: add DevLens dependency

// AppDelegate.swift
import DevLens

DevLens.shared.initialize(
    config: DevLensConfig(
        host: "${widget.ip}",
        port: ${AppConfig.defaultWebSocketPort}
    )
)''';

    final snippet = _tab == 0 ? androidSnippet : iosSnippet;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        _TabChip(
            label: 'Android',
            active: _tab == 0,
            onTap: () => setState(() => _tab = 0)),
        const SizedBox(width: SpacingTokens.xs),
        _TabChip(
            label: 'iOS',
            active: _tab == 1,
            onTap: () => setState(() => _tab = 1)),
      ]),
      const SizedBox(height: SpacingTokens.sm),
      _CodeBlock(code: snippet, colors: widget.colors),
    ]);
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip(
      {required this.label, required this.active, required this.onTap});
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: active ? ColorTokens.accentPrimary : Colors.transparent,
          border: Border.all(
              color: active ? ColorTokens.accentPrimary : colors.border),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: TypographyTokens.labelSmall.copyWith(
            color: active ? Colors.white : colors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _NextButton extends StatelessWidget {
  const _NextButton({required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: ColorTokens.accentPrimary,
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
      ),
      child: Text(label),
    );
  }
}
