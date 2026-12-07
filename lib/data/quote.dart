
/// One quote, identified by its text and author rather than by the provider's
/// id, so the same line read from the API, from the offline set, or from the
/// cache lands on the same saved entry and the same widget slot.
class Quote {
  const Quote({required this.text, required this.author, this.source, this.topic});

  final String text;
  final String author;
  final String? source;
  final String? topic;

  String get id => quoteId(text, author);

  String get attribution => '— $author';

  Map<String, Object?> toJson() => {
        'text': text,
        'author': author,
        if (source != null) 'source': source,
        if (topic != null) 'topic': topic,
      };

  static Quote? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final text = _first(raw, const ['quote', 'text']);
    final author = _first(raw, const ['author']);
    if (text.isEmpty || author.isEmpty) return null;
    final source = _first(raw, const ['work', 'source']);
    final topic = _topicOf(raw);
    return Quote(
      text: text,
      author: author,
      source: source.isEmpty ? null : source,
      topic: topic.isEmpty ? null : topic,
    );
  }

  @override
  bool operator ==(Object other) => other is Quote && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => '$text — $author';
}

/// Stable 64-bit FNV-1a fingerprint. Used only to compare quotes, never for
/// security, so a local hash keeps the app dependency-free.
/// The provider speaks `quote`, `work` and `categories`; the cache speaks
/// `text`, `source` and `topic`. Both shapes are accepted so a stored quote
/// outlives a provider revision.
String _first(Map<dynamic, dynamic> raw, List<String> keys) {
  for (final key in keys) {
    final value = raw[key];
    if (value is String && value.trim().isNotEmpty) return value.trim();
  }
  return '';
}

String _topicOf(Map<dynamic, dynamic> raw) {
  final direct = _first(raw, const ['topic']);
  if (direct.isNotEmpty) return direct;
  final categories = raw['categories'];
  if (categories is List) {
    for (final entry in categories) {
      if (entry is String && daylineTopics.contains(entry)) return entry;
    }
    for (final entry in categories) {
      if (entry is String && entry.trim().isNotEmpty) return entry.trim();
    }
  }
  return '';
}
String quoteId(String text, String author) {
  final normalised = '${text.trim().toLowerCase()}::${author.trim().toLowerCase()}';
  var hash = 0xcbf29ce484222325;
  for (final unit in normalised.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x100000001b3) & 0xFFFFFFFFFFFFFFFF;
  }
  return hash.toRadixString(16).padLeft(16, '0');
}

const List<String> daylineTopics = [
  'wisdom',
  'philosophy',
  'life',
  'truth',
  'success',
  'time',
  'freedom',
  'death',
  'leadership',
];

/// Shipped offline set. It keeps the app useful before the key is pasted and
/// whenever the network or the daily quota fails.
const List<Quote> offlineQuotes = [
  Quote(
    text: 'You have power over your mind — not outside events. Realize this, and you will find strength.',
    author: 'Marcus Aurelius',
    source: 'Meditations',
    topic: 'philosophy',
  ),
  Quote(text: 'The unexamined life is not worth living.', author: 'Socrates', topic: 'wisdom'),
  Quote(
    text: 'He who has a why to live can bear almost any how.',
    author: 'Friedrich Nietzsche',
    source: 'Twilight of the Idols',
    topic: 'life',
  ),
  Quote(
    text: 'Time is the scarcest resource, and unless it is managed, nothing else can be managed.',
    author: 'Peter Drucker',
    source: 'The Effective Executive',
    topic: 'time',
  ),
  Quote(
    text: 'To be yourself in a world that is constantly trying to make you something else is the greatest accomplishment.',
    author: 'Ralph Waldo Emerson',
    topic: 'freedom',
  ),
  Quote(
    text: 'Truth is not what you want it to be; it is what it is, and you must bend to its power or live a lie.',
    author: 'Miyamoto Musashi',
    source: 'The Book of Five Rings',
    topic: 'truth',
  ),
  Quote(
    text: 'The only way to do great work is to love what you do.',
    author: 'Steve Jobs',
    topic: 'success',
  ),
  Quote(
    text: 'A leader is one who knows the way, goes the way, and shows the way.',
    author: 'John C. Maxwell',
    topic: 'leadership',
  ),
  Quote(
    text: 'It is not death that a man should fear, but he should fear never beginning to live.',
    author: 'Marcus Aurelius',
    source: 'Meditations',
    topic: 'death',
  ),
  Quote(
    text: 'The impediment to action advances action. What stands in the way becomes the way.',
    author: 'Marcus Aurelius',
    source: 'Meditations',
    topic: 'wisdom',
  ),
];
