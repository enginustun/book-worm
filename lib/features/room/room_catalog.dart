import 'dart:convert';
import 'dart:ui' show Color;

import '../../core/badges/badges.dart';

/// Eşyanın türü: nereye konabileceğini belirler.
enum DecorKind {
  /// Arka duvar dibinde masa.
  desk,

  /// Yerde duran uzun eşya (bitki, lambader).
  floor,

  /// Koltuk.
  seat,
  rug,

  /// Pencereye takılan (perde, jaluzi).
  window,

  /// Duvara asılan.
  wall,

  /// Küçük eşya: kitaplığın üstü ya da gözleri, masa, pencere önü.
  small,
  shelfLights,
  fairyLights,

  /// Tavandan sarkan avize.
  chandelier,
}

/// Market bölümü: kitaplıkla ilgili olanlar ayrı sekmededir.
enum DecorSection { furniture, lighting, plants, window, wall, caseDecor }

/// Kitaplık modeli. Boyutlar metre; odada tek kitaplık durur, seçilen
/// modelin ölçüsüne göre raf sayısı ve yükseklik değişir.
enum CaseModel {
  classic(1.02, 2.08, 0.12, 90, shelves: 4),

  /// Başlangıç kitaplığı: ince ve az raflı, ücretsiz.
  thin(0.55, 2.08, 0.12, 0, shelves: 3),
  short(1.02, 1.1, 0.12, 60, shelves: 2),

  /// Duvara asılı yüzen raflar: yan tahta, arka pano ve ayak yok.
  wall(1.02, 2.2, 1.0, 80, shelves: 2, isFloating: true),
  tall(1.02, 2.5, 0.12, 130, shelves: 6),
  wide(1.5, 2.08, 0.12, 160, shelves: 4),

  /// Cam raflar, ince metal çerçeve; arka pano yok.
  glass(1.02, 2.08, 0.12, 180, shelves: 4, isGlass: true);

  const CaseModel(
    this.width,
    this.maxTop,
    this.legs,
    this.price, {
    required this.shelves,
    this.isFloating = false,
    this.isGlass = false,
  });

  final double width;

  /// Kitaplığın tercih edilen en üst yüksekliği; çok raf gerekirse gözler
  /// en az 0,16 m'ye kadar basıklaşır, sonra 2,5 m'ye kadar uzar.
  final double maxTop;

  /// Zeminden ilk tahtanın altına yükseklik (duvar rafında asılma yeri).
  final double legs;
  final int price;

  /// Modelin raf sayısı: kitaplık sabit raflıdır, raf eklenip silinmez
  /// (kitaplar sığmazsa gözler basıklaşıp raf eklenir).
  final int shelves;
  final bool isFloating;
  final bool isGlass;

  /// Yan tahtalar, üst tahta ve arka pano var mı.
  bool get boxed => !isFloating && !isGlass;
}

/// Kitaplık rengi.
enum CaseFinish {
  oak(0),
  walnut(40),
  white(40),
  black(40),
  sage(50),
  navy(50),
  rose(50);

  const CaseFinish(this.price);

  final int price;
}

/// Zemin kaplaması (parke ya da fayans).
enum FloorStyle {
  oak(0, Color(0xFFB48A5E), Color(0xFFA07852), Color(0xFF6E4E30)),
  walnut(50, Color(0xFF6B4A32), Color(0xFF58392A), Color(0xFF2E1D12)),
  herringbone(80, Color(0xFFC09B6E), Color(0xFFA67F55), Color(0xFF6E4E30)),
  greyTile(60, Color(0xFFA9ADB2), Color(0xFF93989E), Color(0xFF5E6268)),
  marble(110, Color(0xFFEDEBE6), Color(0xFFD5D3CE), Color(0xFFB4B1AA)),
  checker(70, Color(0xFFF1ECE2), Color(0xFF3A3A3E), Color(0xFF55555A)),
  terracotta(60, Color(0xFFC07A55), Color(0xFFA9603F), Color(0xFF6A3A28));

  const FloorStyle(this.price, this.base, this.alt, this.line);

  final int price;

