import '../models/history_models.dart';

/// Whether [clip] was listed for [search] without its text containing the
/// words typed: a spelling variant or, with a meaning-based search module,
/// a clip of similar meaning.
///
/// Every query word must start a word of the clip's text, as the text index
/// matches it, ignoring case and accents. A clip whose text cannot prove
/// that either way (cut off, hidden, or not text) is never called similar.
bool historyClipIsSimilarMatch(HistoryClip clip, String search) {
  final words = _words(search);
  if (words.isEmpty ||
      clip.truncated ||
      clip.masked ||
      !clip.contentKind.isTextual ||
      clip.preview.isEmpty) {
    return false;
  }
  final candidates = _words(clip.preview);
  return !words.every(
    (word) => candidates.any((candidate) => candidate.startsWith(word)),
  );
}

List<String> _words(String text) => [
  for (final match in _wordPattern.allMatches(text.toLowerCase()))
    _unaccent(match.group(0)!),
];

final _wordPattern = RegExp(r'[\p{L}\p{N}]+', unicode: true);

const _accents = {
  'àáâãäåāăą': 'a',
  'çćĉċč': 'c',
  'ďđ': 'd',
  'èéêëēĕėęě': 'e',
  'ĝğġģ': 'g',
  'ìíîïĩīĭįı': 'i',
  'ĵ': 'j',
  'ķ': 'k',
  'ĺļľł': 'l',
  'ñńņň': 'n',
  'òóôõöøōŏő': 'o',
  'ŕŗř': 'r',
  'śŝşš': 's',
  'ţťŧ': 't',
  'ùúûüũūŭůűų': 'u',
  'ŵ': 'w',
  'ýÿŷ': 'y',
  'źżž': 'z',
};

final _accentFold = {
  for (final entry in _accents.entries)
    for (final rune in entry.key.runes) String.fromCharCode(rune): entry.value,
};

final _accentPattern = RegExp('[${_accents.keys.join()}]');

String _unaccent(String word) => word.replaceAllMapped(
  _accentPattern,
  (match) => _accentFold[match.group(0)]!,
);
