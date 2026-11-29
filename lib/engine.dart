import 'dart:math' as math;

import 'models.dart';

/// 镜头适配引擎：从原 App 的 Engine.kt 逐条移植。
class Engine {
  final GearData gear;
  Engine(this.gear);

  final Map<String, List<MatchResult>> _cache = {};

  // ---------------------------------------------------------------- 基础换算

  List<Adapter> adaptersBetween(Lens lens, Camera camera) {
    return gear.adapters
        .where((a) => lens.mountIds.contains(a.from) && a.to == camera.mount)
        .toList();
  }

  Adapter? bestAdapter(Lens lens, Camera camera) {
    var list = adaptersBetween(lens, camera);
    if (list.isEmpty) return null;
    final needsReducer = Meta.sensorRank(lens.coverage) < Meta.sensorRank(camera.sensor);
    final reducers = list.where((a) => a.focalReducer).toList();
    final plain = list.where((a) => !a.focalReducer).toList();
    if (needsReducer && reducers.isNotEmpty) {
      list = reducers;
    } else if (plain.isNotEmpty) {
      list = plain;
    }
    final sorted = [...list]..sort((a, b) => _afOrdinal(a.af).compareTo(_afOrdinal(b.af)));
    return sorted.first;
  }

  static int _afOrdinal(String af) => const ['FULL', 'LIMITED', 'NONE'].indexOf(af) < 0
      ? 9
      : const ['FULL', 'LIMITED', 'NONE'].indexOf(af);

  bool adapterFits(Adapter a, Lens lens, Camera camera) =>
      lens.mountIds.contains(a.from) && a.to == camera.mount;

  double parseMag(String text) {
    final m = RegExp(r'\d+(?:\.\d+)?').firstMatch(text);
    if (m == null) return 1.0;
    return double.tryParse(m.group(0)!) ?? 1.0;
  }

  double cropFactor(Camera camera) {
    switch (camera.sensor) {
      case 'ACTION':
      case 'DRONE':
      case 'FULL':
        return 1.0;
      case 'FOUR_THIRDS':
      case 'M43':
        return 2.0;
      case 'APS_C':
        return camera.brand == 'CANON' ? 1.6 : 1.5;
      case 'APS_H':
        return 1.3;
      case 'MEDIUM':
        return 0.79;
      default:
        return 1.0;
    }
  }

  double sensorAreaMm2(Camera camera) {
    if (camera.brand == 'CANON' && camera.sensor == 'APS_C') return 332.0;
    return Meta.sensorArea(camera.sensor);
  }

  double usableMegapixels(Camera camera, Lens lens) {
    double f;
    if (camera.sensor == 'FULL' && lens.coverage == 'APS_C') {
      f = 1.5;
    } else if (camera.sensor == 'APS_C' && lens.coverage == 'M43') {
      f = 1.33;
    } else if (camera.sensor == 'MEDIUM' && lens.coverage == 'FULL') {
      f = 1.26;
    } else if (camera.sensor == 'MEDIUM' && lens.coverage == 'APS_C') {
      f = 1.9;
    } else {
      f = 1.0;
    }
    return camera.mp / (f * f);
  }

  String fmt1(double v) => ((v * 10).round() / 10.0).toString();

  double pitchUm(Camera camera) => math.sqrt(sensorAreaMm2(camera) / camera.mp);

  String pitchLabel(Camera camera) => fmt1(pitchUm(camera));

  double equivalentMp(Camera camera) {
    if (camera.sensor == 'APS_C') {
      final c = cropFactor(camera);
      return camera.mp * c * c;
    }
    final p = pitchUm(camera);
    return 864.0 / (p * p);
  }

  String equivalentMpLabel(Camera camera) => fmt1(equivalentMp(camera));

  double apscPixels(Camera camera) {
    switch (camera.sensor) {
      case 'ACTION':
      case 'DRONE':
      case 'APS_C':
        return camera.mp;
      case 'FOUR_THIRDS':
      case 'M43':
        return camera.mp * 371.0 / 225.0;
      case 'APS_H':
        return camera.mp * 371.0 / 548.0;
      case 'FULL':
        return camera.mp * 371.0 / 864.0;
      case 'MEDIUM':
        return camera.mp * 371.0 / 1452.0;
      default:
        return camera.mp;
    }
  }

