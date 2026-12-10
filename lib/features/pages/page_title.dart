import '../../core/ocr/page_numbering.dart';
import '../../l10n/app_localizations.dart';

/// Sayfa listesinde ve görüntüleyicide sayfa başlığı. [index] sıradaki
/// yeri (0'dan). Okunan ya da sıradan çıkarılan numara aynı gösterilir.
String pageTitle(AppLocalizations l10n, PageNo? number, int index) =>
    number == null ? l10n.pageOrder(index + 1) : l10n.pageNumber(number.number);
