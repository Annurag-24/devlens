import 'package:flutter/material.dart';
import '../../theme/tokens/color_tokens.dart';

enum DlConnectionStatus { connected, disconnected, connecting, error }

class DlStatusDot extends StatelessWidget {
  const DlStatusDot({super.key, required this.status, this.showLabel = false});

  final DlConnectionStatus status;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final dot = Container(
      width: 7,
      height: 7,
      decoration: BoxDecoration(
        color: _color,
        shape: BoxShape.circle,
      ),
    );

    if (!showLabel) return dot;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        dot,
        const SizedBox(width: 6),
        Text(
          _label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w400),
        ),
      ],
    );
  }

  Color get _color {
    switch (status) {
      case DlConnectionStatus.connected:
        return ColorTokens.accentSuccess;
      case DlConnectionStatus.disconnected:
        return ColorTokens.textTertiaryLight;
      case DlConnectionStatus.connecting:
        return ColorTokens.accentWarning;
      case DlConnectionStatus.error:
        return ColorTokens.accentDanger;
    }
  }

  String get _label {
    switch (status) {
      case DlConnectionStatus.connected:
        return 'Connected';
      case DlConnectionStatus.disconnected:
        return 'Disconnected';
      case DlConnectionStatus.connecting:
        return 'Connecting…';
      case DlConnectionStatus.error:
        return 'Error';
    }
  }
}
