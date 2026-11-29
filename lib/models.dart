import 'dart:convert';
import 'dart:math' as math;

/// 全局元数据容器（枚举字典、卡口表、锐度表），在 App 启动时由 GearRepository 注入。
class Meta {
  static late Map<String, Map<String, dynamic>> enums;
  static late Map<String, dynamic> stars;
  static late Map<String, Sharp> sharpness;
  static late Map<String, Mount> mounts;
  static late Set<String> internalZoomIds;
  static late Set<String> teleOk;
  static late List<Camera> allCameras;
  static late Set<String> dslrMountIds;
  static late Set<String> gimbalIds;

  static Map<String, dynamic> _e(String group, String name) =>
      (enums[group]?[name] as Map<String, dynamic>?) ?? const <String, dynamic>{};

  static String brandCn(String b) => (_e('Brand', b)['cn'] as String?) ?? b;

  static int sensorRank(String s) => (_e('SensorSize', s)['rank'] as num?)?.toInt() ?? 0;
  static String sensorCn(String s) => (_e('SensorSize', s)['cn'] as String?) ?? s;
  static double sensorArea(String s) => (_e('SensorSize', s)['areaMm2'] as num?)?.toDouble() ?? 0;

  static int mtfStep(String g) => (_e('MtfGrade', g)['step'] as num?)?.toInt() ?? 1;
  static String mtfEn(String g) => (_e('MtfGrade', g)['en'] as String?) ?? g;
  static String mtfCn(String g) => (_e('MtfGrade', g)['cn'] as String?) ?? g;
  static double mtfAdequate(String g) => (_e('MtfGrade', g)['adequateMp'] as num?)?.toDouble() ?? 0;
  static double mtfPlenty(String g) => (_e('MtfGrade', g)['plentyMp'] as num?)?.toDouble() ?? 0;
  static double mtfApscAdequate(String g) => (_e('MtfGrade', g)['apscAdequateMp'] as num?)?.toDouble() ?? 0;
  static double mtfApscPlenty(String g) => (_e('MtfGrade', g)['apscPlentyMp'] as num?)?.toDouble() ?? 0;

  static const List<String> _mtfOrder = [
    'BAD', 'AVERAGE', 'GOOD', 'VERY_GOOD', 'EXCELLENT', 'OUTSTANDING'
  ];

  static String mtfLift(String g) {
    final i = _mtfOrder.indexOf(g);
    if (i < 0) return g;
    return _mtfOrder[math.min(_mtfOrder.length - 1, i + 1)];
  }

  static String mtfLower(String g) {
    final i = _mtfOrder.indexOf(g);
    if (i < 0) return g;
    return _mtfOrder[math.max(0, i - 1)];
  }

  static String mtfByStep(int step) => _mtfOrder[(step.clamp(1, 6) - 1)];

  static String cn(String group, String name) => (_e(group, name)['cn'] as String?) ?? name;
  static String? label(String group, String name) => _e(group, name)['label'] as String?;
  static String? hint(String group, String name) => _e(group, name)['hint'] as String?;
  static String? en(String group, String name) => _e(group, name)['en'] as String?;
}

class Sharp {
  final String aperture;
  final String center;
  final String corner;
  Sharp(this.aperture, this.center, this.corner);

  factory Sharp.from(Map<String, dynamic> j) =>
      Sharp(j['aperture'] ?? '', j['center'] ?? '', j['corner'] ?? '');
}

class Mount {
  final String id;
  final String cn;
  final String brand;
  final String format;
  final double flange;

  Mount({required this.id, required this.cn, required this.brand, required this.format, required this.flange});

  factory Mount.from(Map<String, dynamic> j) => Mount(
        id: j['id'] as String,
        cn: j['cn'] as String? ?? '',
        brand: j['brand'] as String? ?? 'OTHER',
        format: j['format'] as String? ?? 'FULL',
        flange: (j['flange'] as num?)?.toDouble() ?? 0,
      );
}

