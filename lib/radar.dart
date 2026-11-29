import 'dart:math' as math;

import 'models.dart';

class RadarAxis {
  final String label;
  final double value; // 0..1
  final String raw;

  const RadarAxis(this.label, this.value, this.raw);
}

/// 六维雷达图，数值口径移植自 Radar.kt
class Radar {
  static const double _mpFull = 61.0;
  static const double _focusFull = 759.0;
  static const double _ibisFull = 8.5;
  static const double _fpsFull = 30.0;

  static double _clamp(double v, double lo, double hi) => v < lo ? lo : (v > hi ? hi : v);

  // ---------------------------------------------------------------- 机身

  static List<RadarAxis> camera(Camera c) {
    final focus = _focusPoints(c.afSpec);
    final stops = _ibisStops(c.ibisText);
    final video = c.videoSpec;

    final resolution = RadarAxis('解析力', _clamp(c.mp / _mpFull, 0.08, 1.0), '${_trimMp(c.mp)}MP');

    final focusAxis = RadarAxis(
      '对焦覆盖',
      focus > 0 ? _clamp(focus / _focusFull, 0.1, 1.0) : 0.35,
      focus > 0 ? '$focus 点' : '未收录',
    );

    double stabScore;
    String stabText;
    if (!c.ibis) {
      stabScore = 0.08;
      stabText = '无';
    } else if (stops > 0) {
      stabScore = _clamp(stops / _ibisFull, 0.25, 1.0);
      stabText = '${_trimNum(stops)} 档';
    } else {
      stabScore = 0.55;
      stabText = '有';
    }

    final fps = _fpsOf(c);

    return [
      resolution,
      focusAxis,
      RadarAxis('机身防抖', stabScore, stabText),
      RadarAxis('视频规格', _videoScore(video), _videoShort(video)),
      RadarAxis('连拍速度', fps > 0 ? _clamp(fps / _fpsFull, 0.1, 1.0) : 0.3,
          fps > 0 ? '${_trimNum(fps)} fps' : '未收录'),
      _priceAxis(c),
    ];
  }

  static int _focusPoints(String text) {
    final m = RegExp(r'(\d+)\s*点').allMatches(text);
    var best = 0;
    for (final x in m) {
      final v = int.tryParse(x.group(1) ?? '') ?? 0;
      if (v > best) best = v;
    }
    return best;
  }

  static double _ibisStops(String text) {
    final m = RegExp(r'(\d+(?:\.\d+)?)\s*档').firstMatch(text);
    return double.tryParse(m?.group(1) ?? '') ?? 0;
  }

  static double _fpsOf(Camera c) {
    if (c.burstFps > 0) return c.burstFps;
    final matches = RegExp(r'(\d{1,3}(?:\.\d+)?)\s*fps', caseSensitive: false)
        .allMatches('${c.burstText} ${c.highlights.join(' ')}');
    var best = 0.0;
    for (final m in matches) {
      final v = double.tryParse(m.group(1) ?? '') ?? 0;
      if (v > best) best = v;
    }
    return best;
  }

  static double _videoScore(String s) {
    if (s.isEmpty) return 0.3;
    if (s.contains('8K')) return 1.0;
    if (s.contains('7K')) return 0.92;
    if (s.contains('6K')) return 0.84;
    if (s.contains('无 4K') || s.contains('1080') || s.contains('FHD')) return 0.3;
    if (s.contains('4K120')) return 0.88;
    if (s.contains('4K60')) return 0.72;
    return s.contains('4K') ? 0.62 : 0.45;
  }

  static String _videoShort(String v) {
    if (v.isEmpty) return '未收录';
    final cut = v.split('，').first.split('/').first.trim();
    return cut.length > 9 ? cut.substring(0, 9) : cut;
  }

