import 'dart:convert';

import 'package:bookworm/core/lookup/book_lookup.dart';
import 'package:flutter_test/flutter_test.dart';

BookMatch _m(String title, String author) => BookMatch(
  title: title,
  author: author,
  coverUrl: 'https://x/c.jpg',
  source: LookupSource.openLibrary,
);

void main() {
  test('Open Library sonuçları: kapağı olmayanlar atlanır', () {
    final r = parseOpenLibrary({
      'docs': [
        {
          'title': 'Fahrenheit 451',
          'author_name': ['Ray Bradbury'],
          'cover_i': 12345,
          'first_publish_year': 1953,
        },
        {
          'title': 'Fahrenheit 451 (Study Guide)',
          'author_name': ['Someone'],
        },
      ],
    });
    expect(r.length, 1);
    expect(r.first.author, 'Ray Bradbury');
    expect(r.first.year, 1953);
    expect(r.first.coverUrl, 'https://covers.openlibrary.org/b/id/12345-L.jpg');
  });

  test('Google Books sonuçları: en büyük görsel, https', () {
    final r = parseGoogleBooks({
      'items': [
        {
          'volumeInfo': {
            'title': 'Kürk Mantolu Madonna',
            'authors': ['Sabahattin Ali'],
            'publishedDate': '2019-05-01',
            'imageLinks': {
              'smallThumbnail': 'http://books.google.com/s',
              'thumbnail':
                  'http://books.google.com/books/content?id=a&zoom=1&edge=curl',
            },
          },
        },
        {
          'volumeInfo': {'title': 'Görselsiz'},
        },
      ],
    });
    expect(r.length, 1);
    expect(r.first.year, 2019);
    expect(
      r.first.coverUrl,
      'https://books.google.com/books/content?id=a&zoom=1',
    );
    expect(r.first.source, LookupSource.googleBooks);
  });

  test('aynı kitap ve yazar: güvenli eşleşme', () {
    final s = scoreMatch(
      'Fahrenheit 451',
      'Ray Bradbury',
      _m('Fahrenheit 451', 'Ray Bradbury'),
    );
    expect(s, greaterThanOrEqualTo(confidentScore));
  });

  test('OCR hatası ve alt başlık tolere edilir', () {
    final s = scoreMatch(
      'The Martlan',
      'Andy Weir',
      _m('The Martian: A Novel', 'Andy Weir'),
    );
    expect(s, greaterThanOrEqualTo(confidentScore));
  });

  test('Türkçe harfler sadeleşir', () {
    final s = scoreMatch(
      'KURK MANTOLU MADONNA',
      'SABAHATTIN ALI',
      _m('Kürk Mantolu Madonna', 'Sabahattin Ali'),
    );
    expect(s, greaterThanOrEqualTo(confidentScore));
  });

  test('başka yazarın aynı adlı kitabı güvenli sayılmaz', () {
    final s = scoreMatch('Dune', 'Frank Herbert', _m('Dune', 'Jane Smith'));
    expect(s, lessThan(confidentScore));
  });

  test('yazar okunamadıysa seçili gelmez ama gösterilir', () {
    final s = scoreMatch(
      'Neuromancer',
      '',
      _m('Neuromancer', 'William Gibson'),
    );
    expect(s, lessThan(confidentScore));
    expect(s, greaterThanOrEqualTo(minScore));
  });

  test('farklı kitap gösterilmez', () {
    final s = scoreMatch(
      'Fahrenheit 451',
      'Ray Bradbury',
      _m('Something Wicked This Way Comes', 'Ray Bradbury'),
    );
    expect(s, lessThan(minScore));
  });

  String ol(int id) => 'https://covers.openlibrary.org/b/id/$id-L.jpg';

  test('baskılar: tekrarsız, yeni baskı önde, kapaksızlar atlanır', () {
    final r = parseEditions({
      'entries': [
        {
          'publish_date': '2017',
          'covers': [1, 99],
        },
        {
          'publish_date': 'Aug 29, 2018',
          'covers': [2],
        },
        {'publish_date': '2020'},
        {
          'publish_date': '2021',
          'covers': [-1],
        },
        {
          'covers': [null, 3],
        },
        {
          'publish_date': '2019',
          'covers': [1],
        },
      ],
    });
    expect(r.map((c) => (c.url, c.year)), [
      (ol(1), 2019),
      (ol(2), 2018),
      (ol(3), null),
    ]);
    expect(r.first.previewUrl, endsWith('/1-M.jpg'));
    // Aynı kapağın başka baskısındaki ek görsel (arka kapak) korunur.
    expect(r.first.extraImages, [ol(99)]);
    expect(r[1].extraImages, isEmpty);
  });

  test('çok baskıda en yeni $maxEditionCovers kapak kalır', () {
    final r = parseEditions({
      'entries': [
        for (var i = 1; i <= 20; i++)
          {
            'publish_date': '${2000 + i}',
            'covers': [i],
          },
      ],
    });
    expect(r.length, maxEditionCovers);
    expect(r.first.year, 2020);
  });

  test('diğer kapaklar: iki kaynak birleşir, tekrar etmez', () async {
    final asked = <Uri>[];
    final l = BookLookup(
      googleKey: 'deneme',
      fetch: (uri) async {
        asked.add(uri);
        Map<String, Object> google(String title, String id) => {
          'volumeInfo': {
            'title': title,
            'authors': ['Max Tegmark'],
            'imageLinks': {'thumbnail': 'http://books.google.com/$id'},
          },
        };
        return utf8.encode(
          jsonEncode(
            uri.path == '/search.json'
                ? {
                    'docs': [
                      {
                        'key': '/works/OL1W',
                        'title': 'Life 3.0',
                        'author_name': ['Max Tegmark'],
                        'cover_i': 1,
                      },
                    ],
                  }
                : uri.path == '/works/OL1W/editions.json'
                ? {
                    'entries': [
                      {
                        'publish_date': '2018',
                        'covers': [2],
                      },
                      {
                        'publish_date': '2017',
                        'covers': [1],
                      },
                    ],
                  }
                : {
                    'items': [
                      google('Life 3.0', 'a'),
                      google('Life 3.0', 'a'),
                      google('Life 3.0', 'b'),
                      google('Bambaşka Bir Kitap', 'c'),
                    ],
                  },
          ),
        );
      },
    );
    final m = (await l.find('Life 3.0', 'Max Tegmark'))!;
    // Güvenli eşleşmede baskılar ve Google ancak istenince sorulur.
    expect(asked.map((u) => u.path), ['/search.json']);
    final covers = await l.coverOptions(m, 'Life 3.0', 'Max Tegmark');
    expect(covers.map((c) => c.url), [
      ol(1),
      ol(2),
      'https://books.google.com/a',
      'https://books.google.com/b',
    ]);
  });

  test('baskılar alınamazsa hata verir', () async {
    final l = BookLookup(
      fetch: (_) async => throw HttpStatusException(500, 'openlibrary.org'),
    );
    const m = BookMatch(
      title: 'Life 3.0',
      author: 'Max Tegmark',
      coverUrl: 'https://x/c.jpg',
      source: LookupSource.openLibrary,
      workKey: '/works/OL1W',
    );
    expect(
      () => l.coverOptions(m, 'Life 3.0', ''),
      throwsA(isA<HttpStatusException>()),
    );
  });

  group('kaynaklar', () {
    const google = 'www.googleapis.com';
    late List<Uri> asked;

    /// Open Library boş döner; Google'ın yanıtını [onGoogle] verir.
    BookLookup lookup({String? key, List<int> Function()? onGoogle}) =>
        BookLookup(
          googleKey: key,
          fetch: (uri) async {
            asked.add(uri);
            return uri.host == google
                ? onGoogle!()
                : utf8.encode(jsonEncode({'docs': <Object>[]}));
          },
        );

    setUp(() => asked = []);

    test('anahtar yoksa Google\'a istek gitmez', () async {
      expect(await lookup().find('Kürk Mantolu Madonna', ''), isNull);
      expect(asked.map((u) => u.host), ['openlibrary.org']);
    });

    test('anahtar yalnız Google isteğine eklenir', () async {
      final m = await lookup(
        key: 'deneme',
        onGoogle: () => utf8.encode(
          jsonEncode({
            'items': [
              {
                'volumeInfo': {
                  'title': 'Kürk Mantolu Madonna',
                  'authors': ['Sabahattin Ali'],
                  'imageLinks': {'thumbnail': 'http://books.google.com/a'},
                },
              },
            ],
          }),
        ),
      ).find('Kürk Mantolu Madonna', 'Sabahattin Ali');
      expect(m?.source, LookupSource.googleBooks);
      expect(asked.map((u) => u.host), ['openlibrary.org', google]);
      expect(asked.first.queryParameters, isNot(contains('key')));
      expect(asked.last.queryParameters['key'], 'deneme');
    });

    for (final status in [429, 403]) {
      test('Google $status dönerse bir daha sorulmaz', () async {
        final l = lookup(
          key: 'deneme',
          onGoogle: () => throw HttpStatusException(status, google),
        );
        expect(await l.find('Neuromancer', ''), isNull);
        expect(await l.find('Dune', ''), isNull);
        expect(asked.map((u) => u.host), [
          'openlibrary.org',
          google,
          'openlibrary.org',
        ]);
      });
    }
  });
}
