import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/quote.dart';
import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../onboarding/onboarding_art.dart';

/// The vault. Newest first; tap a quote to read it again, swipe it away to
/// let it go, with a few seconds to take that back.
class SavedList extends StatefulWidget {
  const SavedList({
    super.key,
    required this.quotes,
    required this.onOpen,
    required this.onRemove,
    required this.onRestore,
  });

  final List<Quote> quotes;
  final ValueChanged<Quote> onOpen;
  final ValueChanged<Quote> onRemove;
  final ValueChanged<Quote> onRestore;

  @override
  State<SavedList> createState() => _SavedListState();
}

class _SavedListState extends State<SavedList> {
  Quote? _removed;
  Timer? _undo;

  @override
  void dispose() {
    _undo?.cancel();
    super.dispose();
  }

  void _remove(Quote quote) {
    widget.onRemove(quote);
    _undo?.cancel();
    setState(() => _removed = quote);
    _undo = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _removed = null);
    });
  }

  void _restore() {
    final quote = _removed;
    if (quote == null) return;
    _undo?.cancel();
    widget.onRestore(quote);
    setState(() => _removed = null);
  }

  @override
  Widget build(BuildContext context) {
    // The store persists before it notifies; hide the swiped row right away.
    final quotes = [for (final q in widget.quotes) if (q.id != _removed?.id) q];
    return Stack(
      children: [
        if (quotes.isEmpty)
          const _Empty()
        else
          ListView.builder(
            padding: const EdgeInsets.fromLTRB(Space.gutter, Space.x4, Space.gutter, 96),
            itemCount: quotes.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return ScreenTitle('saved', trailing: '${quotes.length}');
              }
              final quote = quotes[index - 1];
              return Padding(
                padding: const EdgeInsets.only(bottom: Space.x3),
                child: SavedRow(
                  key: ValueKey(quote.id),
                  quote: quote,
                  onOpen: () => widget.onOpen(quote),
                  onRemove: () => _remove(quote),
                ),
              );
            },
          ),
        Positioned(
          left: Space.gutter,
          right: Space.gutter,
          bottom: Space.x4,
          child: AnimatedSwitcher(
            duration: Motion.route,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween(begin: const Offset(0, 0.4), end: Offset.zero).animate(animation),
                child: child,
              ),
            ),
            child: _removed == null ? const SizedBox.shrink() : _UndoBar(onUndo: _restore),
          ),
        ),
      ],
    );
  }
}

class SavedRow extends StatelessWidget {
  const SavedRow({super.key, required this.quote, required this.onOpen, required this.onRemove});

  final Quote quote;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final k = DaylineTheme.colorsOf(context);
    return Dismissible(
      key: ValueKey('dismiss-${quote.id}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onRemove(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: Space.x6),
        decoration: BoxDecoration(
          color: k.error.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(Space.radius),
        ),
        child: Icon(Icons.delete_outline_rounded, color: k.error),
      ),
      child: Semantics(
        button: true,
        label: '${quote.text} ${quote.attribution}',
        customSemanticsActions: {const CustomSemanticsAction(label: 'Remove'): onRemove},
        excludeSemantics: true,
        child: Material(
          color: k.surface,
          borderRadius: BorderRadius.circular(Space.radius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onOpen,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Space.x4, Space.x4, Space.x4, Space.x4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(width: 3, height: 40, margin: const EdgeInsets.only(top: 3, right: Space.x3), color: k.accent),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          quote.text,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: Type.quote(k.ink, 14).copyWith(height: 1.5, letterSpacing: -0.2),
                        ),
                        const SizedBox(height: Space.x2),
                        Text(quote.attribution, style: Type.caption(k.ink3)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _UndoBar extends StatelessWidget {
  const _UndoBar({required this.onUndo});

  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final k = DaylineTheme.colorsOf(context);
    return Semantics(
      liveRegion: true,
      child: Material(
        color: k.ink,
        borderRadius: BorderRadius.circular(Space.radius),
        child: SizedBox(
          height: 52,
          child: Row(
            children: [
              const SizedBox(width: Space.x4),
              Expanded(child: Text('quote removed', style: Type.body(k.bg))),
              TextButton(
                onPressed: onUndo,
                style: TextButton.styleFrom(foregroundColor: k.accent, minimumSize: const Size(64, 48)),
                child: Text('UNDO', style: Type.label(k.accent)),
              ),
              const SizedBox(width: Space.x2),
            ],
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final k = DaylineTheme.colorsOf(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: Space.measure),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ExcludeSemantics(
                child: SizedBox(width: 200, child: Illustration(scene: Scene.quote, progress: 1)),
              ),
              const SizedBox(height: Space.x8),
              Text('nothing kept yet', style: Type.heading(k.ink), textAlign: TextAlign.center),
              const SizedBox(height: Space.x3),
              Text(
                'tap the bookmark under a quote, or double-tap the quote itself. it stays on this device.',
                style: Type.body(k.ink3),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