  /// Ana renk, ikinci renk (tahta/karo farkı) ve derz rengi.
  final Color base;
  final Color alt;
  final Color line;
}

/// Marketteki eşya.
enum DecorItem {
  desk(DecorKind.desk, 120),
  deskLamp(DecorKind.small, 80),
  armchair(DecorKind.seat, 220),
  floorLamp(DecorKind.floor, 140),
  monstera(DecorKind.floor, 150),
  ficus(DecorKind.floor, 130),
  rugWarm(DecorKind.rug, 100),
  rugBlue(DecorKind.rug, 100),
  curtains(DecorKind.window, 90),
  blinds(DecorKind.window, 90),
  poster(DecorKind.wall, 60),
  wallClock(DecorKind.wall, 70),
  trailingPlant(DecorKind.small, 70),
  globe(DecorKind.small, 90),
  smallPlant(DecorKind.small, 50),
  shell(DecorKind.small, 40),
  tableClock(DecorKind.small, 60),
  shelfLights(DecorKind.shelfLights, 120),
  fairyLights(DecorKind.fairyLights, 110),
  chandCrystal(DecorKind.chandelier, 200),
  chandGlobes(DecorKind.chandelier, 110),
  chandSputnik(DecorKind.chandelier, 150),
  chandLantern(DecorKind.chandelier, 120),
  chandRing(DecorKind.chandelier, 130),
  chandRattan(DecorKind.chandelier, 90),
  chandLinear(DecorKind.chandelier, 140),
  chandCluster(DecorKind.chandelier, 160),
  chandDrum(DecorKind.chandelier, 80),
  chandCage(DecorKind.chandelier, 100);

  const DecorItem(this.kind, this.price);

  final DecorKind kind;
  final int price;

  /// Kitaplıkta raf gözüne konabilir mi: kitap gibi yer kaplar, sürüklenir.
  bool get onShelf => switch (this) {
    trailingPlant || globe || smallPlant || shell || tableClock => true,
    _ => false,
  };

  /// Raftaki eni ve boyu (metre).
  (double, double) get shelfSize => switch (this) {
    trailingPlant => (0.2, 0.26),
    globe => (0.2, 0.27),
    smallPlant => (0.14, 0.24),
    shell => (0.12, 0.1),
    tableClock => (0.13, 0.15),
    _ => (0.15, 0.2),
  };

  /// Rafta kitap gibi öğe olduğunda kullanılan kimlik (kitap kimlikleri
  /// pozitif olduğu için çakışmaz).
  int get shelfId => -(index + 1);

  static DecorItem? ofShelfId(int id) =>
      id < 0 && -id <= values.length ? values[-id - 1] : null;

  DecorSection get section => switch (this) {
    desk || armchair || rugWarm || rugBlue => DecorSection.furniture,
    deskLamp ||
    floorLamp ||
    fairyLights ||
    chandCrystal ||
    chandGlobes ||
    chandSputnik ||
    chandLantern ||
    chandRing ||
    chandRattan ||
    chandLinear ||
    chandCluster ||
    chandDrum ||
    chandCage => DecorSection.lighting,
    monstera || ficus => DecorSection.plants,
    curtains || blinds => DecorSection.window,
    poster || wallClock => DecorSection.wall,
    _ => DecorSection.caseDecor,
  };
}

/// Süsün raftaki yeri.
typedef ShelfPos = ({int shelf, int order, double x});

/// Rafa konan süslerin yer kimliği (kitaplığın içi).
const shelfSpot = 'shelf';

/// Okumayla kazanılan jetonlar: başlangıç payı, okunan dakika, öğrenilen
/// kelime, bitirilen kitap ve en uzun seri.
const startingCoins = 150;

int earnedCoins(BadgeStats s) =>
    startingCoins +
    s.readingMinutes +
    s.knownCards * 5 +
    s.finishedBooks * 100 +
    s.bestStreak * 10;

/// Odanın ışık ayarının başlangıç değeri (0 loş, 1 aydınlık).
const defaultRoomBrightness = 0.5;