  String fullFrameNeedGrade(Camera camera) {
    final eq = equivalentMp(camera);
    // 从 OUTSTANDING 往下找第一个 adequateMp + 0.6 >= eq 的档位
    for (var i = 5; i >= 0; i--) {
      final g = Meta.mtfByStep(i + 1);
      if (Meta.mtfAdequate(g) + 0.6 >= eq) return g;
    }
    return 'OUTSTANDING';
  }

  String apscNeedGrade(Camera camera) {
    final px = apscPixels(camera);
    for (var i = 5; i >= 0; i--) {
      final g = Meta.mtfByStep(i + 1);
      if (Meta.mtfApscAdequate(g) + 0.6 >= px) return g;
    }
    return 'OUTSTANDING';
  }

  String neededGrade(Camera camera) => fullFrameNeedGrade(camera);

  // ---------------------------------------------------------------- 画质评估

  OpticsAssessment assessOptics(Camera camera, Lens lens, bool focalReducer) {
    final pitch = pitchUm(camera);
    final stars = lens.centerStars;
    final apscMode = lens.gradeIsCharted && stars == null;

    final eq = apscMode ? apscPixels(camera) : equivalentMp(camera);
    final need = apscMode ? apscNeedGrade(camera) : fullFrameNeedGrade(camera);

    var centerGrade = lens.centerGrade;
    if (focalReducer) centerGrade = Meta.mtfLower(centerGrade);
    if (stars == null && Meta.sensorRank(lens.coverage) > Meta.sensorRank(camera.sensor)) {
      centerGrade = Meta.mtfLift(centerGrade);
    }

    final step = Meta.mtfStep(centerGrade);
    final adequate = stars != null
        ? ((Meta.stars['$step']?['adequateMp'] as num?) ?? 0).toDouble()
        : (apscMode ? Meta.mtfApscAdequate(centerGrade) : Meta.mtfAdequate(centerGrade));
    final plenty = stars != null
        ? ((Meta.stars['$step']?['plentyMp'] as num?) ?? 0).toDouble()
        : (apscMode ? Meta.mtfApscPlenty(centerGrade) : Meta.mtfPlenty(centerGrade));

    final f = apscMode ? 1.5 : 2.0;

    String level;
    if (stars != null && stars <= 2 && eq <= adequate + 0.6) {
      level = 'TIGHT';
    } else if (eq <= plenty + 0.6) {
      level = 'PLENTY';
    } else if (eq <= adequate + 0.6) {
      level = 'ENOUGH';
    } else if (adequate > 0 && eq <= f * adequate) {
      level = 'TIGHT';
    } else {
      level = 'SHORT';
    }

    final pitchLabel = fmt1(pitch);
    final eqLabel = fmt1(eq);

    String source;
    if (stars != null) {
      source = '评测表 $stars★';
    } else if (lens.centerGrade != lens.grade) {
      source = '中心锐度 ${Meta.mtfEn(lens.centerGrade)}（整体 ${Meta.mtfEn(lens.grade)}，${lens.gradeSourceLabel}）';
    } else if (lens.gradeIsOfficial) {
      source = '官方等级 ${Meta.mtfEn(lens.grade)}';
    } else if (lens.gradeIsCharted) {
      source = '半画幅天梯图等级 ${Meta.mtfEn(lens.grade)}';
    } else {
      source = '无评级，按参考价估算';
    }

    String body;
    if (stars != null && camera.sensor == 'APS_C') {
      body = '机身 ${camera.mp}MP（${fmt1(cropFactor(camera))}× 裁切，同密度等效 $eqLabel MP）';
    } else if (apscMode) {
      body = '机身 $eqLabel MP（APS-C 口径）';
    } else {
      body = '机身像素间距 $pitchLabel μm，等效 $eqLabel MP';
    }

    String capability;
    if (stars != null) {
      switch (stars) {
        case 6:
          capability = '评测表 6★：能达到甚至超过 6100 万像素，100% 放大依然锐利';
          break;
        case 5:
          capability = '评测表 5★：能达到 6100 万像素，100% 放大略逊于 6★';
          break;
        case 4:
          capability = '评测表 4★：能达到 3300 万像素，100% 放大开始发软';
          break;
        case 3:
          capability = '评测表 3★：能达到 2400 万像素，100% 放大清晰度欠佳';
          break;
        case 2:
          capability = '评测表 2★：只能勉强应付 2400 万像素';
          break;
        default:
          capability = '评测表 1★：勉强应付 2000 万像素，效果很差';
      }
    } else if (apscMode) {
      capability = '天梯图按 2400 万像素 APS-C 基准，这一档中心能完全发挥 ${fmt1(adequate)}MP 以内';
    } else {
      capability = '按中心锐度，这一档能完全发挥 ${fmt1(adequate)}MP 以内';
    }

    final gradeEn = Meta.mtfEn(centerGrade);
    String detail;
    switch (level) {
      case 'PLENTY':
        detail = '$body；这支镜头是 $gradeEn（$source），$capability，还有余量。';
        break;
      case 'ENOUGH':
        detail = '$body；这支镜头是 $gradeEn（$source），$capability，正好对上这个像素。';
        break;
      case 'TIGHT':
        detail = '$body；这支镜头只有 $gradeEn（$source），$capability，100% 放大会看出软，收缩一两档能救回来。';
        break;
      default:
        detail = '$body；这支镜头只有 $gradeEn（$source），$capability，喂不饱这颗传感器。';
    }

    return OpticsAssessment(
      pitch,
      eq,
      need,
      centerGrade,
      level,
      detail,
      lens.gradeIsOfficial || lens.gradeIsCharted,
      lens.mtfScore,
    );
  }

