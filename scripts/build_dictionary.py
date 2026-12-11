#!/usr/bin/env python3
"""Gömülü İngilizce → Türkçe sözlüğü üretir: assets/dict/en_tr.sqlite

Kaynaklar (indirildikleri klasör ilk argüman):
  en.jsonl.gz      https://kaikki.org/dictionary/English/kaikki.org-dictionary-English.jsonl.gz
                   (İngilizce Wiktionary: sözcük türü, telaffuz, İngilizce
                   tanımlar, Türkçe çeviriler, çekim biçimleri)
  trwikt.jsonl.gz  https://kaikki.org/trwiktionary/raw-wiktextract-data.jsonl.gz
                   (Türkçe Wiktionary: İngilizce kelimelerin Türkçe anlamları)
  tur-eng.zip      https://www.manythings.org/anki/tur-eng.zip
                   (Tatoeba İngilizce-Türkçe cümle çiftleri, örnekler için)

Lisans: Wiktionary CC BY-SA 4.0, Tatoeba CC BY 2.0 FR.

Kullanım: python3 scripts/build_dictionary.py ~/projects/book-worm-dictdata/raw
"""

import gzip
import json
import os
import re
import sqlite3
import sys
import zipfile
from collections import defaultdict

import cefr_levels

RAW = os.path.expanduser(sys.argv[1] if len(sys.argv) > 1 else '.')
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'dict', 'en_tr.sqlite')

POS_KEEP = {
    'noun', 'verb', 'adj', 'adv', 'pron', 'prep', 'conj', 'intj', 'det',
    'num', 'phrase', 'prep_phrase', 'particle', 'article', 'name', 'contraction',
}
MAX_MEANINGS = 8
MAX_GLOSSES = 4
# Bu etiketli biçimler kök eşleştirmesine girmez.
BAD_FORM_TAGS = {
    'misspelling', 'obsolete', 'archaic', 'nonstandard', 'dialectal',
    'pronunciation-spelling', 'eye-dialect', 'rare', 'humorous',
}

WORD_RE = re.compile(r"[A-Za-z]+(?:['’-][A-Za-z]+)*")

# Türkçe Wiktionary'de çekim kayıtları ("... sözcüğünün çoğulu") anlam değildir.
TR_FORM_HINT = re.compile(
    r'(çoğulu|geçmiş zaman|ortacı|üçüncü tekil|ulaç|sözcüğünün|kelimesinin|'
    r'eylemin|fiilinin|kipi|biçimi|imlası|yazılışı|kısaltması)',
    re.I,
)


def jsonl(path):
    with gzip.open(path, 'rt', encoding='utf-8') as f:
        for line in f:
            if line.strip():
                yield json.loads(line)


def first_ipa(entry):
    for s in entry.get('sounds', []):
        if s.get('ipa'):
            return s['ipa']
    return None


def clean(text):
    text = re.sub(r'\s+', ' ', text).strip(' ;,.')
    return text


def add_unique(target, value, limit):
    value = clean(value)
    if not value or len(target) >= limit:
        return
    if value.lower() not in (v.lower() for v in target):
        target.append(value)


