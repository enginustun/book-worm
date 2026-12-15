import 'dart:math' as math;
import 'dart:ui';

import 'weather.dart';

/// Güneşin gökteki yeri: yükseklik (ufkun üstü, derece) ve yön (kuzeyden
/// saat yönünde, derece).
typedef SunPosition = ({double elevation, double azimuth});

/// Konum izni istenmez: enlem Türkiye ortası, boylam saat diliminden
/// çıkarılır (her saat 15°). Türkiye UTC+3 kullanır ama coğrafi olarak
/// UTC+2'ye yakındır; bu yüzden +3'te Ankara'nın boylamı alınır. Gün doğumu
/// ve batımı birkaç dakika şaşabilir.
const defaultLatitude = 40.0;

double defaultLongitude(double tzHours) => tzHours == 3 ? 32.8 : tzHours * 15;

/// NOAA'nın yaklaşık güneş formülü.
SunPosition sunAt(
  DateTime local, {
  double latitude = defaultLatitude,
  double? longitude,
}) {
  final tz = local.timeZoneOffset.inMinutes / 60;
  final lon = longitude ?? defaultLongitude(tz);
  final start = DateTime(local.year);
  final day = local.difference(start).inHours ~/ 24 + 1;
  final hour = local.hour + local.minute / 60 + local.second / 3600;
  final g = 2 * math.pi / 365 * (day - 1 + (hour - 12) / 24);
  final eqTime =
      229.18 *
      (0.000075 +
          0.001868 * math.cos(g) -
          0.032077 * math.sin(g) -
          0.014615 * math.cos(2 * g) -
          0.040849 * math.sin(2 * g));
  final decl =
      0.006918 -
      0.399912 * math.cos(g) +
      0.070257 * math.sin(g) -
      0.006758 * math.cos(2 * g) +
      0.000907 * math.sin(2 * g) -
      0.002697 * math.cos(3 * g) +
      0.00148 * math.sin(3 * g);
  final trueSolar = hour * 60 + eqTime + 4 * lon - 60 * tz;
  final ha = _rad(trueSolar / 4 - 180);
  final lat = _rad(latitude);
  final cosZen =
      (math.sin(lat) * math.sin(decl) +
              math.cos(lat) * math.cos(decl) * math.cos(ha))
          .clamp(-1.0, 1.0);
  final zen = math.acos(cosZen);
  final sinZen = math.sin(zen);
  var az = 180.0;
  if (sinZen > 1e-6) {
    final c =
        ((math.sin(lat) * cosZen - math.sin(decl)) / (math.cos(lat) * sinZen))
            .clamp(-1.0, 1.0);
    final a = _deg(math.acos(c));
    // Öğleden önce doğuda, sonra batıda.
    az = ha > 0 ? (a + 180) % 360 : (540 - a) % 360;
  }
  return (elevation: 90 - _deg(zen), azimuth: az);
}

double _rad(double d) => d * math.pi / 180;
double _deg(double r) => r * 180 / math.pi;

double smoothstep(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// Odanın o anki ışığı: gökyüzü, odaya düşen genel ışık, güneş ve lambalar.
/// Yüzeyler kendi renklerini [shade] ile bu ışıkta boyar.
class RoomLight {
  RoomLight._({
    required this.weather,
    required this.sun,
    required this.skyTop,
    required this.skyBottom,
    required this.ambient,
    required this.sunStrength,
    required this.sunColor,
    required this.lamps,
    required this.stars,
    required this.power,
  });

  /// [lamps] null: lambalar hava kararınca kendiliğinden yanar.
  /// [brightness]: kullanıcının ışık ayarı (0 loş, 1 aydınlık); geceyi
  /// ve lambaların gücünü etkiler.
  factory RoomLight.at(
    SunPosition sun, {
    bool? lamps,
    double brightness = 0.5,
    WeatherKind weather = WeatherKind.clear,
  }) {
    final el = sun.elevation;
    // Gece 0, tam gündüz 1 (sivil alacakaranlıktan güneş 10° çıkana dek).
    final day = smoothstep(-7, 10, el);
    // Gün doğumu ve batımının turuncu saati.
    final golden = math.max(0.0, 1 - (el - 2).abs() / 9);
    Color mix(Color night, Color noon, Color dusk) =>
        Color.lerp(Color.lerp(night, noon, day), dusk, golden * 0.85)!;
    final auto = 1 - smoothstep(-3, 7, el);
    final cloud = weather.cloud;
    final gray = Color.lerp(
      const Color(0xFF3A404C),
      const Color(0xFF9AA3B0),
      day,
    )!;
    return RoomLight._(
      weather: weather,
      sun: sun,
      skyTop: Color.lerp(
        mix(
          const Color(0xFF0A1028),
          const Color(0xFF3F86D6),
          const Color(0xFF4A5A9A),
        ),
        gray,
        cloud * 0.6,
      )!,
      skyBottom: Color.lerp(
        mix(
          const Color(0xFF1B2A55),
          const Color(0xFFBFE1F6),
          const Color(0xFFFFA36C),
        ),
        gray,
        cloud * 0.45,
      )!,
      ambient: mix(
        Color.lerp(
          const Color(0xFF1E2240),
          const Color(0xFF7A7488),
          brightness,
        )!,
        const Color(0xFFFFFFFF),
        const Color(0xFFE9B78E),
      ),
      sunStrength: smoothstep(0, 8, el) * (1 - cloud * 0.92),
      sunColor: Color.lerp(
        const Color(0xFFFF9A4D),
        const Color(0xFFFFF4DC),
        smoothstep(3, 30, el),
      )!,
      lamps: lamps == null ? auto : (lamps ? 1 : 0),
      stars: 1 - smoothstep(-12, -3, el),
      power: 0.75 + 0.6 * brightness,
    );
  }

  final WeatherKind weather;
  final SunPosition sun;
  final Color skyTop;
  final Color skyBottom;

  /// Odaya giren genel ışığın rengi (beyaz: öğle).
  final Color ambient;

  /// Pencereden giren güneş (0-1).
  final double sunStrength;
  final Color sunColor;

  /// Lambaların parlaklığı (0-1).
  final double lamps;

  /// Yıldızların görünürlüğü (0-1).
  final double stars;

  /// Lambaların gücü (ışık ayarından).
  final double power;

  /// Ilık lamba ışığı.
  static const lampColor = Color(0xFFFFC77A);

  bool get isNight => sun.elevation < -4;

  /// Yüzeyin bu ışıktaki rengi; [lamp] yakındaki lambanın etkisi (0-1).
  Color shade(Color base, {double lamp = 0}) {
    final l = lamp * lamps * power;
    double ch(double b, double a, double w) =>
        (b * (a + w * l * 0.85)).clamp(0.0, 1.0);
    return Color.from(
      alpha: base.a,
      red: ch(base.r, ambient.r, lampColor.r),
      green: ch(base.g, ambient.g, lampColor.g),
      blue: ch(base.b, ambient.b, lampColor.b),
    );
  }

  /// Görüntüleri (kitap sırtları) aynı ışıkta boyayan renk matrisi.
  List<double> matrix({double lamp = 0}) {
    final l = lamp * lamps * power * 0.85;
    double k(double a, double w) => (a + w * l).clamp(0.0, 1.4);
    return [
      k(ambient.r, lampColor.r), 0, 0, 0, 0, //
      0, k(ambient.g, lampColor.g), 0, 0, 0, //
      0, 0, k(ambient.b, lampColor.b), 0, 0, //
      0, 0, 0, 1, 0,
    ];
  }
}
