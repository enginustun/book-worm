import 'package:intl/intl.dart';

/// Okunur dosya boyutu: "640 KB", "3,4 MB", "84 MB", "1,2 GB". iPhone'un
/// Saklama Alanı ekranı gibi 1000'in katlarıyla sayar.
String fileSizeLabel(int bytes, String locale) {
  if (bytes <= 0) return '0 KB';
  const units = ['KB', 'MB', 'GB'];
  var value = bytes / 1000;
  var unit = 0;
  // 999,6 KB "1000 KB" değil "1 MB" olur.
  while (value >= 999.5 && unit < units.length - 1) {
    value /= 1000;
    unit++;
  }
  if (unit == 0) return '${value < 1 ? 1 : value.round()} KB';
  // Küçük sayılarda bir ondalık; tam sayıda yazılmaz.
  final format = NumberFormat(value < 9.95 ? '0.#' : '0', locale);
  return '${format.format(value)} ${units[unit]}';
}