def main():
    # (kelime, tür) → kayıt
    entries = {}
    forms = defaultdict(list)  # biçim → [(kök, biçimin sözcük türü)]

    def entry(word, pos):
        key = (word, pos)
        if key not in entries:
            entries[key] = {'tr': [], 'en': [], 'ipa': None, 'order': len(entries)}
        return entries[key]

    print('Örnek cümleler okunuyor…', flush=True)
    with zipfile.ZipFile(os.path.join(RAW, 'tur-eng.zip')) as z:
        pairs = []
        seen = set()
        for line in z.read('tur.txt').decode('utf-8').splitlines():
            parts = line.split('\t')
            if len(parts) < 2 or parts[0] in seen:
                continue
            seen.add(parts[0])
            pairs.append((parts[0], parts[1]))

    corpus_words = set()
    for en, _ in pairs:
        for w in WORD_RE.findall(en):
            corpus_words.add(w.lower())
            corpus_words.add(w)
    print('Türkçe Wiktionary okunuyor…', flush=True)
    for d in jsonl(os.path.join(RAW, 'trwikt.jsonl.gz')):
        if d.get('lang_code') != 'en':
            continue
        word, pos = d.get('word'), d.get('pos')
        if not word or pos not in POS_KEEP:
            continue
        meanings = []
        for s in d.get('senses', []):
            if 'form-of' in s.get('tags', []) or s.get('form_of'):
                for f in s.get('form_of', []):
                    if f.get('word'):
                        forms[word].append((f['word'], pos))
                continue
            for g in s.get('glosses', [])[:1]:
                if not TR_FORM_HINT.search(g):
                    meanings.append(g)
        if not meanings:
            continue
        e = entry(word, pos)
        for m in meanings:
            add_unique(e['tr'], m, MAX_MEANINGS)
        e['ipa'] = e['ipa'] or first_ipa(d)
        for f in d.get('forms', []):
            if (
                f.get('form')
                and f['form'] != word
                and not BAD_FORM_TAGS.intersection(f.get('tags', []))
            ):
                forms[f['form']].append((word, pos))

    print('İngilizce Wiktionary okunuyor (birkaç dakika)…', flush=True)
    english_only = {}
    en_order = {}
    for n, d in enumerate(jsonl(os.path.join(RAW, 'en.jsonl.gz'))):
        if n % 200000 == 0:
            print(f'  {n} kayıt', flush=True)
        if d.get('lang_code') != 'en':
            continue
        word, pos = d.get('word'), d.get('pos')
        if not word or pos not in POS_KEEP:
            continue
        en_order.setdefault((word, pos), n)
        glosses = []
        for s in d.get('senses', []):
            if s.get('form_of') or s.get('alt_of'):
                # Yazım yanlışı, eski ya da yöresel biçimler kök sayılmaz
                # ("though" → "thought" yanlış eşleşmesi buradan geliyordu).
                if not BAD_FORM_TAGS.intersection(s.get('tags', [])):
                    for f in s.get('form_of', []) + s.get('alt_of', []):
                        if f.get('word') and f['word'] != word:
                            forms[word].append((f['word'], pos))
                continue
            tags = s.get('tags', [])
            if 'form-of' in tags or 'alt-of' in tags:
                continue
            for g in s.get('glosses', [])[:1]:
                glosses.append(g)
        for f in d.get('forms', []):
            form = f.get('form')
            tags = f.get('tags', [])
            if (
                form
                and form != word
                and ' ' not in form
                and 'table-tags' not in tags
                and 'inflection-template' not in tags
                and 'romanization' not in tags
                and not BAD_FORM_TAGS.intersection(tags)
            ):
                forms[form].append((word, pos))
        # Türkçe çeviriler, anlam sırasına göre.
        by_sense = defaultdict(list)
        sense_order = []
        for t in d.get('translations', []):
            if t.get('lang_code') != 'tr' and t.get('code') != 'tr':
                continue
            w = t.get('word')
            if not w:
                continue
            sense = t.get('sense') or ''
            if sense not in by_sense:
                sense_order.append(sense)
            if w not in by_sense[sense]:
                by_sense[sense].append(w)
        if not glosses and not by_sense:
            continue
        key = (word, pos)
        if key in entries or by_sense:
            e = entry(word, pos)
            for sense in sense_order:
                add_unique(e['tr'], ', '.join(by_sense[sense][:4]), MAX_MEANINGS)
            for g in glosses:
                add_unique(e['en'], g, MAX_GLOSSES)
            e['ipa'] = e['ipa'] or first_ipa(d)
        elif word in corpus_words:
            # Türkçesi olmayan kayıt; örnek cümlelerde geçiyorsa sonra eklenir.
            if key not in english_only:
                english_only[key] = {
                    'tr': [],
                    'en': [],
                    'ipa': first_ipa(d),
                    'order': 10**9 + len(english_only),
                }
            for g in glosses:
                add_unique(english_only[key]['en'], g, MAX_GLOSSES)

    # Türkçesi yoksa bile metinlerde geçen sık kelimelerin İngilizce tanımı
    # gösterilir.
    added = 0
    for key, e in english_only.items():
        if key[0] in corpus_words and key not in entries and e['en']:
            entries[key] = e
            added += 1
    print(f'  yalnız İngilizce tanımlı eklenen: {added}')

    words = {w for w, _ in entries}
    lemma_of = defaultdict(list)
    form_pos = {}  # (biçim, kök) → biçimin ait olduğu sözcük türü
    for form, lemmas in forms.items():
        for l, p in lemmas:
            if l in words and l not in lemma_of[form]:
                lemma_of[form].append(l)
                form_pos[(form, l)] = p

    # Sıklık: Tatoeba'daki İngilizce cümlelerde kökün kaç cümlede geçtiği.
    # Yaygın kelimeleri ayırmak için (bölüm kelimeleri listesi).
    freq = defaultdict(int)
    for en, _ in pairs:
        seen_lemmas = set()
        for t in WORD_RE.findall(en):
            low = t.lower()
            for l in lemma_of.get(low, []) or ([low] if low in words else []):
                seen_lemmas.add(l)
        for l in seen_lemmas:
            freq[l] += 1

    examples = defaultdict(list)
    for en, tr in pairs:
        tokens = WORD_RE.findall(en)
        if not 5 <= len(tokens) <= 14:
            continue
        lemmas = set()
        for t in tokens:
            low = t.lower()
            if low in words:
                lemmas.add(low)
            for l in lemma_of.get(low, []):
                lemmas.add(l)
        for l in lemmas:
            if len(examples[l]) < 3:
                examples[l].append((en, tr))

    print('Veritabanı yazılıyor…', flush=True)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    if os.path.exists(OUT):
        os.remove(OUT)
    db = sqlite3.connect(OUT)
    db.executescript(
        '''
        CREATE TABLE entries (id INTEGER PRIMARY KEY, word TEXT NOT NULL,
          pos TEXT NOT NULL, ipa TEXT, tr TEXT, en TEXT);
        CREATE TABLE forms (form TEXT NOT NULL, lemma TEXT NOT NULL,
          pos TEXT);
        CREATE TABLE examples (lemma TEXT NOT NULL, en TEXT NOT NULL,
          tr TEXT NOT NULL);
        CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT);
        CREATE TABLE freq (lemma TEXT PRIMARY KEY, rank INTEGER NOT NULL)
          WITHOUT ROWID;
        '''
    )
    # Aynı kelimenin türleri İngilizce Wiktionary'deki sırayla (en yaygın
    # anlam genelde önce); Türkçe anlamı olanlar öne alınır.
    rows = sorted(
        entries.items(),
        key=lambda kv: (
            kv[0][0],
            0 if kv[1]['tr'] else 1,
            en_order.get(kv[0], 10**9 + kv[1]['order']),
        ),
    )
    db.executemany(
        'INSERT INTO entries (word, pos, ipa, tr, en) VALUES (?, ?, ?, ?, ?)',
        [
            (
                w,
                p,
                e['ipa'],
                json.dumps(e['tr'], ensure_ascii=False) if e['tr'] else None,
                json.dumps(e['en'], ensure_ascii=False) if e['en'] else None,
            )
            for (w, p), e in rows
        ],
    )
    db.executemany(
        'INSERT INTO forms VALUES (?, ?, ?)',
        [
            (f.lower(), l, form_pos.get((f, l)))
            for f, ls in lemma_of.items()
            for l in ls
            if f.lower() != l
        ],
    )
    db.executemany(
        'INSERT INTO examples VALUES (?, ?, ?)',
        [(l, en, tr) for l, xs in examples.items() for en, tr in xs],
    )
    ranked = sorted(freq.items(), key=lambda kv: (-kv[1], kv[0]))[:40000]
    db.executemany(
        'INSERT INTO freq VALUES (?, ?)',
        [(l, i + 1) for i, (l, _) in enumerate(ranked)],
    )
    db.executemany(
        'INSERT INTO meta VALUES (?, ?)',
        [
            ('source', 'Wiktionary (CC BY-SA 4.0), Tatoeba (CC BY 2.0 FR)'),
            ('pair', 'en-tr'),
        ],
    )
    # Kelime seviyeleri (CEFR-J + Octanove C1/C2), bkz. cefr_levels.py.
    if all(os.path.exists(os.path.join(RAW, f)) for f in cefr_levels.FILES):
        cefr_levels.add_cefr(db, RAW)
    else:
        print('Uyarı: CEFR listeleri yok, seviye tablosu atlandı.')
    db.executescript(
        '''
        CREATE INDEX entries_word ON entries(word);
        CREATE INDEX forms_form ON forms(form);
        CREATE INDEX forms_lemma ON forms(lemma);
        CREATE INDEX examples_lemma ON examples(lemma);
        '''
    )
    db.commit()
    db.execute('VACUUM')
    db.close()
    tr_count = sum(1 for e in entries.values() if e['tr'])
    print(
        f'Bitti: {len(entries)} kayıt ({tr_count} Türkçe anlamlı), '
        f'{sum(len(v) for v in lemma_of.values())} çekim, '
        f'{sum(len(v) for v in examples.values())} örnek, '
        f'{os.path.getsize(OUT) / 1e6:.1f} MB'
    )


if __name__ == '__main__':
    main()