class Camera {
  final String id, model, brand, mount, sensor;
  final double mp, burstFps;
  final int priceRef;
  final bool afMotor, ibis;
  final String releaseDate, pixelText, sensorType, processor, weightBody, weightKit,
      cardSlots, ibisText, videoSpec, logProfile, burstText, burstDetail,
      screenSpec, evfSpec, afSpec, afSubject, battery, dimensions, desc, note;
  final List<String> highlights;

  Camera({
    required this.id,
    required this.model,
    required this.brand,
    required this.mount,
    required this.sensor,
    required this.mp,
    required this.burstFps,
    required this.priceRef,
    required this.afMotor,
    required this.ibis,
    required this.releaseDate,
    required this.pixelText,
    required this.sensorType,
    required this.processor,
    required this.weightBody,
    required this.weightKit,
    required this.cardSlots,
    required this.ibisText,
    required this.videoSpec,
    required this.logProfile,
    required this.burstText,
    required this.burstDetail,
    required this.screenSpec,
    required this.evfSpec,
    required this.afSpec,
    required this.afSubject,
    required this.battery,
    required this.dimensions,
    required this.desc,
    required this.note,
    required this.highlights,
  });

  factory Camera.from(Map<String, dynamic> j) => Camera(
        id: j['id'] as String,
        model: j['model'] as String? ?? '',
        brand: j['brand'] as String? ?? 'OTHER',
        mount: j['mount'] as String? ?? '',
        sensor: j['sensor'] as String? ?? 'FULL',
        mp: (j['mp'] as num?)?.toDouble() ?? 0,
        burstFps: (j['burstFps'] as num?)?.toDouble() ?? 0,
        priceRef: (j['priceRef'] as num?)?.toInt() ?? 0,
        afMotor: j['afMotor'] as bool? ?? false,
        ibis: j['ibis'] as bool? ?? false,
        releaseDate: j['releaseDate'] as String? ?? '',
        pixelText: j['pixelText'] as String? ?? '',
        sensorType: j['sensorType'] as String? ?? '',
        processor: j['processor'] as String? ?? '',
        weightBody: j['weightBody'] as String? ?? '',
        weightKit: j['weightKit'] as String? ?? '',
        cardSlots: j['cardSlots'] as String? ?? '',
        ibisText: j['ibisText'] as String? ?? '',
        videoSpec: j['videoSpec'] as String? ?? '',
        logProfile: j['logProfile'] as String? ?? '',
        burstText: j['burstText'] as String? ?? '',
        burstDetail: j['burstDetail'] as String? ?? '',
        screenSpec: j['screenSpec'] as String? ?? '',
        evfSpec: j['evfSpec'] as String? ?? '',
        afSpec: j['afSpec'] as String? ?? '',
        afSubject: j['afSubject'] as String? ?? '',
        battery: j['battery'] as String? ?? '',
        dimensions: j['dimensions'] as String? ?? '',
        desc: j['desc'] as String? ?? '',
        note: j['note'] as String? ?? '',
        highlights: ((j['highlights'] as List?) ?? const []).cast<String>(),
      );

  Mount get mountObj => Meta.mounts[mount] ?? Mount(id: mount, cn: mount, brand: brand, format: 'FULL', flange: 0);

  String get display => '${Meta.brandCn(brand)} $model';

  String get tagline {
    final i = desc.indexOf('。');
    return i > 0 ? desc.substring(0, i) : desc;
  }

  String get priceLabel => priceRef > 0 ? '¥$priceRef' : '未收录';

  String get sensorCn => Meta.sensorCn(sensor);
}

class Lens {
  final String id, model, brand, mount;
  final List<String> otherMounts;
  final String? mountLabelOverride;
  final int focalMin, focalMax, priceRef;
  final int? priceLow, weightG, centerStars;
  final double mtfScore, sharpnessAvg, lengthMm;
  final String aperture, filterMm, minFocus, releaseDate, note, searchAliases, coverage;
  final String? mtfGrade, apscGrade, speedOverride, motor;
  final bool af, screwDrive;
  final bool? oisOverride;

