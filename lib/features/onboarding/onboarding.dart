import 'package:material_ui/material_ui.dart';

import '../../data/quotes_api.dart';
import '../../design/key_field.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';

/// First run. Three steps, one artifact each: the pitch, the sentence, the key.
class Onboarding extends StatefulWidget {
  const Onboarding({
    super.key,
    required this.onConnect,
    required this.onSkip,
    required this.hasKey,
  });

  /// Called with a validated key.
  final Future<void> Function(String key) onConnect;
  final VoidCallback onSkip;
  final bool hasKey;

  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  final TextEditingController _controller = TextEditingController();
  int _step = 0;
  bool _busy = false;
  KeyStatus _status = KeyStatus.empty;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _advance() => setState(() => _step = (_step + 1).clamp(0, 2));

  Future<void> _connect() async {
    final key = _controller.text.trim();
    if (key.isEmpty) {
      setState(() {
        _status = KeyStatus.empty;
        _error = 'paste the key first, or read offline for now';
      });
      return;
    }
    setState(() {
      _busy = true;
      _status = KeyStatus.checking;
      _error = null;
    });
    try {
      await widget.onConnect(key);
      if (mounted) setState(() => _status = KeyStatus.stored);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _status = KeyStatus.rejected;
        _error = error.failure == ApiFailure.network
            ? 'network refused the check. save any key and retry later'
            : error.copy;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final k = SophiaTheme.colorsOf(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Space.gutter, Space.x6, Space.gutter, Space.x6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _StepMark(index: _step, colors: k),
            const SizedBox(height: Space.x8),
            Expanded(
              child: AnimatedSwitcher(
                duration: Motion.route,
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween(begin: const Offset(0, 0.04), end: Offset.zero).animate(animation),
                    child: child,
                  ),
                ),
                child: KeyedSubtree(
                  key: ValueKey(_step),
                  child: _step == 2 ? _keyStep(k) : _pitchStep(k),
                ),
              ),
            ),
            const SizedBox(height: Space.x6),
            _primary(k),
          ],
        ),
      ),
    );
  }

  Widget _pitchStep(SophiaColors k) {
    final first = _step == 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(first ? 'one quote,' : 'at random times,', style: Type.heading(k.ink)),
        Text(first ? 'when the day needs one.' : 'a reminder worth opening.', style: Type.heading(k.ink)),
        const SizedBox(height: Space.x6),
        Text(
          first
              ? 'pull from nine topics. keep what lands. read it again whenever you open your phone.'
              : 'three times a day, at hours you choose. each reminder is the quote itself.',
          style: Type.body(k.ink2),
        ),
      ],
    );
  }

  Widget _keyStep(SophiaColors k) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('connect a key', style: Type.heading(k.ink)),
        const SizedBox(height: Space.x3),
        Text(
          'ninjas api keys are free. sign in, copy the key, paste it here. it is encrypted on this device only.',
          style: Type.body(k.ink2),
        ),
        const SizedBox(height: Space.x6),
        KeyField(
          controller: _controller,
          onSubmit: _connect,
          status: _status,
          busy: _busy,
        ),
        if (_error != null) ...[
          const SizedBox(height: Space.x2),
          Semantics(
            liveRegion: true,
            child: Text(_error!, style: Type.body(k.accentInk)),
          ),
        ],
      ],
    );
  }

  Widget _primary(SophiaColors k) {
    final label = switch (_step) {
      0 => 'begin',
      1 => 'continue',
      _ => 'open sophia',
    };
    final onTap = _step == 2 ? _connect : _advance;
    return InkWell(
      onTap: widget.hasKey ? widget.onSkip : onTap,
      child: Container(
        height: 60,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: k.btn, borderRadius: BorderRadius.circular(Space.radius)),
        child: Text(label.toUpperCase(), style: Type.action(k.btnInk)),
      ),
    );
  }
}

class _StepMark extends StatelessWidget {
  const _StepMark({required this.index, required this.colors});

  final int index;
  final SophiaColors colors;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < 3; i++)
          AnimatedContainer(
            duration: Motion.route,
            width: i == index ? 18 : 6,
            height: 2,
            margin: const EdgeInsets.only(right: 6),
            color: i <= index ? colors.accentInk : colors.line,
          ),
      ],
    );
  }
}