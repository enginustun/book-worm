import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import 'lemmatizer.dart';

/// Sözlükte bir kelimenin bir sözcük türündeki kaydı.
class DictEntry {
  const DictEntry({
    required this.word,
    required this.pos,
    this.ipa,
    this.meanings = const [],
    this.glosses = const [],
  });

  final String word;

  /// noun, verb, adj, adv...
  final String pos;
  final String? ipa;

  /// Hedef dildeki anlamlar (her biri bir anlam grubu).
  final List<String> meanings;

  /// Kitap dilinde (İngilizce) kısa tanımlar.
  final List<String> glosses;
}

class DictExample {
  const DictExample(this.source, this.target);

  final String source;
  final String target;
}

class DictResult {
  const DictResult({
    required this.query,
    required this.lemma,
    required this.entries,
    required this.examples,
  });

  /// Dokunulan kelime.
  final String query;

  /// Bulunan kök (çekimsizse sorguyla aynı).
  final String lemma;
  final List<DictEntry> entries;
  final List<DictExample> examples;

  bool get isEmpty => entries.isEmpty;
}

/// Gömülü, salt okunur İngilizce → Türkçe sözlük
/// (assets/dict/en_tr.sqlite, scripts/build_dictionary.py ile üretilir).
class Dictionary {
  Dictionary(this._db);

  final Database _db;

  static const asset = 'assets/dict/en_tr.sqlite';