  Lens({
    required this.id,
    required this.model,
    required this.brand,
    required this.mount,
    required this.otherMounts,
    required this.mountLabelOverride,
    required this.focalMin,
    required this.focalMax,
    required this.priceRef,
    required this.priceLow,
    required this.weightG,
    required this.centerStars,
    required this.mtfScore,
    required this.sharpnessAvg,
    required this.lengthMm,
    required this.aperture,
    required this.filterMm,
    required this.minFocus,
    required this.releaseDate,
    required this.note,
    required this.searchAliases,
    required this.coverage,
    required this.mtfGrade,
    required this.apscGrade,
    required this.speedOverride,
    required this.motor,
    required this.af,
    required this.screwDrive,
    required this.oisOverride,
  });

  factory Lens.from(Map<String, dynamic> j) => Lens(
        id: j['id'] as String,
        model: j['model'] as String? ?? '',
        brand: j['brand'] as String? ?? 'OTHER',
        mount: j['mount'] as String? ?? '',
        otherMounts: ((j['otherMounts'] as List?) ?? const []).map((e) => e as String).toList(),
        mountLabelOverride: j['mountLabelOverride'] as String?,
        focalMin: (j['focalMin'] as num?)?.toInt() ?? 0,
        focalMax: (j['focalMax'] as num?)?.toInt() ?? 0,
        priceRef: (j['priceRef'] as num?)?.toInt() ?? 0,
        priceLow: (j['priceLow'] as num?)?.toInt(),
        weightG: (j['weightG'] as num?)?.toInt(),
        centerStars: (j['centerStars'] as num?)?.toInt(),
        mtfScore: (j['mtfScore'] as num?)?.toDouble() ?? 0,
        sharpnessAvg: (j['sharpnessAvg'] as num?)?.toDouble() ?? 0,
        lengthMm: (j['lengthMm'] as num?)?.toDouble() ?? 0,
        aperture: j['aperture'] as String? ?? '',
        filterMm: j['filterMm'] as String? ?? '',
        minFocus: j['minFocus'] as String? ?? '',
        releaseDate: j['releaseDate'] as String? ?? '',
        note: j['note'] as String? ?? '',
        searchAliases: j['searchAliases'] as String? ?? '',
        coverage: j['coverage'] as String? ?? 'FULL',
        mtfGrade: j['mtfGrade'] as String?,
        apscGrade: j['apscGrade'] as String?,
        speedOverride: j['speedOverride'] as String?,
        motor: j['motor'] as String?,
        af: j['af'] as bool? ?? false,
        screwDrive: j['screwDrive'] as bool? ?? false,
        oisOverride: j['oisOverride'] as bool?,
      );

  List<String> get mountIds => [mount, ...otherMounts];

  List<Mount> get mounts => mountIds.map((e) => Meta.mounts[e]).whereType<Mount>().toList();

  String get mountLabel {
    final o = mountLabelOverride;
    if (o != null) return o;
    return mounts.map((m) => m.cn).join(' / ');
  }

  bool supports(String mountId) => mountIds.contains(mountId);

  bool get isEfs => mount == 'canon_ef' && model.startsWith('EF-S');

  bool get isZoom => focalMin != focalMax;

  String get focalLabel => isZoom ? '$focalMin-$focalMax' 'mm' : '${focalMin}mm';

  String get specLabel => '$focalLabel $aperture';

  String get display => '${Meta.brandCn(brand)} $model';

  String get priceLabel => priceRef > 0 ? '¥$priceRef' : '未收录';

  String get zoomType {
    if (id == 'hb_xcd135') return 'PRIME_TC';
    if (isZoom) return Meta.internalZoomIds.contains(id) ? 'INTERNAL' : 'EXTERNAL';
    return 'PRIME';
  }

  String get zoomLabel => Meta.cn('ZoomType', zoomType);