  // ---------------------------------------------------------------- 核心评估

  MatchResult evaluate(Camera camera, Lens lens, [PickedAccessory? picked]) {
    final direct = lens.supports(camera.mount);
    final selectedAdapter = picked?.adapter;
    final Adapter? adapter;
    if (selectedAdapter == null || !adapterFits(selectedAdapter, lens, camera)) {
      adapter = direct ? null : bestAdapter(lens, camera);
    } else {
      adapter = selectedAdapter;
    }
    final adapterMismatch = selectedAdapter != null && !adapterFits(selectedAdapter, lens, camera);

    final tele = picked?.teleconverter;
    final mag = tele != null ? parseMag(tele.magnification) : 1.0;

    bool teleMountMismatch = false;
    if (tele != null) {
      teleMountMismatch = !(lens.mountIds.contains(tele.mount) && camera.mount == tele.mount);
    }
    final teleIncompatible = tele != null && !teleMountMismatch && !gear.teleOk.contains(lens.id);

    final macro = picked?.macro;
    bool macroMountMismatch = false;
    if (macro != null) {
      macroMountMismatch = !(lens.mountIds.contains(macro.mount) && camera.mount == macro.mount);
    }

    final hasAccessory = picked != null && !picked.isEmpty;

    final dimensions = <Dimension>[];
    final reasons = <String>[];
    final suggestions = <Suggestion>[];

    final crop = cropFactor(camera);
    final focalMin = (lens.focalMin * crop * mag).round();
    final focalMax = (lens.focalMax * crop * mag).round();
    final focalText = focalMin == focalMax ? '${focalMin}mm' : '$focalMin-${focalMax}mm';
    final usableMp = usableMegapixels(camera, lens);
    final optics = assessOptics(camera, lens, adapter?.focalReducer ?? false);

    final screwDriveOnly = lens.af &&
        lens.screwDrive &&
        (adapter != null ? !adapter.screwDrive : !camera.afMotor);

    // ---------- 物理装不上
    if (adapterMismatch || teleMountMismatch || macroMountMismatch || teleIncompatible) {
      if (adapterMismatch) {
        dimensions.add(Dimension(
          '所选转接环',
          '无法安装',
          '${selectedAdapter.display}（${selectedAdapter.route}）与 ${lens.mountLabel} 镜头 / ${camera.mountObj.cn} 机身卡口不匹配',
          'BAD',
        ));
        reasons.add('你选的 ${selectedAdapter.display}（${selectedAdapter.route}）装不到这组 ${camera.mountObj.cn} 机身 + ${lens.mountLabel} 镜头上，物理上无法使用。');
      } else if (teleMountMismatch) {
        dimensions.add(Dimension(
          '增距镜',
          '无法安装',
          '${tele!.display} 为 ${tele.mountCn} 卡口，与镜头 ${lens.mountLabel} / 机身 ${camera.mountObj.cn} 不匹配',
          'BAD',
        ));
        reasons.add('${tele.display} 是 ${tele.mountCn} 卡口增距镜，这支 ${lens.mountLabel} 镜头配 ${camera.mountObj.cn} 机身接不上；兼容说明：${tele.compatible}');
      } else if (teleIncompatible) {
        dimensions.add(Dimension(
          '增距镜',
          '无法安装',
          '这支 ${lens.display} 不在 ${tele.display} 的兼容镜头范围内，不能加装增距镜',
          'BAD',
        ));
        reasons.add('${tele.display} 只兼容指定的原厂长焦镜头；${lens.display} 不在兼容范围内，加装后无法正确对焦、光圈与 EXIF 也不能正常传递。兼容说明：${tele.compatible}');
      } else {
        dimensions.add(Dimension(
          '近摄转换器',
          '无法安装',
          '${macro!.display} 为 ${macro.mountCn} 卡口，与镜头 ${lens.mountLabel} / 机身 ${camera.mountObj.cn} 不匹配',
          'BAD',
        ));
        reasons.add('${macro.display} 是 ${macro.mountCn} 卡口近摄转换器，与这支 ${lens.mountLabel} 镜头 / ${camera.mountObj.cn} 机身不匹配；${macro.compatible}');
      }
      addAlternatives(suggestions, camera, lens);
      return MatchResult(camera, lens, null, 0, 'NO', dimensions, reasons, suggestions,
          '$focalText（等效 35mm）', usableMp, optics, tele, macro);
    }

    // ---------- EF-S 装 EF 全画幅
    if (camera.mount == 'canon_ef' && camera.sensor == 'FULL' && lens.isEfs) {
      dimensions.add(Dimension('卡口', '无法安装', 'EF-S 半画幅镜头后组突出，EF 全画幅单反装不上', 'BAD'));
      reasons.add('这支是佳能 EF-S 半画幅专用镜头，后组伸入机身较多，物理上无法安装到 EF 全画幅单反（5D / 6D / 1D 系列等），不能靠转接或裁切使用。');
      suggestions.add(Suggestion('TIP', '全画幅机身请选 EF 全画幅镜头',
          '挑型号为 EF / EF L 的镜头即可；EF-S 镜头只能用于佳能 APS-C 单反（如 800D、90D、7D 系列）。', null));
      addAlternatives(suggestions, camera, lens);
      return MatchResult(camera, lens, null, 0, 'NO', dimensions, reasons, suggestions,
          '$focalText（等效 35mm）', usableMp, optics, null, null);
    }

    int score;
    if (direct) {
      dimensions.add(Dimension('卡口', '直连 ${camera.mountObj.cn}', '无需转接环', 'GOOD'));
      score = 100;
    } else if (adapter != null) {
      dimensions.add(Dimension('卡口', '需转接 · ${adapter.display}', adapter.route,
          adapter.af == 'FULL' ? 'GOOD' : 'WARN'));
      reasons.add('机身是 ${camera.mountObj.cn} 卡口、镜头是 ${lens.mountLabel} 卡口，中间必须加转接环。');
      final penalty = adapter.af == 'FULL' ? 4 : (adapter.af == 'LIMITED' ? 12 : 28);
      score = 100 - penalty;
      suggestions.add(Suggestion(
        'ADAPTER',
        adapter.display,
        '参考价 ¥${adapter.priceRef} · ${Meta.cn('AfLevel', adapter.af)}'
            '${adapter.note.isNotEmpty ? ' · ' : ''}${adapter.note}',
        null,
      ));
      final chosen = adapter;
      final others = adaptersBetween(lens, camera).where((a) => a.id != chosen.id).toList();
      if (others.isNotEmpty) {
        suggestions.add(Suggestion(
          'ADAPTER',
          '另有 ${others.length} 个可选转接环',
          others.map((a) => '${a.display}（¥${a.priceRef}，${Meta.cn('AfLevel', a.af)}）').join('、'),
          null,
        ));
      }
    } else {
      dimensions.add(Dimension('卡口', '无法连接',
          '${lens.mountLabel} 与 ${camera.mountObj.cn} 之间没有可用转接环', 'BAD'));
      reasons.add('库里没有 ${lens.mountLabel} → ${camera.mountObj.cn} 的转接方案，这套组合物理上装不上去。');
      addAlternatives(suggestions, camera, lens);
      return MatchResult(camera, lens, null, 0, 'NO', dimensions, reasons, suggestions,
          '$focalText（等效 35mm）', usableMp, optics, null, null);
    }

    // ---------- 画幅覆盖
    if (Meta.sensorRank(lens.coverage) >= Meta.sensorRank(camera.sensor)) {
      dimensions.add(Dimension('画幅覆盖', '完全覆盖',
          '${Meta.sensorCn(lens.coverage)} 像场 ≥ ${camera.sensorCn} 画幅', 'GOOD'));
    } else if (adapter != null && adapter.focalReducer) {
      dimensions.add(Dimension('画幅覆盖', '减焦后接近覆盖', '0.71x 增光减焦，四角仍有轻微暗角', 'WARN'));
      reasons.add('${Meta.sensorCn(lens.coverage)} 像场经 0.71x 增光减焦后基本能盖满 ${camera.sensorCn}，但边缘失光和边角画质会下降。');
      score -= 34;
    } else if (camera.sensor == 'MEDIUM') {
      dimensions.add(Dimension('画幅覆盖', '明显暗角甚至黑圈',
          '${Meta.sensorCn(lens.coverage)} 像场盖不住 44×33 中画幅', 'BAD'));
      reasons.add('中画幅传感器比 ${Meta.sensorCn(lens.coverage)} 大一圈，镜头像场不够，四角会出现明显暗角或黑圈，只能后期裁切。');
      score -= 38;
    } else if (camera.sensor == 'FULL' && lens.coverage == 'APS_C') {
      dimensions.add(Dimension('画幅覆盖', '需开 APS-C 裁切模式',
          '约 ${usableMp.round()} 万像素可用', 'WARN'));
      reasons.add('APS-C 镜头的像场盖不住全画幅，机身会强制裁切到 APS-C 画幅，像素掉到约 ${usableMp.round()} 万。');
      score -= 20;
    } else {
      dimensions.add(Dimension('画幅覆盖', '暗角 / 黑圈',
          '${Meta.sensorCn(lens.coverage)} 像场小于 ${camera.sensorCn}', 'BAD'));
      reasons.add('像场不够，画面四角会有黑圈或严重暗角。');
      score -= 36;
    }

    // ---------- 自动对焦
    if (!lens.af) {
      dimensions.add(Dimension('自动对焦', '仅手动', '这颗镜头本身没有自动对焦', 'WARN'));
      reasons.add('镜头本身是手动对焦设计，靠机身峰值/放大辅助对焦。');
      score -= 18;
    } else if (screwDriveOnly) {
      dimensions.add(Dimension('自动对焦', '仅手动（螺丝刀镜头）',
          adapter == null ? '机身没有对焦马达' : '转接环不带螺丝刀马达', 'WARN'));
      reasons.add(adapter == null
          ? '这支 AF / AF-D 镜头靠机身螺丝刀马达驱动，而这台机身没有马达，只能手动对焦；光圈仍可由机身联动。'
          : '这支 AF / AF-D 镜头没有内置马达，${adapter.display} 也不带螺丝刀马达，转接后只能手动对焦，光圈要在镜头上手动设定。');
      score -= 22;
    } else if (adapter == null) {
      dimensions.add(Dimension('自动对焦', '原生全速', '机身与镜头同一套协议', 'GOOD'));
    } else if (adapter.af == 'FULL') {
      dimensions.add(Dimension('自动对焦', '转接后接近原生',
          '原厂转接方案，${Meta.cn('AfLevel', adapter.af)}', 'GOOD'));
    } else if (adapter.af == 'LIMITED') {
      dimensions.add(Dimension('自动对焦', '可自动对焦，速度下降',
          Meta.cn('AfLevel', adapter.af), 'WARN'));
      reasons.add('转接环要把卡口协议翻译一遍，追焦速度和暗光对焦成功率都不如原生。');
    } else {
      dimensions.add(Dimension('自动对焦', '只能用 MF', '该转接环不传递自动对焦协议', 'BAD'));
      reasons.add('这个转接环是纯机械的，自动对焦完全用不了。');
    }

    // ---------- 对焦速度
    if (lens.af && !screwDriveOnly) {
      var speed = lens.afSpeed;
      if (adapter != null) speed = _slower(speed);
      switch (speed) {
        case 'T1':
          dimensions.add(Dimension('对焦速度', '一等', 'XD / HyperVCM / 线性马达，追焦反应直接', 'GOOD'));
          break;
        case 'T2':
          dimensions.add(Dimension('对焦速度', '二等',
              adapter != null ? '转接后比原生再慢一档' : '环形超声 / DDSSM 马达，够用但不是运动首选', 'GOOD'));
          break;
        case 'T3':
          dimensions.add(Dimension('对焦速度', '三等',
              adapter != null ? '转接后落到四等，追焦明显吃力' : 'STM 步进马达，日常够用，极速追焦不如线性',
              adapter != null ? 'WARN' : 'GOOD'));
          break;
        default:
          dimensions.add(Dimension('对焦速度', '四等',
              adapter != null ? '转接后仍是最慢一档，只适合静态题材' : 'DC 直流马达，追焦最慢', 'WARN'));
          if (adapter == null) {
            reasons.add('这颗镜头对焦是四等（最慢一档），拍运动、抓拍会吃力，静态题材没问题。');
            score -= 4;
          }
      }
    }

    // ---------- 副厂 E 口连拍限制
    final thirdPartyE = lens.af && lens.mount == 'sony_e' && lens.brand != 'SONY' && lens.brand != 'ZEISS';
    double burst = camera.burstFps;
    if (burst <= 0) {
      final matches = RegExp(r'(\d+(?:\.\d+)?)\s*fps',
              caseSensitive: false)
          .allMatches('${camera.burstText}；${camera.highlights.join('；')}');
      final values = matches
          .map((m) => double.tryParse(m.group(1) ?? ''))
          .whereType<double>()
          .toList();
      burst = values.isEmpty ? 0 : values.reduce(math.max);
    }
    if (thirdPartyE && camera.mount == 'sony_e' && burst >= 15) {
      final cap = burst >= 20 ? 15 : 10;
      final penalty = burst >= 60 ? 10 : (burst >= 30 ? 8 : 6);
      dimensions.add(Dimension('连拍', '副厂镜头有限制', '官方未承诺满速，实际通常约 ${cap}fps 或更低', 'WARN'));
      reasons.add('机身最高约 ${burst.round()}fps，但这支副厂 E 口镜头没有索尼的原厂连拍授权，AF/AE 追踪下通常只能到约 ${cap}fps；需要极限连拍时应优先原厂镜头。');
      score -= penalty;
    }

    // ---------- 光圈控制
    final apertureOk = (adapter?.aperture ?? true) && lens.af && (!screwDriveOnly || adapter == null);
    if (!apertureOk) {
      final note = (screwDriveOnly && adapter != null)
          ? '螺丝刀镜头转接后无电子光圈'
          : (lens.af ? '转接环不传递光圈信号' : '手动镜头无电子触点');
      dimensions.add(Dimension('光圈控制', '机内不可调', note, 'WARN'));
      reasons.add('机内无法电子控制光圈，只能用手拧光圈环，A 档/程序自动会失效。');
      score -= 14;
    } else {
      dimensions.add(Dimension('光圈控制', '机内可调', '机身拨轮直接控制', 'GOOD'));
    }

    // ---------- 防抖
    final lensStab = lens.hasOis && (adapter?.stabilizer ?? true);
    if (camera.ibis && lensStab) {
      dimensions.add(Dimension('防抖', '机身 + 镜头协同', '双防抖可用', 'GOOD'));
    } else if (camera.ibis) {
      dimensions.add(Dimension('防抖', '仅机身五轴',
          lens.hasOis ? '镜头防抖未能传递' : '镜头无光学防抖', 'GOOD'));
    } else if (lensStab) {
      dimensions.add(Dimension('防抖', '仅镜头光学防抖', '机身无防抖', 'WARN'));
    } else {
      dimensions.add(Dimension('防抖', '无防抖', '机身与镜头都没有', 'WARN'));
      if (lens.focalMax >= 100) {
        reasons.add('长焦段又没有防抖，手持出片率会明显下降，建议带脚架或提高快门。');
        score -= 6;
      }
    }

    // ---------- EXIF
    final exifOk = (adapter?.exif ?? true) && lens.af && (!screwDriveOnly || adapter == null);
    if (!exifOk) {
      final note = (screwDriveOnly && adapter != null)
          ? '无 CPU 触点的镜头转接后读不到'
          : (lens.af ? '转接后镜头信息读不到' : '手动镜头无电子触点');
      dimensions.add(Dimension('文件信息', 'EXIF 不完整', note, 'WARN'));
      reasons.add('机身读不到镜头信息，EXIF 里焦距/光圈可能缺失或不准。');
      score -= 5;
    } else {
      dimensions.add(Dimension('文件信息', 'EXIF 完整', '焦距、光圈、镜头型号都会写入', 'GOOD'));
    }

    // ---------- 等效视角
    dimensions.add(Dimension('等效视角', focalText, '按 $crop× 裁剪系数换算到 35mm', 'MUTED'));

    // ---------- 增距镜 / 近摄
    if (tele != null) {
      final stops = mag >= 2.0 ? '2' : (mag >= 1.7 ? '1.5' : '1');
      final penalty = mag >= 2.0 ? 10 : (mag >= 1.7 ? 8 : 6);
      dimensions.add(Dimension('增距镜', '${tele.display} · ${tele.magnification}',
          '焦距 ×${fmt1(mag)}，最大光圈约减 $stops 档；${tele.compatible}', 'WARN'));
      reasons.add('加装 ${tele.display}（${tele.magnification}）后焦距延长到 $focalText，最大光圈约减 $stops 档，二次放大后解析力和暗光对焦都会打折。'
          '${tele.note.isNotEmpty ? ' ${tele.note}' : ''}');
      score -= penalty;
    }
    if (macro != null) {
      dimensions.add(Dimension('近摄转换器', macro.ratio, macro.compatible, 'MUTED'));
      reasons.add('加装 ${macro.display} 后提升近摄放大倍率：${macro.ratio}。'
          '${macro.note.isNotEmpty ? ' ${macro.note}' : ''}');
    }

    // ---------- 画质匹配
    final tone = switch (optics.level) {
      'PLENTY' || 'ENOUGH' => 'GOOD',
      'TIGHT' => 'WARN',
      _ => 'BAD',
    };
    dimensions.add(Dimension(
      '画质匹配',
      '${optics.levelLabel} · ${Meta.mtfEn(optics.lensGrade)}',
      '等效 ${fmt1(optics.equivalentMp)}MP，机身要 ${Meta.mtfEn(optics.needGrade)} 以上',
      tone,
    ));
    if (optics.level == 'SHORT') {
      score -= 13;
      reasons.add('镜头解析力明显跟不上机身像素密度，这颗传感器的高像素发挥不出来，属于「镜头拖机身后腿」。');
    } else if (optics.level == 'TIGHT') {
      score -= 6;
      reasons.add('镜头解析力比机身像素密度要求低一档，全开光圈和画面四角会明显发软，收缩到 F4–F5.6 能改善。');
    }

    // ---------- 替代建议
    if (adapter != null) {
      addAlternatives(suggestions, camera, lens);
      if (!suggestions.any((s) => s.kind == 'TIP')) {
        suggestions.add(Suggestion('TIP', '追焦、连拍、视频这些场景，原生卡口更稳',
            '转接环本质是协议翻译，静态拍摄问题不大，动态题材容易掉链子。', null));
      }
    } else if (score < 85) {
      addAlternatives(suggestions, camera, lens);
    }

    final clamped = score.clamp(0, 100);
    String verdict;
    if (clamped >= 93) {
      verdict = (adapter != null || hasAccessory) ? 'GOOD' : 'NATIVE';
    } else if (clamped >= 78) {
      verdict = 'GOOD';
    } else if (clamped >= 58) {
      verdict = 'COMPROMISE';
    } else if (clamped >= 32) {
      verdict = 'RISKY';
    } else {
      verdict = 'NO';
    }

    return MatchResult(camera, lens, adapter, clamped, verdict, dimensions, reasons,
        suggestions, '$focalText（等效 35mm）', usableMp, optics, tele, macro);
  }

