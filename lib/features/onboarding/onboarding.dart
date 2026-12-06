import 'package:material_ui/material_ui.dart';

import '../../data/quotes_api.dart';
import '../../design/components.dart';
import '../../design/key_field.dart';
import '../../design/motion.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';

/// First run. The sentence is the screen: it sits in the middle, it is the
/// largest thing on the page, and it arrives word by word in reading order.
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
  static const List<_Step> _steps = [
    _Step(
      line: 'one quote, when the day needs one.',
      detail: 'nine topics, one line at a time. keep what lands.',
      action: 'begin',
    ),
    _Step(
      line: 'at random times, a reminder worth opening.',
      detail: 'three a day, at hours you choose. the quote is the reminder.',
      action: 'continue',
    ),
    _Step(
      line: 'one key, and it reads.',
      detail: 'api ninjas keys are free. it is encrypted on this device only.',
      action: 'open sophia',
    ),
  ];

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

  void _advance() => setState(() => _step = (_step + 1).clamp(0, _steps.length - 1));

  Future<void> _connect() async {
    final key = _controller.text.trim();
    if (key.isEmpty) {
      setState(() {
        _status = KeyStatus.empty;
        _error = 'paste the key, or read offline for now';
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
    final step = _steps[_step];
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Space.gutter, Space.x4, Space.gutter, Space.x6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _StepMark(index: _step, count: _steps.length, colors: k),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: Space.measure + 40),
                  child: AnimatedSwitcher(
                    duration: Motion.route,
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    // Out and in overlap, so the next sentence starts arriving
                    // while the old one is still leaving.
                    layoutBuilder: (current, previous) => Stack(
                      alignment: Alignment.center,
                      children: [...previous, ?current],
                    ),
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(
                        scale: Tween(begin: 0.985, end: 1.0).animate(animation),
                        child: child,
                      ),
                    ),
                    child: KeyedSubtree(
                      key: ValueKey(_step),
                      child: _stepBody(step, k),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: Space.x4),
            ActionBar(
              label: step.action,
              onPressed: _busy ? null : (_step == 2 ? _connect : _advance),
            ),
            if (_step < 2) ...[
              const SizedBox(height: Space.x3),
              Center(
                child: Semantics(
                  button: true,
                  child: InkWell(
                    onTap: widget.onSkip,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Space.x3, vertical: Space.x2),
                      child: Text('read offline for now', style: Type.label(k.ink3)),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _stepBody(_Step step, SophiaColors k) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        StaggerText(
          // Remounts per step, so the words animate again on every arrival.
          key: ValueKey(step.line),
          text: step.line,
          style: Type.display(k.ink, size: Type.displaySize(step.line)),
        ),
        const SizedBox(height: Space.x5),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: Space.measure),
          child: Text(step.detail, textAlign: TextAlign.center, style: Type.body(k.ink3)),
        ),
        if (_step == 2) ...[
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
              child: Text(_error!, textAlign: TextAlign.center, style: Type.body(k.accentInk)),
            ),
          ],
        ],
      ],
    );
  }
}

class _Step {
  const _Step({required this.line, required this.detail, required this.action});

  final String line;
  final String detail;
  final String action;
}

class _StepMark extends StatelessWidget {
  const _StepMark({required this.index, required this.count, required this.colors});

  final int index;
  final int count;
  final SophiaColors colors;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: Motion.route,
            curve: Curves.easeOut,
            width: i == index ? 18 : 6,
            height: 2,
            margin: const EdgeInsets.only(right: 6),
            color: i <= index ? colors.accentInk : colors.line,
          ),
      ],
    );
  }
}