/// Odanın kayıtlı hâli: alınan eşyalar, nereye kondukları (yer kimliği,
/// `room_spots.dart`), harcanan jeton ve ışık ayarı.
class RoomState {
  const RoomState({
    this.owned = const {},
    this.placed = const {},
    this.spent = 0,
    this.brightness = defaultRoomBrightness,
    this.cases = const {CaseModel.thin},
    this.finishes = const {CaseFinish.oak},
    this.model = CaseModel.thin,
    this.finish = CaseFinish.oak,
    this.shelfPos = const {},
    this.floors = const {FloorStyle.oak},
    this.floor = FloorStyle.oak,
  });

  /// Alınan zemin kaplamaları (açık meşe hep var) ve kullanılan.
  final Set<FloorStyle> floors;
  final FloorStyle floor;

  /// Raftaki süslerin kayıtlı yeri: raf, sıra ve soldan uzaklık (raf pikseli).
  final Map<DecorItem, ShelfPos> shelfPos;

  /// Alınan kitaplık modelleri ve renkleri (klasik ve açık meşe hep var) ve
  /// kullanılanları.
  final Set<CaseModel> cases;
  final Set<CaseFinish> finishes;
  final CaseModel model;
  final CaseFinish finish;

  final Set<DecorItem> owned;
  final Map<DecorItem, String> placed;
  final int spent;
  final double brightness;

  bool isPlaced(DecorItem i) => placed.containsKey(i);

  /// Bir yerde duran eşya.
  DecorItem? at(String spot) {
    for (final e in placed.entries) {
      if (e.value == spot) return e.key;
    }
    return null;
  }

  int balance(int earned) => earned - spent;

  RoomState _copy({
    Set<DecorItem>? owned,
    Map<DecorItem, String>? placed,
    int? spent,
    double? brightness,
    Set<CaseModel>? cases,
    Set<CaseFinish>? finishes,
    CaseModel? model,
    CaseFinish? finish,
    Map<DecorItem, ShelfPos>? shelfPos,
    Set<FloorStyle>? floors,
    FloorStyle? floor,
  }) => RoomState(
    floors: floors ?? this.floors,
    floor: floor ?? this.floor,
    shelfPos: shelfPos ?? this.shelfPos,
    owned: owned ?? this.owned,
    placed: placed ?? this.placed,
    spent: spent ?? this.spent,
    brightness: brightness ?? this.brightness,
    cases: cases ?? this.cases,
    finishes: finishes ?? this.finishes,
    model: model ?? this.model,
    finish: finish ?? this.finish,
  );

  /// Kitaplık modelini alır ve hemen kullanır; jeton yetmezse null.
  RoomState? buyCase(CaseModel m, int earned) {
    if (cases.contains(m) || balance(earned) < m.price) return null;
    return _copy(cases: {...cases, m}, model: m, spent: spent + m.price);
  }

  RoomState useCase(CaseModel m) => cases.contains(m) ? _copy(model: m) : this;

  RoomState? buyFinish(CaseFinish f, int earned) {
    if (finishes.contains(f) || balance(earned) < f.price) return null;
    return _copy(finishes: {...finishes, f}, finish: f, spent: spent + f.price);
  }

  RoomState useFinish(CaseFinish f) =>
      finishes.contains(f) ? _copy(finish: f) : this;

  RoomState? buyFloor(FloorStyle f, int earned) {
    if (floors.contains(f) || balance(earned) < f.price) return null;
    return _copy(floors: {...floors, f}, floor: f, spent: spent + f.price);
  }

  RoomState useFloor(FloorStyle f) =>
      floors.contains(f) ? _copy(floor: f) : this;

  /// Satın alır (henüz yerleştirmez); jeton yetmezse ya da zaten varsa null.
  RoomState? buy(DecorItem i, int earned) {
    if (owned.contains(i) || balance(earned) < i.price) return null;
    return _copy(owned: {...owned, i}, spent: spent + i.price);
  }

  /// [spot] yerine koyar; oradaki eşya depoya kalkar.
  RoomState place(DecorItem i, String spot) {
    if (!owned.contains(i)) return this;
    return _copy(
      placed: {
        for (final e in placed.entries)
          // Rafta birden çok süs durur; öbür yerler tek eşyalıktır.
          if (e.key != i && (e.value != spot || spot == shelfSpot))
            e.key: e.value,
        i: spot,
      },
    );
  }

