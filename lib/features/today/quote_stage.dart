import 'package:material_ui/material_ui.dart';

import '../../data/quote.dart';
import '../../design/components.dart';
import '../../design/grid_reveal.dart';
import '../../design/motion.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';

/// The reading surface: one quote, one primary action.
///
/// The quote answers the same gestures as onboarding: swipe it away for the
/// next one, double-tap it to keep it. The buttons below do the same for
/// anyone who does not swipe.
class QuoteStage extends StatelessWidget {
  const QuoteStage({
    super.key,
    required this.quote,
    required this.saved,
    required this.onNext,
    required this.onToggleSave,
    required this.entranceKey,
    this.loading = false,
  });

  final Quote? quote;
  final bool saved;
  final VoidCallback? onNext;
  final VoidCallback? onToggleSave;
  final Key entranceKey;

  /// A quote is being fetched: it dims until the reveal can run.
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final current = quote;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Space.gutter,
        Space.x2,
        Space.gutter,
        Space.x4,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onDoubleTap: onToggleSave,
              onHorizontalDragEnd: (details) {
                if ((details.primaryVelocity ?? 0) < -250) onNext?.call();
              },
              child: Semantics(
                liveRegion: true,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final body = AnimatedOpacity(
                      duration: Motion.change,
                      opacity: loading && current != null ? 0.4 : 1,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: Space.measure,
                          ),
                          child: current == null
                              ? const _LoadingLines()
                              : KeyedSubtree(
                                  key: entranceKey,
                                  child: _QuoteBody(
                                    quote: current,
                                    size: Type.quoteSize(
                                      current.text,
                                      available: constraints.maxHeight,
                                    ),
                                  ),
                                ),
                        ),
                      ),
                    );
                    // No quote yet: nothing to unveil.
                    return current == null
                        ? body
                        : GridRevealOn(
                            trigger: entranceKey,
                            columns: 5,
                            rows: 7,
                            child: body,
                          );
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: Space.x4),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: Space.measure),
              child: Row(
                children: [
                  IconToggle(
                    on: saved,
                    onTap: onToggleSave,
                    icon: Icons.bookmark_border_rounded,
                    iconOn: Icons.bookmark_rounded,
                    label: saved ? 'Saved, tap to remove' : 'Save this quote',
                  ),
                  const SizedBox(width: Space.x3),
                  Expanded(
                    child: PrimaryButton(
                      label: loading ? 'fetching' : 'new quote',
                      icon: Icons.arrow_forward_rounded,
                      busy: loading,
                      onPressed: onNext,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuoteBody extends StatelessWidget {
  const _QuoteBody({required this.quote, required this.size});

  final Quote quote;
  final double size;

  @override
  Widget build(BuildContext context) {
    final k = DaylineTheme.colorsOf(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FocusIn(
          duration: const Duration(milliseconds: 600),
          child: Text(
            '“',
            style: Type.mono(k.accent, size: 48).copyWith(height: 0.8),
          ),
        ),
        const SizedBox(height: Space.x4),
        Flexible(
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: FocusIn(
              delay: const Duration(milliseconds: 150),
              duration: const Duration(milliseconds: 1100),
              blur: 14,
              child: Text(quote.text, style: Type.quote(k.ink, size)),
            ),
          ),
        ),
        const SizedBox(height: Space.x6),
        FocusIn(
          delay: const Duration(milliseconds: 900),
          duration: const Duration(milliseconds: 700),
          blur: 4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(quote.attribution, style: Type.author(k.ink2)),
              if (quote.source != null) ...[
                const SizedBox(height: Space.x1),
                Text(quote.source!, style: Type.caption(k.ink3)),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _LoadingLines extends StatelessWidget {
  const _LoadingLines();

  @override
  Widget build(BuildContext context) {
    final k = DaylineTheme.colorsOf(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final width in const [0.92, 0.86, 0.6])
          Padding(
            padding: const EdgeInsets.only(bottom: Space.x3),
            child: FractionallySizedBox(
              widthFactor: width,
              child: Container(
                height: 14,
                decoration: BoxDecoration(
                  color: k.surface,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
