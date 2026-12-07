import 'package:material_ui/material_ui.dart';

import '../../design/theme.dart';
import '../../design/tokens.dart';

/// One field, one button-less commit: accepting the key is the flow, so the
/// field reports its own state instead of asking the reader to press again.
class KeyField extends StatelessWidget {
  const KeyField({
    super.key,
    required this.controller,
    required this.onSubmit,
    required this.status,
    this.busy = false,
    this.message,
  });

  final TextEditingController controller;
  final VoidCallback onSubmit;
  final KeyStatus status;
  final bool busy;

  /// Replaces the status line, for a reason the status alone cannot give.
  final String? message;

  @override
  Widget build(BuildContext context) {
    final k = DaylineTheme.colorsOf(context);
    final borderColor = switch (status) {
      KeyStatus.rejected => k.error,
      KeyStatus.stored => k.live,
      _ => Colors.transparent,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            color: k.surface,
            border: Border.all(color: borderColor, width: 1.5),
            borderRadius: BorderRadius.circular(Space.radius),
          ),
          padding: const EdgeInsets.symmetric(horizontal: Space.x4, vertical: Space.x3),
          child: TextField(
            controller: controller,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.visiblePassword,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => onSubmit(),
            cursorColor: k.accentInk,
            style: TextStyle(
              fontFamily: Type.family,
              fontSize: 13,
              letterSpacing: 0.6,
              color: k.ink,
            ),
            decoration: InputDecoration(
              border: InputBorder.none,
              isDense: true,
              hintText: 'paste your api ninjas key',
              hintStyle: TextStyle(fontFamily: Type.family, fontSize: 13, letterSpacing: 0.6, color: k.ink3),
            ),
          ),
        ),
        const SizedBox(height: Space.x2),
        Padding(
          padding: const EdgeInsets.only(left: Space.x1),
          child: Semantics(
          liveRegion: true,
          child: Text(
            busy ? _copy(status, busy) : (message ?? _copy(status, busy)),
            style: Type.label(status == KeyStatus.rejected ? k.error : k.ink3),
          ),
        ),
        ),
      ],
    );
  }

  String _copy(KeyStatus status, bool busy) {
    if (busy) return 'checking key…';
    return switch (status) {
      KeyStatus.empty => 'never leaves this device',
      KeyStatus.checking => 'checking key…',
      KeyStatus.stored => 'key stored and encrypted',
      KeyStatus.rejected => 'rejected. check the key and paste again',
    };
  }
}

enum KeyStatus { empty, checking, stored, rejected }