  RoomState store(DecorItem i) =>
      _copy(placed: {...placed}..remove(i), shelfPos: {...shelfPos}..remove(i));

  /// Raftaki süslerin yerlerini yazar ([pos]'ta olmayanlar eski yerinde kalır).
  RoomState withShelfPos(Map<DecorItem, ShelfPos> pos) =>
      _copy(shelfPos: {...shelfPos, ...pos});

  RoomState withBrightness(double v) =>
      _copy(brightness: v.clamp(0.0, 1.0).toDouble());

  String encode() => jsonEncode({
    'owned': [for (final i in owned) i.name],
    'placed': {for (final e in placed.entries) e.key.name: e.value},
    'spent': spent,
    'brightness': brightness,
    'cases': [for (final c in cases) c.name],
    'finishes': [for (final f in finishes) f.name],
    'case': model.name,
    'finish': finish.name,
    'floors': [for (final f in floors) f.name],
    'floor': floor.name,
    'shelfPos': {
      for (final e in shelfPos.entries)
        e.key.name: [e.value.shelf, e.value.order, e.value.x],
    },
  });

  /// [legacySpot]: ilk sürümün kaydında (yer adı → eşya) eşyanın yeni yeri.
  factory RoomState.decode(
    String? raw, {
    String? Function(DecorItem)? legacySpot,
  }) {
    if (raw == null || raw.isEmpty) return const RoomState();
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      DecorItem? item(Object? n) =>
          DecorItem.values.where((i) => i.name == n).firstOrNull;
      final owned = {
        for (final n in (m['owned'] as List? ?? const [])) ?item(n),
      };
      final placed = <DecorItem, String>{};
      for (final e in (m['placed'] as Map? ?? const {}).entries) {
        final byKey = item(e.key);
        if (byKey != null) {
          if (owned.contains(byKey) && e.value is String) {
            final v = e.value as String;
            // Eski kayıt: gözlerdeki süs yeri artık raftaki öğe.
            placed[byKey] = v.startsWith('row') ? shelfSpot : v;
          }
          continue;
        }
        // İlk sürüm: yer adı → eşya adı.
        final old = item(e.value);
        final spot = old == null ? null : legacySpot?.call(old);
        if (old != null && spot != null && owned.contains(old)) {
          placed[old] = spot;
        }
      }
      T? named<T extends Enum>(List<T> values, Object? n) =>
          values.where((v) => v.name == n).firstOrNull;
      final cases = {
        CaseModel.thin,
        for (final n in (m['cases'] as List? ?? const []))
          ?named(CaseModel.values, n),
      };
      final finishes = {
        CaseFinish.oak,
        for (final n in (m['finishes'] as List? ?? const []))
          ?named(CaseFinish.values, n),
      };
      final floors = {
        FloorStyle.oak,
        for (final n in (m['floors'] as List? ?? const []))
          ?named(FloorStyle.values, n),
      };
      final floor = named(FloorStyle.values, m['floor']);
      final model = named(CaseModel.values, m['case']);
      final finish = named(CaseFinish.values, m['finish']);
      return RoomState(
        floors: floors,
        floor: floor != null && floors.contains(floor) ? floor : FloorStyle.oak,
        cases: cases,
        finishes: finishes,
        model: model != null && cases.contains(model) ? model : CaseModel.thin,
        finish: finish != null && finishes.contains(finish)
            ? finish
            : CaseFinish.oak,
        owned: owned,
        placed: placed,
        shelfPos: {
          for (final e in (m['shelfPos'] as Map? ?? const {}).entries)
            if (item(e.key) case final i? when e.value is List)
              i: (
                shelf: ((e.value as List)[0] as num).toInt(),
                order: ((e.value as List)[1] as num).toInt(),
                x: ((e.value as List)[2] as num).toDouble(),
              ),
        },
        spent: (m['spent'] as num?)?.toInt() ?? 0,
        brightness:
            (m['brightness'] as num?)?.toDouble() ?? defaultRoomBrightness,
      );
    } on FormatException {
      return const RoomState();
    }
  }
}