  /// Varlık dosyasını ilk açılışta (ya da sürümü değişince) uygulama
  /// klasörüne kopyalar ve açar.
  static Future<Dictionary> open() async {
    final dir = await getApplicationSupportDirectory();
    final file = File(p.join(dir.path, 'en_tr.sqlite'));
    final data = await rootBundle.load(asset);
    if (!file.existsSync() || file.lengthSync() != data.lengthInBytes) {
      await file.parent.create(recursive: true);
      await file.writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        flush: true,
      );
    }
    return Dictionary(sqlite3.open(file.path, mode: OpenMode.readOnly));
  }

  /// Testler için doğrudan bir dosyadan.
  factory Dictionary.file(String path) =>
      Dictionary(sqlite3.open(path, mode: OpenMode.readOnly));

  void close() => _db.close();

  List<DictEntry> _entries(String word) => [
    for (final r in _db.select(
      'SELECT word, pos, ipa, tr, en FROM entries WHERE word = ? ORDER BY id',
      [word],
    ))
      DictEntry(
        word: r['word'] as String,
        pos: r['pos'] as String,
        ipa: r['ipa'] as String?,
        meanings: _list(r['tr']),
        glosses: _list(r['en']),
      ),
  ];

  static List<String> _list(Object? json) => json == null
      ? const []
      : (jsonDecode(json as String) as List).cast<String>();

  /// Biçimin kökleri ve biçimin o kökte hangi sözcük türüne ait olduğu
  /// (braving → brave, fiil).
  List<(String, String?)> _formLemmas(String form) => [
    for (final r in _db.select(
      'SELECT lemma, pos FROM forms WHERE form = ? ORDER BY rowid',
      [form],
    ))
      (r['lemma'] as String, r['pos'] as String?),
  ];

  /// Kökün yaygınlık sırası (1 en yaygın; Tatoeba cümlelerinden). Listede
  /// yoksa null: seyrek kelime. Eski sözlük dosyasında tablo yoksa da null.
  int? rankOf(String lemma) {
    try {
      final r = _db.select('SELECT rank FROM freq WHERE lemma = ?', [lemma]);
      return r.isEmpty ? null : r.first['rank'] as int;
    } on SqliteException {
      return null;
    }
  }

  final _levels = <String, int?>{};
  final _known = <String, bool>{};

  /// Kelimenin seviyesi (1 A1 … 6 C2; CEFR-J ve Octanove listelerinden).
  /// Çekimli biçimde kökün seviyesi (went → go). Listede yoksa null; eski
  /// sözlük dosyasında tablo yoksa da null.
  int? levelOf(String word) {
    final lower = word.toLowerCase().replaceAll('’', "'");
    return _levels.putIfAbsent(lower, () {
      try {
        int? level(String w) {
          final r = _db.select('SELECT level FROM cefr WHERE lemma = ?', [w]);
          return r.isEmpty ? null : r.first['level'] as int;
        }

        int? best = level(lower);
        if (best != null) return best;
        for (final (l, _) in _formLemmas(lower)) {
          final v = level(l);
          if (v != null && (best == null || v < best)) best = v;
        }
        if (best != null) return best;
        for (final c in englishLemmaCandidates(lower)) {
          final v = level(c);
          if (v != null) return v;
        }
        return null;
      } on SqliteException {
        return null;
      }
    });
  }

  /// Sözlükte kaydı ya da çekimi olan bir kelime mi (OCR çöpünü ayırmak
  /// için).
  bool isKnownWord(String word) {
    final lower = word.toLowerCase();
    return _known.putIfAbsent(
      lower,
      () =>
          _db.select('SELECT 1 FROM entries WHERE word = ? LIMIT 1', [
            lower,
          ]).isNotEmpty ||
          _db.select('SELECT 1 FROM forms WHERE form = ? LIMIT 1', [
            lower,
          ]).isNotEmpty,
    );
  }

  /// Kökün bütün çekimli biçimleri (run → runs, ran, running).
  List<String> formsOf(String lemma) => [
    for (final r in _db.select('SELECT form FROM forms WHERE lemma = ?', [
      lemma,
    ]))
      r['form'] as String,
  ];

  List<DictExample> _examples(String lemma) => [
    for (final r in _db.select(
      'SELECT en, tr FROM examples WHERE lemma = ? ORDER BY rowid LIMIT 3',
      [lemma],
    ))
      DictExample(r['en'] as String, r['tr'] as String),
  ];

  /// Kelimeyi arar. Çekimli bir biçimse (running) önce kökün (run)
  /// anlamları, ardından kelimenin kendi kaydı (running: koşu) gelir.
  /// Hiçbiri yoksa kurala dayalı kök tahminleri denenir.
  DictResult lookup(String surface) {
    final word = surface.trim().replaceAll('’', "'");
    final lower = word.toLowerCase();
    final tried = <String>{};
    final entries = <DictEntry>[];
    String? lemma;

    bool tryWord(String w, [String? pos]) {
      if (w.isEmpty || !tried.add(w)) return false;
      var found = _entries(w);
      if (found.isEmpty) return false;
      // Çekimli biçimin türündeki anlamlar öne: "braving" için "brave"
      // fiilinin anlamı (göğüs germek) sıfattan (cesur) önce gelir.
      if (pos != null && found.any((e) => e.pos == pos)) {
        found = [
          ...found.where((e) => e.pos == pos),
          ...found.where((e) => e.pos != pos),
        ];
      }
      lemma ??= w;
      entries.addAll(found);
      return true;
    }

    for (final (l, pos) in _formLemmas(lower)) {
      tryWord(l, pos);
    }
    tryWord(lower);
    // Özel adlar için büyük harfli hali de denenir (London).
    if (word != lower) tryWord(word);
    if (entries.isEmpty) {
      for (final c in englishLemmaCandidates(lower)) {
        if (tryWord(c)) break;
      }
    }
    // Deyimde ilk kelimenin kökü: "giving up" → "give up".
    if (entries.isEmpty && lower.contains(' ')) {
      final space = lower.indexOf(' ');
      final first = lower.substring(0, space);
      final rest = lower.substring(space);
      for (final c in [
        for (final (l, _) in _formLemmas(first)) l,
        ...englishLemmaCandidates(first),
      ]) {
        if (tryWord('$c$rest')) break;
      }
    }
    final root = lemma ?? lower;
    var examples = entries.isEmpty ? const <DictExample>[] : _examples(root);
    if (examples.isEmpty && root != lower) examples = _examples(lower);
    return DictResult(
      query: word,
      lemma: root,
      entries: entries,
      examples: examples,
    );
  }
}