  bool get hasOis {
    final o = oisOverride;
    if (o != null) return o;
    final words = model
        .replaceAll('-', ' ')
        .replaceAll('（', ' ')
        .replaceAll('）', ' ')
        .split(' ')
        .where((e) => e.isNotEmpty);
    for (final w in words) {
      if (const ['IS', 'OSS', 'VR', 'OIS', 'VC', 'OS'].contains(w)) return true;
    }
    return false;
  }

  String? get evalGrade {
    final s = centerStars;
    if (s == null) return null;
    return Meta.mtfByStep(s);
  }

  String get grade {
    final e = evalGrade;
    if (e != null) return e;
    final m = mtfGrade;
    if (m != null) return m;
    final a = apscGrade;
    if (a != null) return a;
    if (priceRef >= 18000) return 'OUTSTANDING';
    if (priceRef >= 9000) return 'EXCELLENT';
    if (priceRef >= 4000) return 'VERY_GOOD';
    if (priceRef >= 1500) return 'GOOD';
    if (priceRef >= 600) return 'AVERAGE';
    return 'BAD';
  }

  bool get gradeIsOfficial => mtfGrade != null || centerStars != null;

  bool get gradeIsCharted => apscGrade != null;

  bool get gradeKnown => gradeIsOfficial || gradeIsCharted || priceRef > 0;

  String get centerGrade {
    if (centerStars != null) {
      return evalGrade ?? grade;
    }
    final sharp = Meta.sharpness[id];
    final eval = evalGrade;
    final candidate = sharp?.center.isNotEmpty == true ? sharp!.center : eval;
    if (candidate == null) return grade;
    if (gradeIsOfficial || gradeIsCharted) {
      return Meta.mtfStep(candidate) >= Meta.mtfStep(grade) ? candidate : grade;
    }
    return grade;
  }

  String get gradeSourceLabel {
    if (evalGrade != null) return '2026.11 评测表';
    if (mtfGrade != null) return '官方评级';
    if (apscGrade != null) return '半画幅天梯图';
    return priceRef <= 0 ? '价格未收录' : '价格估算';
  }

  String get afSpeed {
    final s = speedOverride;
    if (s != null) return s;
    const t1 = ['XD', 'HYPER_VCM', 'VCM', 'SSVCM', 'LINEAR'];
    const t2 = ['DDSSM', 'RING_SSM', 'NANO_USM', 'SWM', 'USM', 'HSM', 'USD', 'SSM', 'SAM', 'SDM'];
    const t3 = ['STM', 'PLM'];
    if (t1.contains(motor)) return 'T1';
    if (t2.contains(motor)) return 'T2';
    if (t3.contains(motor)) return 'T3';
    return 'T4';
  }

  String get speedLabel => af ? (screwDrive ? '四等（依赖机身马达）' : Meta.cn('AfSpeed', afSpeed)) : '四等（手动）';

  String get motorLabel {
    if (!af) return '手动对焦（无马达）';
    if (screwDrive) return '无内置马达（螺丝刀驱动，靠机身马达）';
    final m = motor;
    return m == null ? '未收录' : Meta.cn('MotorType', m);
  }

  String get resolvingLabel => gradeKnown ? Meta.mtfCn(grade) : '未评级';

  double? get starAdequateMp {
    final s = centerStars;
    if (s == null) return null;
    return ((Meta.stars['$s']?['adequateMp'] as num?) ?? 0).toDouble();
  }

  double? get starPlentyMp {
    final s = centerStars;
    if (s == null) return null;
    return ((Meta.stars['$s']?['plentyMp'] as num?) ?? 0).toDouble();
  }

  String? get starFeedLabel {
    final s = centerStars;
    if (s == null) return null;
    return Meta.stars['$s']?['feedLabel'] as String?;
  }
}

class Adapter {
  final String id, model, brand, from, to, af, note;
  final bool aperture, exif, focalReducer, screwDrive, stabilizer;
  final int priceRef;

