"""Kelime seviyeleri (CEFR) tablosu.

Kaynaklar (ham veri klasöründe):
- cefrj-vocabulary-profile-1.5.csv: The CEFR-J Wordlist Version 1.5,
  Yukio Tono, Tokyo University of Foreign Studies (A1-B2; ticari kullanım
  kaynak gösterilerek ücretsiz).
- octanove-vocabulary-profile-c1c2-1.0.csv: Octanove Vocabulary Profile
  C1/C2 1.0, Octanove Labs (CC BY-SA 4.0).
İkisi de https://github.com/openlanguageprofiles/olp-en-cefrj adresinden.

Sözlük baştan üretilirken build_dictionary.py bunu çağırır. Yalnız bu
tabloyu var olan sözlüğe eklemek için:

    python3 scripts/cefr_levels.py <ham-veri-klasörü> [assets/dict/en_tr.sqlite]
"""

import csv
import os
import sqlite3
import sys

LEVELS = {'A1': 1, 'A2': 2, 'B1': 3, 'B2': 4, 'C1': 5, 'C2': 6}
FILES = (
    'cefrj-vocabulary-profile-1.5.csv',
    'octanove-vocabulary-profile-c1c2-1.0.csv',
)
SOURCE = (
    'The CEFR-J Wordlist Version 1.5, Yukio Tono, TUFS; '
    'Octanove Vocabulary Profile C1/C2 1.0 (CC BY-SA 4.0)'
)


def read_levels(raw):
    """Kök -> en düşük seviye (1-6). Aynı kelimenin türleri ayrı satır; en
    kolayı alınır. 'a.m./A.M./am' gibi yazımlar ayrı ayrı girilir."""
    levels = {}
    for name in FILES:
        with open(os.path.join(raw, name), encoding='utf-8') as f:
            for row in csv.DictReader(f):
                level = LEVELS.get((row.get('CEFR') or '').strip())
                if level is None:
                    continue
                for word in row['headword'].split('/'):
                    word = word.strip().lower()
                    if not word:
                        continue
                    if word not in levels or level < levels[word]:
                        levels[word] = level
    return levels


def add_cefr(db, raw):
    levels = read_levels(raw)
    db.executescript(
        '''
        DROP TABLE IF EXISTS cefr;
        CREATE TABLE cefr (lemma TEXT PRIMARY KEY, level INTEGER NOT NULL)
          WITHOUT ROWID;
        '''
    )
    db.executemany('INSERT INTO cefr VALUES (?, ?)', sorted(levels.items()))
    db.execute(
        'INSERT OR REPLACE INTO meta VALUES (?, ?)', ('cefr_source', SOURCE)
    )
    return len(levels)


if __name__ == '__main__':
    raw = os.path.expanduser(sys.argv[1])
    path = sys.argv[2] if len(sys.argv) > 2 else os.path.join(
        os.path.dirname(__file__), '..', 'assets', 'dict', 'en_tr.sqlite'
    )
    db = sqlite3.connect(path)
    count = add_cefr(db, raw)
    db.commit()
    db.execute('VACUUM')
    db.close()
    print(f'cefr: {count} kelime')
