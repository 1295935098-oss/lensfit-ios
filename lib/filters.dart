import 'models.dart';

/// 原版 CameraFilterKt.bodyKindOf 的移植
String bodyKindOf(Camera c) {
  if (Meta.gimbalIds.contains(c.id)) return 'GIMBAL';
  if (c.sensor == 'DRONE') return 'DRONE';
  if (c.mount == 'fixed') return 'ACTION';
  if (c.brand == 'PENTAX' && c.model == 'K-01') return 'MIRRORLESS';
  return Meta.dslrMountIds.contains(c.mount) ? 'DSLR' : 'MIRRORLESS';
}

/// 原版 PriceBand.matches
String priceBandOf(int price) {
  if (price <= 5000) return 'LOW';
  if (price <= 10000) return 'MID';
  if (price <= 20000) return 'HIGH';
  return 'ULTRA';
}

/// 原版 PixelBand.matches
String pixelBandOf(double mp) {
  if (mp <= 20) return 'LOW';
  if (mp <= 30) return 'MID';
  if (mp <= 40) return 'HIGH';
  return 'ULTRA';
}

class _Band {
  final int from;
  final int to;
  const _Band(this.from, this.to);
}

const Map<String, _Band> _focalBands = {
  'ULTRA_WIDE': _Band(0, 23),
  'WIDE': _Band(24, 37),
  'STANDARD': _Band(38, 59),
  'MID_TELE': _Band(60, 84),
  'TELE': _Band(85, 199),
  'SUPER_TELE': _Band(200, 2000),
};

/// 镜头筛选（对应原版 LensFilter）
class LensFilter {
  String kind = 'ALL'; // ALL / PRIME / ZOOM / MANUAL
  String focus = 'ALL'; // ALL / AF / MF
  String? band; // FocalBand key
  String? coverage; // SensorSize
  String? brand;
  final Set<String> mounts = {};

  bool get isActive =>
      kind != 'ALL' ||
      focus != 'ALL' ||
      band != null ||
      coverage != null ||
      brand != null ||
      mounts.isNotEmpty;

  bool matches(Lens l) {
    if (kind == 'PRIME' && l.isZoom) return false;
    if (kind == 'ZOOM' && !l.isZoom) return false;
    if (kind == 'MANUAL' && l.af) return false;

    if (focus == 'AF' && !l.af) return false;
    if (focus == 'MF' && l.af) return false;

    final b = band == null ? null : _focalBands[band];
    if (b != null && (l.focalMax < b.from || l.focalMin > b.to)) return false;

    if (coverage != null && l.coverage != coverage) return false;
    if (brand != null && l.brand != brand) return false;
    if (mounts.isNotEmpty && !l.mountIds.any(mounts.contains)) return false;
    return true;
  }

  List<String> get summary {
    final out = <String>[];
    if (kind != 'ALL') out.add(Meta.cn('LensKind', kind));
    if (focus != 'ALL') out.add(Meta.cn('FocusMode', focus));
    if (band != null) out.add(Meta.cn('FocalBand', band!));
    if (coverage != null) out.add(Meta.sensorCn(coverage!));
    if (brand != null) out.add(Meta.brandCn(brand!));
    if (mounts.isNotEmpty) {
      out.add(mounts.map((m) => Meta.mounts[m]?.cn ?? m).join('/'));
    }
    return out;
  }

  void toggleMount(String id) {
    mounts.contains(id) ? mounts.remove(id) : mounts.add(id);
  }

  void reset() {
    kind = 'ALL';
    focus = 'ALL';
    band = null;
    coverage = null;
    brand = null;
    mounts.clear();
  }
}

/// 机身筛选（对应原版 CameraFilter）
class CameraFilter {
  final Set<String> brands = {};
  final Set<String> prices = {}; // PriceBand
  final Set<String> bodyKinds = {};
  final Set<String> sensors = {};
  final Set<String> bands = {}; // PixelBand
  final Set<String> mounts = {};

  bool get isActive =>
      brands.isNotEmpty ||
      prices.isNotEmpty ||
      bodyKinds.isNotEmpty ||
      sensors.isNotEmpty ||
      bands.isNotEmpty ||
      mounts.isNotEmpty;

  bool matches(Camera c) {
    if (brands.isNotEmpty && !brands.contains(c.brand)) return false;
    if (prices.isNotEmpty && !prices.contains(priceBandOf(c.priceRef))) return false;
    if (bodyKinds.isNotEmpty && !bodyKinds.contains(bodyKindOf(c))) return false;
    if (sensors.isNotEmpty && !sensors.contains(c.sensor)) return false;
    if (bands.isNotEmpty && !bands.contains(pixelBandOf(c.mp))) return false;
    if (mounts.isNotEmpty && !mounts.contains(c.mount)) return false;
    return true;
  }

  List<String> get summary {
    final out = <String>[];
    if (brands.isNotEmpty) {
      out.add(brands.map(Meta.brandCn).join('/'));
    }
    if (prices.isNotEmpty) {
      out.add(prices.map((k) => Meta.cn('PriceBand', k)).join('/'));
    }
    if (bodyKinds.isNotEmpty) {
      out.add(bodyKinds.map((k) => Meta.cn('BodyKind', k)).join('/'));
    }
    if (sensors.isNotEmpty) {
      out.add(sensors.map(Meta.sensorCn).join('/'));
    }
    if (bands.isNotEmpty) {
      out.add(bands.map((k) => Meta.cn('PixelBand', k)).join('/'));
    }
    if (mounts.isNotEmpty) {
      out.add(mounts.map((m) => Meta.mounts[m]?.cn ?? m).join('/'));
    }
    return out;
  }

  void reset() {
    brands.clear();
    prices.clear();
    bodyKinds.clear();
    sensors.clear();
    bands.clear();
    mounts.clear();
  }
}

/// 供 UI 使用的选项表（顺序与原版面板一致）
class FilterOptions {
  static const lensKinds = ['ALL', 'PRIME', 'ZOOM', 'MANUAL'];
  static const focusModes = ['ALL', 'AF', 'MF'];
  static const focalBands = ['ULTRA_WIDE', 'WIDE', 'STANDARD', 'MID_TELE', 'TELE', 'SUPER_TELE'];
  static const priceBands = ['LOW', 'MID', 'HIGH', 'ULTRA'];
  static const pixelBands = ['LOW', 'MID', 'HIGH', 'ULTRA'];
  static const bodyKinds = ['DSLR', 'MIRRORLESS', 'ACTION', 'DRONE', 'GIMBAL'];

  static const sensorOrder = [
    'FULL',
    'APS_C',
    'APS_H',
    'M43',
    'FOUR_THIRDS',
    'MEDIUM',
    'ACTION',
    'DRONE',
  ];
}
