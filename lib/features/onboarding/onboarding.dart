import 'package:material_ui/material_ui.dart';

import '../../data/quotes_api.dart';
import '../../design/components.dart';
import '../../design/key_field.dart';
import '../../design/motion.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import 'onboarding_art.dart';

/// First run. One card at a time and no button: a drawing, a sentence, and a
/// horizontal swipe as the only way forward, so the flow reads as turning a
/// page rather than filling a form.
class Onboarding extends StatefulWidget {
  const Onboarding({
    super.key,
    required this.onConnect,
    required this.onSkip,
    required this.hasKey,
  });

  /// Called with a key; throws [ApiException] when the key is refused.
  final Future<void> Function(String key) onConnect;
  final VoidCallback onSkip;
  final bool hasKey;

  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> with SingleTickerProviderStateMixin {
  static const List<_Step> _steps = [
    _Step(
      scene: Scene.quote,
      line: 'one quote, when the day needs one.',
      detail: 'nine topics, one line at a time. tap the dot to keep what lands.',
    ),
    _Step(
      scene: Scene.day,
      line: 'at random times, a reminder worth opening.',
      detail: 'three a day, at hours you choose. the quote is the reminder.',
    ),
    _Step(
      scene: Scene.key,
      line: 'one key, and it reads.',
      detail: 'api ninjas keys are free. it is encrypted on this device only.',
    ),
  ];

  final PageController _pages = PageController();

  /// Nudges the swipe arrow a few times on each card, then lets it rest.
  late final AnimationController _nudge =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat(count: 3);

  final TextEditingController _controller = TextEditingController();
  int _step = 0;
  bool _busy = false;
  KeyStatus _status = KeyStatus.empty;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    _pages.dispose();
    _nudge.dispose();
    super.dispose();
  }

  /// The page position as a continuous number, so the progress and the
  /// cards both track the finger rather than jumping when the page lands.
  double get _position => _pages.hasClients && _pages.position.haveDimensions ? _pages.page ?? 0 : _step.toDouble();

  Future<void> _connect() async {
    final key = _controller.text.trim();
    if (key.isEmpty) {
      setState(() {
        _status = KeyStatus.rejected;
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
        _error = '${error.copy}. check it and paste again';
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final k = DaylineTheme.colorsOf(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    // A soft pool of light behind the sentence; the edges fall to the page.
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -0.05),
          radius: 0.9,
          colors: [Color.lerp(k.bg, k.accent, 0.07)!, k.bg],
        ),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) => PageView.builder(
                  key: const ValueKey('onboarding-pages'),
                  controller: _pages,
                  physics: _busy ? const NeverScrollableScrollPhysics() : const BouncingScrollPhysics(),
                  itemCount: _steps.length,
                  onPageChanged: (index) {
                    FocusScope.of(context).unfocus();
                    setState(() => _step = index);
                    _nudge.repeat(count: 3);
                  },
                  itemBuilder: (context, index) => AnimatedBuilder(
                    animation: _pages,
                    builder: (context, card) {
                      // 0 at rest, 1 a full page away: the card leaving dims
                      // and sinks back a little while it slides with the finger.
                      final d = (index - _position).abs().clamp(0.0, 1.0);
                      return Opacity(
                        opacity: 1 - d * 0.65,
                        child: Transform.scale(scale: 1 - d * 0.05, child: card),
                      );
                    },
                    child: _card(index, k, height: box.maxHeight),
                  ),
                ),
              ),
            ),
            if (!keyboard)
              Padding(
                padding: const EdgeInsets.fromLTRB(Space.gutter, Space.x2, Space.gutter, Space.x5),
                child: AnimatedBuilder(
                  animation: Listenable.merge([_pages, _nudge]),
                  builder: (context, _) => _Progress(
                    position: _position,
                    count: _steps.length,
                    nudge: _nudge.value,
                    colors: k,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _card(int index, DaylineColors k, {required double height}) {
    final step = _steps[index];
    // With the keyboard up the drawing gives its room to the field.
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
      // The scene starts at the same height on every card, so swiping never
      // makes the drawing jump: taller cards simply run further down.
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: height),
        child: Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: EdgeInsets.only(top: keyboard ? 0 : height * 0.1),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: Space.measure),
              child: _Scene(
                step: step,
                showArt: !keyboard,
                extra: index == _steps.length - 1 ? _keyStep(k) : const [],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _keyStep(DaylineColors k) => [
    const SizedBox(height: Space.x6),
    KeyField(
      controller: _controller,
      onSubmit: _connect,
      status: _status,
      busy: _busy,
      message: _error,
    ),
    const SizedBox(height: Space.x5),
    PrimaryButton(label: _busy ? 'checking' : 'connect', icon: Icons.arrow_forward_rounded, onPressed: _busy ? null : _connect),
    const SizedBox(height: Space.x2),
    TextButton(
      onPressed: _busy ? null : widget.onSkip,
      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
      child: Text('READ OFFLINE FOR NOW', style: Type.label(k.ink3)),
    ),
  ];
}

/// One card as a short film, about six seconds long, played once:
/// the lavender block settles, the brush draws the scene stroke by stroke,
/// the camera eases up off the drawing, and only then does the sentence
/// arrive, word by word. The detail and any field come last, quietly.
class _Scene extends StatefulWidget {
  const _Scene({required this.step, required this.showArt, required this.extra});

  final _Step step;
  final bool showArt;
  final List<Widget> extra;

  static const Duration length = Duration(milliseconds: 6200);

  @override
  State<_Scene> createState() => _SceneState();
}

class _SceneState extends State<_Scene> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: _Scene.length)..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final k = DaylineTheme.colorsOf(context);
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final step = widget.step;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, sentence) {
        final t = reduce ? 1.0 : _c.value;
        double span(double a, double b, [Curve curve = Curves.easeOutCubic]) =>
            curve.transform(((t - a) / (b - a)).clamp(0.0, 1.0));
        final arrive = span(0, 0.16);
        final draw = span(0.08, 0.5, Curves.linear);
        final camera = span(0.3, 0.52, Curves.easeInOutCubic);
        final after = span(0.74, 0.94);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.showArt) ...[
              ExcludeSemantics(
                child: Transform.translate(
                  offset: Offset(0, 64 * (1 - camera)),
                  child: Transform.scale(
                    scale: (0.94 + 0.06 * arrive) * (1.08 - 0.08 * camera),
                    child: Opacity(
                      opacity: arrive,
                      child: SizedBox(
                        width: 280,
                        child: Illustration(scene: step.scene, progress: draw),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: Space.x8 + Space.x2),
            ],
            // Room for two lines even when the sentence needs one, so the
            // words that follow never move the drawing above them.
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 74),
              child: Center(child: sentence!),
            ),
            const SizedBox(height: Space.x4),
            Opacity(
              opacity: after,
              child: Transform.translate(
                offset: Offset(0, 10 * (1 - after)),
                child: Column(
                  children: [
                    Text(step.detail, textAlign: TextAlign.center, style: Type.body(k.ink3)),
                    ...widget.extra,
                  ],
                ),
              ),
            ),
          ],
        );
      },
      child: StaggerText(
        text: step.line,
        delay: widget.showArt ? const Duration(milliseconds: 3000) : Duration.zero,
        stagger: const Duration(milliseconds: 130),
        wordDuration: const Duration(milliseconds: 1100),
        style: Type.display(k.ink, size: Type.displaySize(step.line)),
      ),
    );
  }
}

