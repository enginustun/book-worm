import 'dart:math' as math;

/// Pencerenin dışındaki hava.
enum WeatherKind {
  clear(0.15, 0, 0, 0),
  partly(0.5, 0, 0, 0),
  cloudy(0.9, 0, 0, 0.1),
  rain(1.0, 1, 0, 0.25),
  snow(0.95, 0, 1, 0.3),
  fog(0.85, 0, 0, 0.8);

  const WeatherKind(this.cloud, this.rainAmount, this.snowAmount, this.haze);

  /// Gökyüzünün kapalılığı (0 açık, 1 kapalı).
  final double cloud;
  final double rainAmount;
  final double snowAmount;

  /// Sis yoğunluğu: uzak şeyler silinir.
  final double haze;

  /// Konum yokken: günün tarihine göre kayan rastgele hava (aynı gün aynı saat
  /// dilimi içinde sabit kalır).
  static WeatherKind random(DateTime now) {
    final seed = now.year * 1000 + now.month * 40 + now.day + now.hour ~/ 6;
    final r = math.Random(seed).nextDouble();
    return r < 0.3
        ? clear
        : r < 0.5
        ? partly
        : r < 0.72
        ? cloudy
        : r < 0.88
        ? rain
        : r < 0.95
        ? fog
        : snow;
  }

  /// Open-Meteo hava kodundan (WMO): https://open-meteo.com/en/docs
  static WeatherKind fromWmo(int code) => switch (code) {
    0 => clear,
    1 || 2 => partly,
    3 => cloudy,
    45 || 48 => fog,
    51 || 53 || 55 || 56 || 57 || 61 || 63 || 65 || 66 || 67 => rain,
    80 || 81 || 82 || 95 || 96 || 99 => rain,
    71 || 73 || 75 || 77 || 85 || 86 => snow,
    _ => cloudy,
  };
}
