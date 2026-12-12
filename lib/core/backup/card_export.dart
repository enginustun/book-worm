import '../db/database.dart';
import '../dictionary/meanings.dart';

/// Kartları CSV olarak (Excel / Numbers). Başta UTF-8 BOM var ki Türkçe
/// harfler doğru açılsın.
String cardsToCsv(List<VocabCard> cards, Map<int, String> bookTitles) {
  String cell(Object? v) {
    final s = v?.toString() ?? '';
    return RegExp(r'[",\n\r]').hasMatch(s) ? '"${s.replaceAll('"', '""')}"' : s;
  }

  final rows = [
    [
      'word',
      'form',
      'meaning',
      'sentence',
      'example',
      'example_translation',
      'book',
      'status',
      'next_review',
      'hint',
    ],
    for (final c in cards)
      [
        c.lemma,
        c.surfaceForm,
        c.meaning,
        c.contextSentence,
        c.exampleSource,
        c.exampleTarget,
        bookTitles[c.bookId],
        c.status,
        c.dueAt?.toIso8601String().substring(0, 10),
        c.hint,
      ],
  ];
  return '﻿${rows.map((r) => r.map(cell).join(',')).join('\r\n')}\r\n';
}

/// Anki'nin "Dosyadan içe aktar" ile okuduğu sekmeyle ayrılmış metin. Ön
/// yüz: kelime ve kitaptaki cümle; arka yüz: anlam ve örnek.
String cardsToAnki(List<VocabCard> cards) {
  String clean(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll(RegExp(r'[\t\r\n]+'), ' ');

  String sentence(VocabCard c) {
    final s = clean(c.contextSentence!);
    final w = clean(c.surfaceForm);
    final i = s.toLowerCase().indexOf(w.toLowerCase());
    if (i < 0) return s;
    return '${s.substring(0, i)}<b>${s.substring(i, i + w.length)}</b>'
        '${s.substring(i + w.length)}';
  }

  final b = StringBuffer()
    ..writeln('#separator:tab')
    ..writeln('#html:true')
    ..writeln('#columns:Front\tBack\tTags');
  for (final c in cards) {
    final front = [
      '<b>${clean(c.lemma)}</b>',
      if (c.contextSentence != null) '<i>${sentence(c)}</i>',
    ].join('<br><br>');
    final meanings = splitMeanings(c.meaning).map(clean).toList();
    final back = [
      ?meanings.firstOrNull,
      if (meanings.length > 1) meanings.skip(1).join('<br>'),
      if (c.exampleSource != null)
        '${clean(c.exampleSource!)}'
            '${c.exampleTarget == null ? '' : '<br><small>${clean(c.exampleTarget!)}</small>'}',
      if (c.hint != null) '💡 ${clean(c.hint!)}',
    ].join('<br><br>');
    b.writeln('$front\t$back\tLingoWorm');
  }
  return b.toString();
}
