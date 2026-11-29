import 'engine.dart';
import 'models.dart';

/// 场景定义（数据来自 APK 里的 Scene 枚举）
class SceneInfo {
  final String key;
  final String cn;
  final int lo;
  final int hi;
  final double? apertureAtMost;
  final bool needMacro;
  final bool needFastAf;
  final bool needStab;
  final String tip;

  const SceneInfo({
    required this.key,
    required this.cn,
    required this.lo,
    required this.hi,
    this.apertureAtMost,
    required this.needMacro,
    required this.needFastAf,
    required this.needStab,
    required this.tip,
  });

  String get rangeLabel => '$lo–$hi' 'mm';

  static List<SceneInfo> all() {
    final raw = Meta.enums['Scene'] ?? const {};
    final out = <SceneInfo>[];
    raw.forEach((k, v) {
      if (v is! Map) return;
      out.add(SceneInfo(
        key: k,
        cn: (v['cn'] as String?) ?? k,
        lo: (v['lo'] as num?)?.toInt() ?? 0,
        hi: (v['hi'] as num?)?.toInt() ?? 0,
        apertureAtMost: (v['apertureAtMost'] as num?)?.toDouble(),
        needMacro: v['needMacro'] == true,
        needFastAf: v['needFastAf'] == true,
        needStab: v['needStab'] == true,
        tip: (v['tip'] as String?) ?? '',
      ));
    });
    return out;
  }
}

class SceneFit {
  final SceneInfo scene;
  final String level; // GOOD / OK / POOR
  final String detail;

  const SceneFit(this.scene, this.level, this.detail);

  String get levelLabel => Meta.label('FitLevel', level) ?? level;
}

class SceneLensRow {
  final Lens lens;
  final List<SceneFit> fits;

  SceneLensRow(this.lens, this.fits);

  int get goodCount => fits.where((f) => f.level == 'GOOD').length;
  int get okCount => fits.where((f) => f.level == 'OK').length;
  int get poorCount => fits.where((f) => f.level == 'POOR').length;

  String get level {
    if (poorCount == 0 && okCount == 0) return 'GOOD';
    if (poorCount == 0 || (goodCount >= poorCount && goodCount > 0)) return 'OK';
    return 'POOR';
  }
}

/// 场景 <<>> 镜头匹配（SceneFitEngine / SceneLensEngine 移植）
class SceneEngine {
  final Engine engine;

  SceneEngine(this.engine);

  SceneFit fit(SceneInfo scene, Camera? camera, Lens lens) {
    final crop = camera != null ? engine.cropFactor(camera) : 1.0;
    final fMin = lens.focalMin * crop;
    final fMax = lens.focalMax * crop;

    if (fMin > scene.hi || fMax < scene.lo) {
      return SceneFit(scene, 'POOR',
          '焦段 ${lens.focalLabel}（等效 ${_fmt(fMin)}–${_fmt(fMax)}mm）和${scene.cn}常用的 ${scene.rangeLabel} 对不上');
    }

    final issues = <String>[];

    final apMax = scene.apertureAtMost;
    if (apMax != null) {
      final f = _fNumber(lens.aperture);
      if (f != null && f > apMax + 0.01) {
        issues.add('最大光圈 ${lens.aperture}，${scene.cn}更吃大光圈');
      }
    }

    if (scene.needMacro && !lens.model.toLowerCase().contains('macro')) {
      issues.add('不是微距结构，近摄放大倍率有限');
    }

    if (scene.needFastAf) {
      if (!lens.af) {
        return SceneFit(scene, 'POOR', '手动对焦镜头，${scene.cn}需要的追焦跟不上');
      }
      if (lens.afSpeed != 'T1') {
        issues.add('对焦速度${lens.speedLabel}，抓拍会吃力');
      }
    }

    if (scene.needStab && !lens.hasOis) {
      if (!(camera?.ibis ?? false)) {
        issues.add('机身和镜头都没有防抖，手持容易糊');
      }
    }

    if (issues.isEmpty) {
      return SceneFit(scene, 'GOOD', '焦段落在${scene.cn}常用区间，${scene.tip}');
    }
    return SceneFit(scene, issues.length == 1 ? 'OK' : 'POOR', issues.join('；'));
  }

  List<SceneLensRow> rank(Set<String> sceneKeys, Camera? camera, List<Lens> lenses) {
    final scenes = SceneInfo.all().where((s) => sceneKeys.contains(s.key)).toList();
    if (scenes.isEmpty) return const [];

    var pool = lenses;
    if (camera != null) {
      pool = lenses
          .where((l) =>
              l.supports(camera.mount) &&
              Meta.sensorRank(l.coverage) >= Meta.sensorRank(camera.sensor))
          .toList();
    }

    final apsc = camera?.sensor == 'APS_C';
    final rows = <SceneLensRow>[];
    for (final l in pool) {
      final fits = scenes.map((s) => fit(s, camera, l)).toList();
      if (fits.isNotEmpty) rows.add(SceneLensRow(l, fits));
    }

    int group(SceneLensRow r) {
      if (camera == null) return 0;
      final sameFormat = Meta.sensorRank(r.lens.coverage) == Meta.sensorRank(camera.sensor);
      final sameBrand = r.lens.brand == camera.brand;
      if (apsc) {
        final isApscCoverage = Meta.sensorRank(r.lens.coverage) == Meta.sensorRank('APS_C');
        if (isApscCoverage && sameBrand) return 0;
        if (isApscCoverage) return 1;
        return sameBrand ? 2 : 3;
      }
      return sameBrand ? 0 : 1;
    }

    rows.sort((a, b) {
      final g = group(a).compareTo(group(b));
      if (g != 0) return g;
      final gc = b.goodCount.compareTo(a.goodCount);
      if (gc != 0) return gc;
      final oc = b.okCount.compareTo(a.okCount);
      if (oc != 0) return oc;
      return b.lens.mtfScore.compareTo(a.lens.mtfScore);
    });
    return rows;
  }

  static String _fmt(double v) {
    final i = v.truncate();
    return (v - i).abs() < 0.001 ? '$i' : v.toStringAsFixed(1);
  }

  static double? _fNumber(String aperture) {
    final m = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(aperture);
    return double.tryParse(m?.group(1) ?? '');
  }
}
