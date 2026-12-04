import 'package:material_ui/material_ui.dart';

import '../../data/quote.dart';
import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';

/// The vault. Rows, newest first; a quote opens on the reading surface.
class SavedList extends StatelessWidget {
  const SavedList({super.key, required this.quotes, required this.onOpen, required this.onRemove});

  final List<Quote> quotes;
  final ValueChanged<Quote> onOpen;
  final ValueChanged<Quote> onRemove;

  @override
  Widget build(BuildContext context) {
    final k = SophiaTheme.colorsOf(context);
    if (quotes.isEmpty) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: Space.measure),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('nothing kept yet', style: Type.heading(k.ink)),
              const SizedBox(height: Space.x3),
              Text(
                'the dot on the reading surface keeps a quote here. it stays on this device.',
                style: Type.body(k.ink2),
              ),
            ],
          ),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(Space.gutter, Space.x2, Space.gutter, Space.x4),
      itemCount: quotes.length,
      separatorBuilder: (context, index) => const Hairline(),
      itemBuilder: (context, index) {
        final quote = quotes[index];
        return SavedRow(
          quote: quote,
          index: index,
          onOpen: () => onOpen(quote),
          onRemove: () => onRemove(quote),
        );
      },
    );
  }
}

class SavedRow extends StatelessWidget {
  const SavedRow({super.key, required this.quote, required this.index, required this.onOpen, required this.onRemove});

  final Quote quote;
  final int index;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final k = SophiaTheme.colorsOf(context);
    return Semantics(
      button: true,
      label: '${quote.text} ${quote.attribution}',
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.x4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2, right: Space.x3),
                child: Text(
                  (index + 1).toString().padLeft(2, '0'),
                  style: Type.mono(k.ink3, size: 9),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      quote.text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Type.quote(k.ink, 13.5).copyWith(height: 1.45),
                    ),
                    const SizedBox(height: Space.x1),
                    Text(quote.attribution, style: Type.author(k.ink3)),
                  ],
                ),
              ),
              _RemoveButton(onTap: onRemove, label: 'remove ${quote.author}', colors: k),
            ],
          ),
        ),
      ),
    );
  }
}

class _RemoveButton extends StatelessWidget {
  const _RemoveButton({required this.onTap, required this.label, required this.colors});

  final VoidCallback onTap;
  final String label;
  final SophiaColors colors;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Space.radius),
        child: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          child: Text('×', style: TextStyle(fontFamily: Type.family, fontSize: 15, color: colors.ink3)),
        ),
      ),
    );
  }
}