  /// 价格友好度：与同画幅机型比较（原版按机身形态分组，此处以画幅近似）
  static RadarAxis _priceAxis(Camera c) {
    if (c.priceRef <= 0) return const RadarAxis('价格友好', 0.35, '未收录');
    final peers = _peerPrices[c.sensor]!;
    final lo = peers.reduce(math.min);
    final hi = peers.reduce(math.max);
    final score = hi <= lo ? 0.6 : _clamp((hi - c.priceRef) / (hi - lo), 0.05, 1.0);
    return RadarAxis('价格友好', score, '¥${c.priceRef}');
  }

  static final Map<String, List<int>> _peerPrices = () {
    final m = <String, List<int>>{};
    for (final c in Meta.allCameras) {
      if (c.priceRef <= 0) continue;
      m.putIfAbsent(c.sensor, () => []).add(c.priceRef);
    }
    return m;
  }();

  // ---------------------------------------------------------------- 镜头

  static List<RadarAxis> lens(Lens l) {
    final sharp = Meta.sharpness[l.id];
    final centerGrade = l.centerGrade;
    final cornerGrade = (sharp?.corner.isNotEmpty == true) ? sharp!.corner : l.grade;

    final adequate = l.starAdequateMp ??
        (l.gradeIsCharted
            ? Meta.mtfApscAdequate(l.centerGrade)
            : Meta.mtfAdequate(l.centerGrade));

    final ap = _apertureOf(l.aperture);

    String centerRaw;
    if (sharp != null) {
      centerRaw = Meta.mtfEn(centerGrade);
    } else if (l.centerStars != null) {
      centerRaw = '评测表 ${l.centerStars}★';
    } else {
      centerRaw = l.gradeKnown ? '估算 ${Meta.mtfEn(l.grade)}' : '未评级';
    }

    String cornerRaw;
    if (sharp != null) {
      cornerRaw = Meta.mtfEn(cornerGrade);
    } else {
      cornerRaw = l.gradeKnown ? '估算 ${Meta.mtfEn(l.grade)}' : '未评级';
    }

    String feedRaw;
    if (l.starFeedLabel != null) {
      feedRaw = l.starFeedLabel!;
    } else if (l.gradeKnown) {
      feedRaw = adequate >= 100 ? '任何机身' : '${adequate.toInt()}MP';
    } else {
      feedRaw = '未收录';
    }

    return [
      RadarAxis('中心锐度', l.gradeKnown ? _gradeValue(centerGrade) : 0.12, centerRaw),
      RadarAxis('边角锐度', (sharp != null || l.gradeKnown) ? _gradeValue(cornerGrade) : 0.12, cornerRaw),
      RadarAxis('解析上限', _clamp(adequate / _mpFull, 0.12, 1.0), feedRaw),
      RadarAxis('最大光圈', _apertureScore(ap), l.aperture),
      RadarAxis('对焦速度', l.af ? _afValue(l.afSpeed) : 0.12, l.speedLabel),
      RadarAxis('光学防抖', l.hasOis ? 1.0 : 0.12, l.hasOis ? '有' : '无'),
    ];
  }

  static double _gradeValue(String g) => _clamp(Meta.mtfStep(g) / 6.0, 0.16, 1.0);

  static double _afValue(String s) => switch (s) {
        'T1' => 1.0,
        'T2' => 0.78,
        'T3' => 0.55,
        _ => 0.28,
      };

  static double _apertureScore(double f) {
    if (f <= 0) return 0.3;
    return _clamp(1.0 - (math.log(f / 1.2) / math.ln2) / (math.log(5.25) / math.ln2), 0.15, 1.0);
  }

  static double _apertureOf(String ap) {
    final m = RegExp(r'[FfTt](\d+(?:\.\d)?)').firstMatch(ap);
    return double.tryParse(m?.group(1) ?? '') ?? 0;
  }

  static String _trimMp(double mp) {
    final v = (mp * 10).round();
    final frac = v % 10;
    final whole = v ~/ 10;
    return frac == 0 ? '$whole' : '$whole.$frac';
  }

  static String _trimNum(double v) {
    final i = v.truncate();
    return (v - i).abs() < 0.01 ? '$i' : '${(v * 10).truncate() / 10}';
  }
}