  Adapter({
    required this.id,
    required this.model,
    required this.brand,
    required this.from,
    required this.to,
    required this.af,
    required this.aperture,
    required this.exif,
    required this.focalReducer,
    required this.screwDrive,
    required this.stabilizer,
    required this.note,
    required this.priceRef,
  });

  factory Adapter.from(Map<String, dynamic> j) => Adapter(
        id: j['id'] as String,
        model: j['model'] as String? ?? '',
        brand: j['brand'] as String? ?? 'OTHER',
        from: j['from'] as String? ?? '',
        to: j['to'] as String? ?? '',
        af: j['af'] as String? ?? 'NONE',
        aperture: j['aperture'] as bool? ?? false,
        exif: j['exif'] as bool? ?? false,
        focalReducer: j['focalReducer'] as bool? ?? false,
        screwDrive: j['screwDrive'] as bool? ?? false,
        stabilizer: j['stabilizer'] as bool? ?? false,
        note: j['note'] as String? ?? '',
        priceRef: (j['priceRef'] as num?)?.toInt() ?? 0,
      );

  String get display => model;

  String get route => '${Meta.mounts[from]?.cn ?? from} → ${Meta.mounts[to]?.cn ?? to}';
}

class Teleconverter {
  final String id, model, brand, mount, magnification, compatible, note;
  final int priceRef;

  Teleconverter({
    required this.id,
    required this.model,
    required this.brand,
    required this.mount,
    required this.magnification,
    required this.compatible,
    required this.note,
    required this.priceRef,
  });

  factory Teleconverter.from(Map<String, dynamic> j) => Teleconverter(
        id: j['id'] as String,
        model: j['model'] as String? ?? '',
        brand: j['brand'] as String? ?? 'OTHER',
        mount: j['mount'] as String? ?? '',
        magnification: j['magnification'] as String? ?? '',
        compatible: j['compatible'] as String? ?? '',
        note: j['note'] as String? ?? '',
        priceRef: (j['priceRef'] as num?)?.toInt() ?? 0,
      );

  String get display => model;
  String get mountCn => Meta.mounts[mount]?.cn ?? mount;
}

class MacroConverter {
  final String id, model, brand, mount, ratio, compatible, note;
  final int priceRef;

  MacroConverter({
    required this.id,
    required this.model,
    required this.brand,
    required this.mount,
    required this.ratio,
    required this.compatible,
    required this.note,
    required this.priceRef,
  });

  factory MacroConverter.from(Map<String, dynamic> j) => MacroConverter(
        id: j['id'] as String,
        model: j['model'] as String? ?? '',
        brand: j['brand'] as String? ?? 'OTHER',
        mount: j['mount'] as String? ?? '',
        ratio: j['ratio'] as String? ?? '',
        compatible: j['compatible'] as String? ?? '',
        note: j['note'] as String? ?? '',
        priceRef: (j['priceRef'] as num?)?.toInt() ?? 0,
      );

  String get display => model;
  String get mountCn => Meta.mounts[mount]?.cn ?? mount;
}

/// 匹配结论
class Dimension {
  final String title;
  final String value;
  final String detail;
  final String tone; // GOOD / WARN / BAD / MUTED

  Dimension(this.title, this.value, this.detail, this.tone);
}

class Suggestion {
  final String kind; // LENS / ADAPTER / TIP
  final String title;
  final String subtitle;
  final String? lensId;

  Suggestion(this.kind, this.title, this.subtitle, this.lensId);
}

class PickedAccessory {
  final Adapter? adapter;
  final Teleconverter? teleconverter;
  final MacroConverter? macro;

  PickedAccessory({this.adapter, this.teleconverter, this.macro});

  bool get isEmpty => adapter == null && teleconverter == null && macro == null;
}

class OpticsAssessment {
  final double pitchUm;
  final double equivalentMp;
  final String needGrade;
  final String lensGrade;
  final String level; // PLENTY / ENOUGH / TIGHT / SHORT
  final String detail;
  final bool measured;
  final double? mtfScore;

