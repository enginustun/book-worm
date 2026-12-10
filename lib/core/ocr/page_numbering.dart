/// Bir sayfanın gösterilecek numarası. [inferred] true ise sayfada numara
/// okunamadı, sıradan çıkarıldı.
class PageNo {
  const PageNo(this.number, {this.inferred = false});

  final int number;
  final bool inferred;
}

/// Sıradaki her sayfa için numara çıkarır. Girdi sayfa sırasıyla:
/// okunan ya da elle girilen numara ve elle girilip girilmediği.
///
/// - Elle girilen numara her zaman geçerlidir.
/// - Okunan numara, en yakın önceki ya da sonraki numaralı sayfayla aynı
///   sıra farkını veriyorsa (ya da tek numaralı sayfaysa) geçerlidir; böylece
///   yanlış okunmuş tek bir numara sırayı bozmaz.
/// - Numarasız sayfalar en yakın önceki geçerli numaradan devam eder; önceki
///   yoksa sonrakinden geriye sayılır. 1'in altı numarasız kalır.
List<PageNo?> inferPageNumbers(List<({int? number, bool manual})> pages) {
  final numbered = [
    for (var i = 0; i < pages.length; i++)
      if (pages[i].number != null) i,
  ];
  int offset(int i) => pages[i].number! - i;

  final anchors = <int>[];
  for (var k = 0; k < numbered.length; k++) {
    final i = numbered[k];
    final prev = k > 0 ? numbered[k - 1] : null;
    final next = k + 1 < numbered.length ? numbered[k + 1] : null;
    final ok =
        pages[i].manual ||
        numbered.length == 1 ||
        (prev != null && offset(prev) == offset(i)) ||
        (next != null && offset(next) == offset(i));
    if (ok) anchors.add(i);
  }

  final result = List<PageNo?>.filled(pages.length, null);
  for (final i in anchors) {
    result[i] = PageNo(pages[i].number!);
  }
  for (var i = 0; i < pages.length; i++) {
    if (result[i] != null) continue;
    final before = anchors.lastWhere((a) => a < i, orElse: () => -1);
    final after = anchors.firstWhere((a) => a > i, orElse: () => -1);
    final int? n = before >= 0
        ? pages[before].number! + (i - before)
        : after >= 0
        ? pages[after].number! - (after - i)
        : null;
    if (n != null && n >= 1) result[i] = PageNo(n, inferred: true);
  }
  return result;
}