class _Step {
  const _Step({required this.scene, required this.line, required this.detail});

  final Scene scene;
  final String line;
  final String detail;
}

/// Where the reader is, and which way is forward. The marks stretch and
/// fill with the page position, so dragging halfway shows halfway; the count
/// and the nudging arrow say the same thing in words.
class _Progress extends StatelessWidget {
  const _Progress({required this.position, required this.count, required this.nudge, required this.colors});

  final double position;
  final int count;
  final double nudge;
  final DaylineColors colors;

  @override
  Widget build(BuildContext context) {
    final k = colors;
    final current = position.round().clamp(0, count - 1);
    final more = position < count - 1.5;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final push = reduce ? 0.0 : Curves.easeInOut.transform(nudge < 0.5 ? nudge * 2 : 2 - nudge * 2);
    return SizedBox(
      height: 32,
      child: Row(
        children: [
          Semantics(
            label: 'step ${current + 1} of $count',
            excludeSemantics: true,
            child: Row(
              children: [
                for (var i = 0; i < count; i++)
                  () {
                    final near = (1 - (position - i).abs()).clamp(0.0, 1.0);
                    return Container(
                      width: 8 + 24 * near,
                      height: 4,
                      margin: const EdgeInsets.only(right: 6),
                      decoration: BoxDecoration(
                        color: Color.lerp(k.line, k.accent, near),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    );
                  }(),
                const SizedBox(width: Space.x2),
                Text(
                  '${(current + 1).toString().padLeft(2, '0')} / ${count.toString().padLeft(2, '0')}',
                  style: Type.mono(k.ink3, size: 10, weight: FontWeight.w400),
                ),
              ],
            ),
          ),
          const Spacer(),
          AnimatedOpacity(
            duration: Motion.route,
            opacity: more ? 1 : 0,
            child: Row(
              children: [
                Text('SWIPE', style: Type.label(k.ink3)),
                const SizedBox(width: Space.x2),
                Transform.translate(
                  offset: Offset(6 * push, 0),
                  child: Icon(Icons.arrow_forward_rounded, size: 16, color: k.accent),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
