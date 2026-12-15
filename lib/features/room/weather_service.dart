import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:geolocator/geolocator.dart';

import 'weather.dart';

/// Konum ve o konumdaki anlık hava. Konum paylaşılmadıysa ya da ağ yoksa
/// [kind] null kalır; oda rastgele hava gösterir.
class RoomWeather {
  const RoomWeather({this.kind, this.latitude, this.longitude});

  final WeatherKind? kind;
  final double? latitude;
  final double? longitude;
}

/// Cihaz konumu: yaklaşık (düşük hassasiyet), izin yoksa null. İzin ilk
/// seferde bir kez sorulur; reddedilirse bir daha sorulmaz.
Future<({double lat, double lon})?> deviceLocation() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) return null;
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied ||
        perm == LocationPermission.deniedForever) {
      return null;
    }
    final last = await Geolocator.getLastKnownPosition();
    final pos =
        last ??
        await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.low,
            timeLimit: Duration(seconds: 8),
          ),
        );
    return (lat: pos.latitude, lon: pos.longitude);
  } on Object {
    return null;
  }
}

/// Open-Meteo'nun yanıtından (WMO hava kodu) hava durumu.
WeatherKind? parseOpenMeteo(String body) {
  try {
    final json = jsonDecode(body) as Map<String, dynamic>;
    final code = (json['current'] as Map?)?['weather_code'];
    return code is num ? WeatherKind.fromWmo(code.toInt()) : null;
  } on FormatException {
    return null;
  }
}

/// Konumdaki anlık hava (Open-Meteo, anahtarsız ücretsiz servis). Servise
/// yalnızca yaklaşık konum (bir ondalık, ~11 km) gider; başka hiçbir şey
/// gönderilmez. [locate] ve [client] testte değiştirilir.
Future<RoomWeather> fetchRoomWeather({
  Future<({double lat, double lon})?> Function()? locate,
  HttpClient Function()? client,
}) async {
  final pos = await (locate ?? deviceLocation)();
  if (pos == null) return const RoomWeather();
  final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
    'latitude': pos.lat.toStringAsFixed(1),
    'longitude': pos.lon.toStringAsFixed(1),
    'current': 'weather_code',
  });
  final http = (client ?? HttpClient.new)();
  try {
    http.connectionTimeout = const Duration(seconds: 8);
    final req = await http.getUrl(uri).timeout(const Duration(seconds: 10));
    final res = await req.close().timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      return RoomWeather(latitude: pos.lat, longitude: pos.lon);
    }
    final body = await res.transform(utf8.decoder).join();
    return RoomWeather(
      kind: parseOpenMeteo(body),
      latitude: pos.lat,
      longitude: pos.lon,
    );
  } on Object {
    return RoomWeather(latitude: pos.lat, longitude: pos.lon);
  } finally {
    http.close(force: true);
  }
}
