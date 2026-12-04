import 'package:material_ui/material_ui.dart';

import '../../data/quote.dart';
import '../../design/components.dart';
import '../../design/motion.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';

/// The reading surface: one quote, one primary action.
///
/// The topic, the provider id and the work title are deliberately absent so
/// nothing competes with the sentence.
class QuoteStage extends StatelessWidget {
  const QuoteStage({
    super.key,
    required this.quote,
    required this.saved,
    required this.onNext,
    required this.onToggleSave,
    required this.entranceKey,
  });

  final Quote? quote;
  final bool saved;
  final VoidCallback? onNext;
  final VoidCallback? onToggleSave;
  final Key entranceKey;

  @override
  Widget build(BuildContext context) {
    final current = quote;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.gutter, Space.x4, Space.gutter, Space.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final height = constraints.maxHeight;
                  return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: Space.measure),
                  child: current == null
                      ? const _LoadingLines()
                      : WordRise(
                          key: entranceKey,
                          child: _QuoteBody(
                            quote: current,
                            size: Type.quoteSize(current.text, available: height),
                          ),
                        ),
                ),
              );
                },
              ),
            ),
          ),
          const SizedBox(height: Space.x4),
          Center(
            child: ActionBlock(
              label: 'new quote',
              onPressed: onNext,
              onToggleSave: onToggleSave,
              saved: saved,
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
    final k = SophiaTheme.colorsOf(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: Space.x3),
          child: Text(
            '“',
            style: TextStyle(
              fontFamily: Type.family,
              fontSize: 30,
              height: 1,
              fontWeight: FontWeight.w700,
              color: k.accent,
            ),
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: Text(quote.text, style: Type.quote(k.ink, size)),
          ),
        ),
        const SizedBox(height: Space.x5),
        Text(quote.attribution, style: Type.author(k.ink2)),
      ],
    );
  }
}

class _LoadingLines extends StatelessWidget {
  const _LoadingLines();

  @override
  Widget build(BuildContext context) {
    final k = SophiaTheme.colorsOf(context);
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
                  color: k.ink3.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(Space.radius),
                ),
              ),
            ),
          ),
      ],
    );
  }
}