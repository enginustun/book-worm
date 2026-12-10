/// Canlı OCR'da kareden kareye oynayan satırları süzer: bir satır, son
/// [window] analizin en az [minVotes] tanesinde görüldüyse gösterilir.
class StableText {
  StableText({this.window = 3, this.minVotes = 2});

  final int window;
  final int minVotes;
  final _history = <List<String>>[];

  static String _key(String line) =>
      line.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();

  /// Yeni karenin satırlarını ekler, sabitlenmiş metni döndürür.
  String add(List<String> lines) {
    _history.add(lines.where((l) => _key(l).isNotEmpty).toList());
    if (_history.length > window) _history.removeAt(0);
    final counts = <String, int>{};
    for (final frame in _history) {
      for (final key in frame.map(_key).toSet()) {
        counts[key] = (counts[key] ?? 0) + 1;
      }
    }
    final needed = _history.length < minVotes ? _history.length : minVotes;
    // Sıra ve yazım en son kareden gelir.
    return _history.last
        .where((l) => (counts[_key(l)] ?? 0) >= needed)
        .join('\n');
  }

  void clear() => _history.clear();
}