  static String _slower(String speed) => switch (speed) {
        'T1' => 'T2',
        'T2' => 'T3',
        'T3' => 'T4',
        _ => 'T4',
      };

  void addAlternatives(List<Suggestion> out, Camera camera, Lens lens) {
    final pool = gear.lenses
        .where((l) => l.id != lens.id)
        .where((l) => l.supports(camera.mount))
        .where((l) => Meta.sensorRank(l.coverage) >= Meta.sensorRank(camera.sensor))
        .where((l) => l.focalMin <= lens.focalMax && lens.focalMin <= l.focalMax)
        .toList();

    pool.sort((a, b) {
      final o = overlap(b, lens).compareTo(overlap(a, lens));
      if (o != 0) return o;
      if (a.priceRef != b.priceRef) return a.priceRef.compareTo(b.priceRef);
      // 并列时用 id 兜底，保证与网页版输出完全一致（Dart 的 List.sort 不保证稳定）
      return a.id.compareTo(b.id);
    });
    final take = pool.take(3).toList();
    if (take.isEmpty) {
      out.add(Suggestion('TIP', '同卡口没有覆盖这段焦段的全画幅镜头',
          '这台机身的卡口在这段焦段选择很少，可以考虑转接或者换一个焦段。', null));
      return;
    }
    for (final l in take) {
      out.add(Suggestion('LENS', '原生替代 · ${l.display}', '${l.specLabel} · 参考价 ¥${l.priceRef}', l.id));
    }
  }

  int overlap(Lens a, Lens b) =>
      math.max(0, math.min(a.focalMax, b.focalMax) - math.max(a.focalMin, b.focalMin));

  List<MatchResult> lensesFor(Camera camera) {
    final key = 'camera:${camera.id}';
    final hit = _cache[key];
    if (hit != null) return hit;
    final list = gear.lenses.map((l) => evaluate(camera, l)).toList();
    list.sort((a, b) {
      final c = b.score.compareTo(a.score);
      return c != 0 ? c : a.lens.model.compareTo(b.lens.model);
    });
    _cache[key] = list;
    return list;
  }

  List<MatchResult> camerasFor(Lens lens) {
    final key = 'lens:${lens.id}';
    final hit = _cache[key];
    if (hit != null) return hit;
    final list = gear.cameras.map((c) => evaluate(c, lens)).toList();
    list.sort((a, b) {
      final c = b.score.compareTo(a.score);
      return c != 0 ? c : a.camera.model.compareTo(b.camera.model);
    });
    _cache[key] = list;
    return list;
  }
}
