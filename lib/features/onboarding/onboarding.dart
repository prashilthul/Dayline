import 'package:material_ui/material_ui.dart';

import '../../data/quotes_api.dart';
import '../../design/key_field.dart';
import '../../design/motion.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';

/// First run. One card at a time and no button: the sentence is the screen and
/// a horizontal swipe is the only way forward, so the flow reads as turning a
/// page rather than filling a form.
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

class _OnboardingState extends State<Onboarding> with SingleTickerProviderStateMixin {
  static const List<_Step> _steps = [
    _Step(
      line: 'one quote, when the day needs one.',
      detail: 'nine topics, one line at a time. keep what lands.',
    ),
    _Step(
      line: 'at random times, a reminder worth opening.',
      detail: 'three a day, at hours you choose. the quote is the reminder.',
    ),
    _Step(
      line: 'one key, and it reads.',
      detail: 'api ninjas keys are free. it is encrypted on this device only.',
    ),
  ];

  /// Runs from -1 (the card before) through 0 (resting) to 1 (the card after),
  /// so a back swipe is the same animation in the other direction.
  late final AnimationController _turn = AnimationController(
    vsync: this,
    duration: Motion.turn,
    lowerBound: -1,
    upperBound: 1,
    value: 0,
  );

  final TextEditingController _controller = TextEditingController();
  int _step = 0;
  bool _touched = false;
  bool _busy = false;
  KeyStatus _status = KeyStatus.empty;
  String? _error;

  bool get _last => _step == _steps.length - 1;
  bool get _canForward => !_last && !_busy;
  bool get _canBack => _step > 0 && !_busy;

  @override
  void dispose() {
    _controller.dispose();
    _turn.dispose();
    super.dispose();
  }

  // Raw pointers rather than a drag gesture: the key field's own gesture
  // recognisers would win the arena over the page, so swiping back across the
  // field would do nothing.
  int? _pointer;
  double _pointerStart = 0;
  double _pageStart = 0;
  bool _dragging = false;

  void _down(PointerDownEvent event) {
    if (_busy || _pointer != null) return;
    _pointer = event.pointer;
    _pointerStart = event.position.dx;
    _pageStart = _turn.value;
    _dragging = false;
  }

  /// The card follows the finger, so the turn is a move and not an effect.
  void _move(PointerMoveEvent event) {
    if (event.pointer != _pointer) return;
    final dx = event.position.dx - _pointerStart;
    if (!_dragging && dx.abs() < 10) return;
    _dragging = true;
    final width = MediaQuery.sizeOf(context).width;
    var next = (_pageStart - dx / width).clamp(-1.0, 1.0);
    if ((next > 0 && !_canForward) || (next < 0 && !_canBack)) next = 0;
    if (!_touched && next.abs() > 0.02) setState(() => _touched = true);
    if (next != _turn.value) _turn.value = next;
  }

  void _release(PointerEvent event) {
    if (event.pointer != _pointer) return;
    _pointer = null;
    if (_dragging) {
      _dragging = false;
      _settle();
    }
  }

  Future<void> _commit(int direction) async {
    if ((direction > 0 && !_canForward) || (direction < 0 && !_canBack)) return;
    final remaining = (direction - _turn.value).abs().clamp(0.0, 1.0);
    await _turn.animateTo(direction.toDouble(), duration: Motion.turn * remaining);
    if (!mounted) return;
    setState(() {
      _step += direction;
      _turn.value = 0;
    });
  }

  Future<void> _settle() async {
    final v = _turn.value;
    if (v > 0.32 && _canForward) {
      await _commit(1);
    } else if (v < -0.32 && _canBack) {
      await _commit(-1);
    } else {
      await _turn.animateTo(0, duration: Motion.turn * v.abs());
    }
  }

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
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Space.gutter, Space.x4, Space.gutter, Space.x5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _StepMark(index: _step, count: _steps.length, colors: k),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) => Semantics(
                  onIncrease: _canForward ? () => _commit(1) : null,
                  onDecrease: _canBack ? () => _commit(-1) : null,
                  label: 'onboarding, card ${_step + 1} of ${_steps.length}',
                  child: Listener(
                    key: const ValueKey('onboarding-pages'),
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: _down,
                    onPointerMove: _move,
                    onPointerUp: _release,
                    onPointerCancel: _release,
                    child: AnimatedBuilder(
                      animation: _turn,
                      builder: (context, _) => _pages(box.maxWidth, box.maxHeight, k),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pages(double width, double height, SophiaColors k) {
    final t = _turn.value;
    final direction = t < 0 ? -1 : 1;
    final neighbor = _step + direction;
    final hasNeighbor = t.abs() > 0.001 && neighbor >= 0 && neighbor < _steps.length;
    final shift = width * 0.2;
    return Stack(
      children: [
        if (hasNeighbor)
          Positioned.fill(
            child: IgnorePointer(
              child: Opacity(
                opacity: t.abs(),
                child: Transform.translate(
                  offset: Offset(direction * shift * (1 - t.abs()), 0),
                  child: _card(_steps[neighbor], k, height: height, live: false),
                ),
              ),
            ),
          ),
        Positioned.fill(
          child: Opacity(
            opacity: (1 - t.abs()).clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(-shift * t, 0),
              child: _card(_steps[_step], k, height: height, live: true),
            ),
          ),
        ),
      ],
    );
  }

  Widget _card(_Step step, SophiaColors k, {required double height, required bool live}) {
    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: height),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: Space.measure + 40),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  StaggerText(
                    // Remounts when the card lands, so the words arrive after
                    // the page has turned rather than during the drag.
                    key: ValueKey(step.line),
                    text: step.line,
                    style: Type.display(k.ink, size: Type.displaySize(step.line)),
                  ),
                  const SizedBox(height: Space.x5),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: Space.measure),
                    child: Text(
                      step.detail,
                      textAlign: TextAlign.center,
                      style: Type.body(k.ink3),
                    ),
                  ),
                  if (live && _last) ..._keyStep(k) else if (live && _step == 0) ..._swipeHint(k),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _keyStep(SophiaColors k) => [
    const SizedBox(height: Space.x6),
    KeyField(controller: _controller, onSubmit: _connect, status: _status, busy: _busy),
    if (_error != null) ...[
      const SizedBox(height: Space.x2),
      Semantics(
        liveRegion: true,
        child: Text(_error!, textAlign: TextAlign.center, style: Type.body(k.accentInk)),
      ),
    ],
    const SizedBox(height: Space.x2),
    Semantics(
      button: true,
      child: InkWell(
        onTap: widget.onSkip,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.x3, vertical: Space.x2),
          child: Text('read offline for now', style: Type.label(k.ink3)),
        ),
      ),
    ),
  ];

  List<Widget> _swipeHint(SophiaColors k) => [
    const SizedBox(height: Space.x8),
    AnimatedOpacity(
      duration: Motion.route,
      opacity: _touched ? 0 : 1,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('swipe', style: Type.label(k.ink3)),
          const SizedBox(width: Space.x1),
          Text('→', style: Type.label(k.accentInk)),
        ],
      ),
    ),
  ];
}

class _Step {
  const _Step({required this.line, required this.detail});

  final String line;
  final String detail;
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