  OpticsAssessment(this.pitchUm, this.equivalentMp, this.needGrade, this.lensGrade,
      this.level, this.detail, this.measured, this.mtfScore);

  String get levelLabel => Meta.label('OpticalLevel', level) ?? level;
  String get levelHint => Meta.hint('OpticalLevel', level) ?? '';
}

class MatchResult {
  final Camera camera;
  final Lens lens;
  final Adapter? adapter;
  final int score;
  final String verdict;
  final List<Dimension> dimensions;
  final List<String> reasons;
  final List<Suggestion> suggestions;
  final String effectiveFocal;
  final double usableMp;
  final OpticsAssessment optics;
  final Teleconverter? teleconverter;
  final MacroConverter? macro;

  MatchResult(
    this.camera,
    this.lens,
    this.adapter,
    this.score,
    this.verdict,
    this.dimensions,
    this.reasons,
    this.suggestions,
    this.effectiveFocal,
    this.usableMp,
    this.optics,
    this.teleconverter,
    this.macro,
  );

  String get key => '${camera.id}:${lens.id}:${adapter?.id ?? '-'}';

  String get verdictLabel => Meta.label('Verdict', verdict) ?? verdict;
  String get verdictHint => Meta.hint('Verdict', verdict) ?? '';

  bool get isNo => verdict == 'NO';
}

/// 解析后的完整数据库
class GearData {
  final List<Camera> cameras;
  final List<Lens> lenses;
  final Map<String, Mount> mounts;
  final List<Adapter> adapters;
  final List<Teleconverter> teles;
  final Set<String> teleOk;
  final List<MacroConverter> macros;
  final Map<String, Map<String, String>> labels;

  GearData({
    required this.cameras,
    required this.lenses,
    required this.mounts,
    required this.adapters,
    required this.teles,
    required this.teleOk,
    required this.macros,
    required this.labels,
  });

  static GearData fromJsonString(String s) {
    final j = jsonDecode(s) as Map<String, dynamic>;
    Meta.enums = (j['enums'] as Map).cast<String, Map<String, dynamic>>();
    Meta.stars = (j['centerStars'] as Map).cast<String, dynamic>();
    Meta.sharpness = ((j['sharpness'] as Map).cast<String, dynamic>())
        .map((k, v) => MapEntry(k, Sharp.from((v as Map).cast<String, dynamic>())));
    Meta.mounts = ((j['mounts'] as Map).cast<String, dynamic>())
        .map((k, v) => MapEntry(k, Mount.from((v as Map).cast<String, dynamic>())));
    Meta.internalZoomIds = ((j['internalZoomIds'] as List).cast<String>()).toSet();
    Meta.teleOk = ((j['teleCompatibleLensIds'] as List).cast<String>()).toSet();
    Meta.dslrMountIds = ((j['dslrMountIds'] as List?)?.cast<String>() ?? const <String>[]).toSet();
    Meta.gimbalIds = ((j['gimbalIds'] as List?)?.cast<String>() ?? const <String>[]).toSet();

    final cameras = (j['cameras'] as List)
        .map((e) => Camera.from((e as Map).cast<String, dynamic>()))
        .toList();
    Meta.allCameras = cameras;

    return GearData(
      cameras: cameras,
      lenses: (j['lenses'] as List).map((e) => Lens.from((e as Map).cast<String, dynamic>())).toList(),
      mounts: Meta.mounts,
      adapters: (j['adapters'] as List).map((e) => Adapter.from((e as Map).cast<String, dynamic>())).toList(),
      teles: (j['teleconverters'] as List)
          .map((e) => Teleconverter.from((e as Map).cast<String, dynamic>()))
          .toList(),
      teleOk: Meta.teleOk,
      macros: (j['macros'] as List).map((e) => MacroConverter.from((e as Map).cast<String, dynamic>())).toList(),
      labels: (j['labels'] as Map).cast<String, Map<String, String>>(),
    );
  }
}
