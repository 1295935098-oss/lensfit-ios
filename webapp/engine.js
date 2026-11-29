/* 镜配 · 网页版引擎
 * 与 Flutter 版 lib/engine.dart 逐条对应，数据来自同一个 gear.json。
 * 纯函数，不依赖 DOM，可在 Node 里直接跑测试。
 */
(function (root) {
  'use strict';

  var G = null;      // gear.json 解析后的对象
  var CAM = {};      // id -> camera
  var LEN = {};      // id -> lens
  var ADA = {};      // id -> adapter

  function init(gear) {
    G = gear;
    CAM = {}; LEN = {}; ADA = {};
    gear.cameras.forEach(function (c) { CAM[c.id] = c; });
    gear.lenses.forEach(function (l) { LEN[l.id] = l; });
    gear.adapters.forEach(function (a) {
      // Dart 侧 Adapter.route / display 是 getter，JSON 里没有，这里补上
      a.display = a.model;
      a.route = Meta.mount(a.from).cn + ' → ' + Meta.mount(a.to).cn;
      ADA[a.id] = a;
    });
    (gear.teleconverters || []).forEach(function (t) { t.display = t.model; t.mountCn = Meta.mount(t.mount).cn; });
    (gear.macros || []).forEach(function (m) { m.display = m.model; m.mountCn = Meta.mount(m.mount).cn; });
  }

  // ------------------------------------------------------------ 元数据

  function e(group, name) {
    var g = (G.enums && G.enums[group]) || {};
    return g[name] || {};
  }
  var MTF_ORDER = ['BAD', 'AVERAGE', 'GOOD', 'VERY_GOOD', 'EXCELLENT', 'OUTSTANDING'];

  var Meta = {
    brandCn: function (b) { return e('Brand', b).cn || b; },
    sensorRank: function (s) { return e('SensorSize', s).rank || 0; },
    sensorCn: function (s) { return e('SensorSize', s).cn || s; },
    sensorArea: function (s) { return e('SensorSize', s).areaMm2 || 0; },
    mtfStep: function (g) { return e('MtfGrade', g).step || 1; },
    mtfEn: function (g) { return e('MtfGrade', g).en || g; },
    mtfCn: function (g) { return e('MtfGrade', g).cn || g; },
    mtfAdequate: function (g) { return e('MtfGrade', g).adequateMp || 0; },
    mtfPlenty: function (g) { return e('MtfGrade', g).plentyMp || 0; },
    mtfApscAdequate: function (g) { return e('MtfGrade', g).apscAdequateMp || 0; },
    mtfApscPlenty: function (g) { return e('MtfGrade', g).apscPlentyMp || 0; },
    mtfLift: function (g) {
      var i = MTF_ORDER.indexOf(g);
      return i < 0 ? g : MTF_ORDER[Math.min(MTF_ORDER.length - 1, i + 1)];
    },
    mtfLower: function (g) {
      var i = MTF_ORDER.indexOf(g);
      return i < 0 ? g : MTF_ORDER[Math.max(0, i - 1)];
    },
    mtfByStep: function (step) { return MTF_ORDER[Math.max(0, Math.min(5, step - 1))]; },
    cn: function (group, name) { return e(group, name).cn || name; },
    label: function (group, name) { return e(group, name).label || name; },
    hint: function (group, name) { return e(group, name).hint || ''; },
    mount: function (id) { return G.mounts[id] || { id: id, cn: id, brand: 'OTHER', format: 'FULL', flange: 0 }; }
  };

  // ------------------------------------------------------------ 镜头派生属性

  function mountIds(l) { return [l.mount].concat(l.otherMounts || []); }
  function mountsOf(l) { return mountIds(l).map(Meta.mount); }
  function mountLabel(l) {
    if (l.mountLabelOverride) return l.mountLabelOverride;
    return mountsOf(l).map(function (m) { return m.cn; }).join(' / ');
  }
  function isZoom(l) { return l.focalMin !== l.focalMax; }
  function focalLabel(l) { return (isZoom(l) ? l.focalMin + '-' + l.focalMax : '' + l.focalMin) + 'mm'; }
  function specLabel(l) { return focalLabel(l) + ' ' + l.aperture; }
  function display(l) { return Meta.brandCn(l.brand) + ' ' + l.model; }
  function priceLabel(x) { return x.priceRef > 0 ? '¥' + x.priceRef : '未收录'; }
  function isEfs(l) { return l.mount === 'canon_ef' && l.model.indexOf('EF-S') === 0; }

  function hasOis(l) {
    if (l.oisOverride !== null && l.oisOverride !== undefined) return !!l.oisOverride;
    var words = String(l.model).replace(/-/g, ' ').replace(/（/g, ' ').replace(/）/g, ' ').split(' ');
    return words.some(function (w) { return ['IS', 'OSS', 'VR', 'OIS', 'VC', 'OS'].indexOf(w) >= 0; });
  }

  function evalGrade(l) {
    if (l.centerStars == null) return null;
    return Meta.mtfByStep(l.centerStars);
  }
  function grade(l) {
    var g1 = evalGrade(l);
    if (g1) return g1;
    if (l.mtfGrade) return l.mtfGrade;
    if (l.apscGrade) return l.apscGrade;
    var p = l.priceRef;
    if (p >= 18000) return 'OUTSTANDING';
    if (p >= 9000) return 'EXCELLENT';
    if (p >= 4000) return 'VERY_GOOD';
    if (p >= 1500) return 'GOOD';
    if (p >= 600) return 'AVERAGE';
    return 'BAD';
  }
  function gradeIsOfficial(l) { return l.mtfGrade != null || l.centerStars != null; }
  function gradeIsCharted(l) { return l.apscGrade != null; }
  function gradeKnown(l) { return gradeIsOfficial(l) || gradeIsCharted(l) || l.priceRef > 0; }

  function centerGrade(l) {
    if (l.centerStars != null) return evalGrade(l) || grade(l);
    var sharp = G.sharpness[l.id];
    var ev = evalGrade(l);
    var cand = (sharp && sharp.center) ? sharp.center : ev;
    if (!cand) return grade(l);
    if (gradeIsOfficial(l) || gradeIsCharted(l)) {
      return Meta.mtfStep(cand) >= Meta.mtfStep(grade(l)) ? cand : grade(l);
    }
    return grade(l);
  }

  function gradeSourceLabel(l) {
    if (evalGrade(l)) return '2026.11 评测表';
    if (l.mtfGrade) return '官方评级';
    if (l.apscGrade) return '半画幅天梯图';
    return l.priceRef <= 0 ? '价格未收录' : '价格估算';
  }

  function afSpeed(l) {
    if (l.speedOverride) return l.speedOverride;
    var t1 = ['XD', 'HYPER_VCM', 'VCM', 'SSVCM', 'LINEAR'];
    var t2 = ['DDSSM', 'RING_SSM', 'NANO_USM', 'SWM', 'USM', 'HSM', 'USD', 'SSM', 'SAM', 'SDM'];
    var t3 = ['STM', 'PLM'];
    if (t1.indexOf(l.motor) >= 0) return 'T1';
    if (t2.indexOf(l.motor) >= 0) return 'T2';
    if (t3.indexOf(l.motor) >= 0) return 'T3';
    return 'T4';
  }
  function speedLabel(l) {
    if (!l.af) return '四等（手动）';
    return l.screwDrive ? '四等（依赖机身马达）' : Meta.cn('AfSpeed', afSpeed(l));
  }
  function motorLabel(l) {
    if (!l.af) return '手动对焦（无马达）';
    if (l.screwDrive) return '无内置马达（螺丝刀驱动，靠机身马达）';
    return l.motor ? Meta.cn('MotorType', l.motor) : '未收录';
  }

  // ------------------------------------------------------------ 引擎

  var Engine = {
    adaptersBetween: function (lens, camera) {
      return G.adapters.filter(function (a) {
        return mountIds(lens).indexOf(a.from) >= 0 && a.to === camera.mount;
      });
    },

    afOrdinal: function (af) {
      var i = ['FULL', 'LIMITED', 'NONE'].indexOf(af);
      return i < 0 ? 9 : i;
    },

    bestAdapter: function (lens, camera) {
      var list = Engine.adaptersBetween(lens, camera);
      if (!list.length) return null;
      var needReducer = Meta.sensorRank(lens.coverage) < Meta.sensorRank(camera.sensor);
      var reducers = list.filter(function (a) { return a.focalReducer; });
      var plain = list.filter(function (a) { return !a.focalReducer; });
      if (needReducer && reducers.length) list = reducers;
      else if (plain.length) list = plain;
      list = list.slice().sort(function (a, b) { return Engine.afOrdinal(a.af) - Engine.afOrdinal(b.af); });
      return list[0];
    },

    adapterFits: function (a, lens, camera) {
      return mountIds(lens).indexOf(a.from) >= 0 && a.to === camera.mount;
    },

    parseMag: function (text) {
      var m = String(text).match(/\d+(?:\.\d+)?/);
      return m ? parseFloat(m[0]) : 1.0;
    },

    cropFactor: function (c) {
      switch (c.sensor) {
        case 'ACTION': case 'DRONE': case 'FULL': return 1.0;
        case 'FOUR_THIRDS': case 'M43': return 2.0;
        case 'APS_C': return c.brand === 'CANON' ? 1.6 : 1.5;
        case 'APS_H': return 1.3;
        case 'MEDIUM': return 0.79;
        default: return 1.0;
      }
    },

    sensorAreaMm2: function (c) {
      if (c.brand === 'CANON' && c.sensor === 'APS_C') return 332.0;
      return Meta.sensorArea(c.sensor);
    },

    usableMegapixels: function (camera, lens) {
      var f;
      if (camera.sensor === 'FULL' && lens.coverage === 'APS_C') f = 1.5;
      else if (camera.sensor === 'APS_C' && lens.coverage === 'M43') f = 1.33;
      else if (camera.sensor === 'MEDIUM' && lens.coverage === 'FULL') f = 1.26;
      else if (camera.sensor === 'MEDIUM' && lens.coverage === 'APS_C') f = 1.9;
      else f = 1.0;
      return camera.mp / (f * f);
    },

    // Dart: String.valueOf(roundToInt(v*10)/10.0f) —— 整数也带 .0
    fmt1: function (v) { return (Math.round(v * 10) / 10).toFixed(1); },
    // Dart double.toString()：整数补 .0，其余原样（0.79 不会被四舍五入成 0.8）
    dartNum: function (v) { return Number.isInteger(v) ? v.toFixed(1) : String(v); },

    pitchUm: function (c) { return Math.sqrt(Engine.sensorAreaMm2(c) / c.mp); },
    pitchLabel: function (c) { return Engine.fmt1(Engine.pitchUm(c)); },

    equivalentMp: function (c) {
      if (c.sensor === 'APS_C') {
        var k = Engine.cropFactor(c);
        return c.mp * k * k;
      }
      var p = Engine.pitchUm(c);
      return 864.0 / (p * p);
    },
    equivalentMpLabel: function (c) { return Engine.fmt1(Engine.equivalentMp(c)); },

    apscPixels: function (c) {
      switch (c.sensor) {
        case 'ACTION': case 'DRONE': case 'APS_C': return c.mp;
        case 'FOUR_THIRDS': case 'M43': return c.mp * 371.0 / 225.0;
        case 'APS_H': return c.mp * 371.0 / 548.0;
        case 'FULL': return c.mp * 371.0 / 864.0;
        case 'MEDIUM': return c.mp * 371.0 / 1452.0;
        default: return c.mp;
      }
    },

    fullFrameNeedGrade: function (c) {
      var eq = Engine.equivalentMp(c);
      for (var i = 5; i >= 0; i--) {
        var g = Meta.mtfByStep(i + 1);
        if (Meta.mtfAdequate(g) + 0.6 >= eq) return g;
      }
      return 'OUTSTANDING';
    },
    apscNeedGrade: function (c) {
      var px = Engine.apscPixels(c);
      for (var i = 5; i >= 0; i--) {
        var g = Meta.mtfByStep(i + 1);
        if (Meta.mtfApscAdequate(g) + 0.6 >= px) return g;
      }
      return 'OUTSTANDING';
    },
    neededGrade: function (c) { return Engine.fullFrameNeedGrade(c); },

    assessOptics: function (camera, lens, focalReducer) {
      var pitch = Engine.pitchUm(camera);
      var stars = lens.centerStars;
      var apscMode = gradeIsCharted(lens) && stars == null;

      var eq = apscMode ? Engine.apscPixels(camera) : Engine.equivalentMp(camera);
      var need = apscMode ? Engine.apscNeedGrade(camera) : Engine.fullFrameNeedGrade(camera);

      var cg = centerGrade(lens);
      if (focalReducer) cg = Meta.mtfLower(cg);
      if (stars == null && Meta.sensorRank(lens.coverage) > Meta.sensorRank(camera.sensor)) {
        cg = Meta.mtfLift(cg);
      }

      var step = Meta.mtfStep(cg);
      var starInfo = (G.centerStars && G.centerStars[String(step)]) || {};
      var adequate = stars != null ? (starInfo.adequateMp || 0)
        : (apscMode ? Meta.mtfApscAdequate(cg) : Meta.mtfAdequate(cg));
      var plenty = stars != null ? (starInfo.plentyMp || 0)
        : (apscMode ? Meta.mtfApscPlenty(cg) : Meta.mtfPlenty(cg));

      var f = apscMode ? 1.5 : 2.0;
      var level;
      if (stars != null && stars <= 2 && eq <= adequate + 0.6) level = 'TIGHT';
      else if (eq <= plenty + 0.6) level = 'PLENTY';
      else if (eq <= adequate + 0.6) level = 'ENOUGH';
      else if (adequate > 0 && eq <= f * adequate) level = 'TIGHT';
      else level = 'SHORT';

      var pitchLabel = Engine.fmt1(pitch);
      var eqLabel = Engine.fmt1(eq);

      var source;
      if (stars != null) source = '评测表 ' + stars + '★';
      else if (centerGrade(lens) !== grade(lens)) {
        source = '中心锐度 ' + Meta.mtfEn(centerGrade(lens)) + '（整体 ' + Meta.mtfEn(grade(lens)) + '，' + gradeSourceLabel(lens) + '）';
      } else if (gradeIsOfficial(lens)) source = '官方等级 ' + Meta.mtfEn(grade(lens));
      else if (gradeIsCharted(lens)) source = '半画幅天梯图等级 ' + Meta.mtfEn(grade(lens));
      else source = '无评级，按参考价估算';

      var body;
      if (stars != null && camera.sensor === 'APS_C') {
        body = '机身 ' + Engine.dartNum(camera.mp) + 'MP（' + Engine.fmt1(Engine.cropFactor(camera)) + '× 裁切，同密度等效 ' + eqLabel + ' MP）';
      } else if (apscMode) {
        body = '机身 ' + eqLabel + ' MP（APS-C 口径）';
      } else {
        body = '机身像素间距 ' + pitchLabel + ' μm，等效 ' + eqLabel + ' MP';
      }

      var capability;
      if (stars != null) {
        var map = {
          6: '评测表 6★：能达到甚至超过 6100 万像素，100% 放大依然锐利',
          5: '评测表 5★：能达到 6100 万像素，100% 放大略逊于 6★',
          4: '评测表 4★：能达到 3300 万像素，100% 放大开始发软',
          3: '评测表 3★：能达到 2400 万像素，100% 放大清晰度欠佳',
          2: '评测表 2★：只能勉强应付 2400 万像素'
        };
        capability = map[stars] || '评测表 1★：勉强应付 2000 万像素，效果很差';
      } else if (apscMode) {
        capability = '天梯图按 2400 万像素 APS-C 基准，这一档中心能完全发挥 ' + Engine.fmt1(adequate) + 'MP 以内';
      } else {
        capability = '按中心锐度，这一档能完全发挥 ' + Engine.fmt1(adequate) + 'MP 以内';
      }

      var gradeEn = Meta.mtfEn(cg);
      var detail;
      if (level === 'PLENTY') detail = body + '；这支镜头是 ' + gradeEn + '（' + source + '），' + capability + '，还有余量。';
      else if (level === 'ENOUGH') detail = body + '；这支镜头是 ' + gradeEn + '（' + source + '），' + capability + '，正好对上这个像素。';
      else if (level === 'TIGHT') detail = body + '；这支镜头只有 ' + gradeEn + '（' + source + '），' + capability + '，100% 放大会看出软，收缩一两档能救回来。';
      else detail = body + '；这支镜头只有 ' + gradeEn + '（' + source + '），' + capability + '，喂不饱这颗传感器。';

      return {
        pitchUm: pitch, equivalentMp: eq, needGrade: need, lensGrade: cg,
        level: level, detail: detail,
        measured: gradeIsOfficial(lens) || gradeIsCharted(lens),
        mtfScore: lens.mtfScore
      };
    },

    evaluate: function (camera, lens, picked) {
      picked = picked || {};
      var direct = mountIds(lens).indexOf(camera.mount) >= 0;
      var selectedAdapter = picked.adapter || null;
      var adapter;
      if (!selectedAdapter || !Engine.adapterFits(selectedAdapter, lens, camera)) {
        adapter = direct ? null : Engine.bestAdapter(lens, camera);
      } else {
        adapter = selectedAdapter;
      }
      var adapterMismatch = !!selectedAdapter && !Engine.adapterFits(selectedAdapter, lens, camera);

      var tele = picked.teleconverter || null;
      var mag = tele ? Engine.parseMag(tele.magnification) : 1.0;
      var teleMountMismatch = false;
      if (tele) {
        teleMountMismatch = !(mountIds(lens).indexOf(tele.mount) >= 0 && camera.mount === tele.mount);
      }
      var teleOkIds = G.teleCompatibleLensIds || [];
      var teleIncompatible = !!tele && !teleMountMismatch && teleOkIds.indexOf(lens.id) < 0;

      var macro = picked.macro || null;
      var macroMountMismatch = false;
      if (macro) {
        macroMountMismatch = !(mountIds(lens).indexOf(macro.mount) >= 0 && camera.mount === macro.mount);
      }

      var hasAccessory = !!(picked.adapter || picked.teleconverter || picked.macro);
      var dims = [], reasons = [], sugs = [];

      var crop = Engine.cropFactor(camera);
      var fMin = Math.round(lens.focalMin * crop * mag);
      var fMax = Math.round(lens.focalMax * crop * mag);
      var focalText = fMin === fMax ? fMin + 'mm' : fMin + '-' + fMax + 'mm';
      var usableMp = Engine.usableMegapixels(camera, lens);
      var optics = Engine.assessOptics(camera, lens, adapter ? !!adapter.focalReducer : false);

      var screwOnly = lens.af && lens.screwDrive &&
        (adapter ? !adapter.screwDrive : !camera.afMotor);

      function dim(title, value, detail, tone) { dims.push({ title: title, value: value, detail: detail, tone: tone }); }
      function addAlternatives() {
        var pool = G.lenses.filter(function (l) {
          if (l.id === lens.id) return false;
          if (mountIds(l).indexOf(camera.mount) < 0) return false;
          if (Meta.sensorRank(l.coverage) < Meta.sensorRank(camera.sensor)) return false;
          return l.focalMin <= lens.focalMax && lens.focalMin <= l.focalMax;
        });
        pool.sort(function (a, b) {
          var o = Engine.overlap(b, lens) - Engine.overlap(a, lens);
          if (o !== 0) return o;
          if (a.priceRef !== b.priceRef) return a.priceRef - b.priceRef;
          return a.id < b.id ? -1 : (a.id > b.id ? 1 : 0);
        });
        var take = pool.slice(0, 3);
        if (!take.length) {
          sugs.push({ kind: 'TIP', title: '同卡口没有覆盖这段焦段的全画幅镜头', subtitle: '这台机身的卡口在这段焦段选择很少，可以考虑转接或者换一个焦段。', lensId: null });
          return;
        }
        take.forEach(function (l) {
          sugs.push({ kind: 'LENS', title: '原生替代 · ' + display(l), subtitle: specLabel(l) + ' · 参考价 ¥' + l.priceRef, lensId: l.id });
        });
      }

      var mountCn = Meta.mount(camera.mount).cn;

      // 物理装不上
      if (adapterMismatch || teleMountMismatch || macroMountMismatch || teleIncompatible) {
        if (adapterMismatch) {
          dim('所选转接环', '无法安装',
            selectedAdapter.model + '（' + selectedAdapter.route + '）与 ' + mountLabel(lens) + ' 镜头 / ' + mountCn + ' 机身卡口不匹配', 'BAD');
          reasons.push('你选的 ' + selectedAdapter.model + ' 装不到这组 ' + mountCn + ' 机身 + ' + mountLabel(lens) + ' 镜头上，物理上无法使用。');
        } else if (teleMountMismatch) {
          dim('增距镜', '无法安装',
            tele.model + ' 为 ' + Meta.mount(tele.mount).cn + ' 卡口，与镜头 ' + mountLabel(lens) + ' / 机身 ' + mountCn + ' 不匹配', 'BAD');
          reasons.push(tele.model + ' 是 ' + Meta.mount(tele.mount).cn + ' 卡口增距镜，这支 ' + mountLabel(lens) + ' 镜头配 ' + mountCn + ' 机身接不上；兼容说明：' + tele.compatible);
        } else if (teleIncompatible) {
          dim('增距镜', '无法安装', '这支 ' + display(lens) + ' 不在 ' + tele.model + ' 的兼容镜头范围内，不能加装增距镜', 'BAD');
          reasons.push(tele.model + ' 只兼容指定的原厂长焦镜头；' + display(lens) + ' 不在兼容范围内，加装后无法正确对焦、光圈与 EXIF 也不能正常传递。兼容说明：' + tele.compatible);
        } else {
          dim('近摄转换器', '无法安装',
            macro.model + ' 为 ' + Meta.mount(macro.mount).cn + ' 卡口，与镜头 ' + mountLabel(lens) + ' / 机身 ' + mountCn + ' 不匹配', 'BAD');
          reasons.push(macro.model + ' 是 ' + Meta.mount(macro.mount).cn + ' 卡口近摄转换器，与这支 ' + mountLabel(lens) + ' 镜头 / ' + mountCn + ' 机身不匹配；' + macro.compatible);
        }
        addAlternatives();
        return mkResult(camera, lens, null, 0, 'NO', dims, reasons, sugs, focalText + '（等效 35mm）', usableMp, optics, tele, macro);
      }

      // EF-S 装 EF 全画幅
      if (camera.mount === 'canon_ef' && camera.sensor === 'FULL' && isEfs(lens)) {
        dim('卡口', '无法安装', 'EF-S 半画幅镜头后组突出，EF 全画幅单反装不上', 'BAD');
        reasons.push('这支是佳能 EF-S 半画幅专用镜头，后组伸入机身较多，物理上无法安装到 EF 全画幅单反（5D / 6D / 1D 系列等），不能靠转接或裁切使用。');
        sugs.push({ kind: 'TIP', title: '全画幅机身请选 EF 全画幅镜头', subtitle: '挑型号为 EF / EF L 的镜头即可；EF-S 镜头只能用于佳能 APS-C 单反（如 800D、90D、7D 系列）。', lensId: null });
        addAlternatives();
        return mkResult(camera, lens, null, 0, 'NO', dims, reasons, sugs, focalText + '（等效 35mm）', usableMp, optics, null, null);
      }

      var score;
      if (direct) {
        dim('卡口', '直连 ' + mountCn, '无需转接环', 'GOOD');
        score = 100;
      } else if (adapter) {
        dim('卡口', '需转接 · ' + adapter.model, adapter.route, adapter.af === 'FULL' ? 'GOOD' : 'WARN');
        reasons.push('机身是 ' + mountCn + ' 卡口、镜头是 ' + mountLabel(lens) + ' 卡口，中间必须加转接环。');
        var penalty = adapter.af === 'FULL' ? 4 : (adapter.af === 'LIMITED' ? 12 : 28);
        score = 100 - penalty;
        sugs.push({
          kind: 'ADAPTER', title: adapter.model,
          subtitle: '参考价 ¥' + adapter.priceRef + ' · ' + Meta.cn('AfLevel', adapter.af) + (adapter.note ? ' · ' + adapter.note : ''),
          lensId: null
        });
        var others = Engine.adaptersBetween(lens, camera).filter(function (a) { return a.id !== adapter.id; });
        if (others.length) {
          sugs.push({
            kind: 'ADAPTER', title: '另有 ' + others.length + ' 个可选转接环',
            subtitle: others.map(function (a) { return a.model + '（¥' + a.priceRef + '，' + Meta.cn('AfLevel', a.af) + '）'; }).join('、'),
            lensId: null
          });
        }
      } else {
        dim('卡口', '无法连接', mountLabel(lens) + ' 与 ' + mountCn + ' 之间没有可用转接环', 'BAD');
        reasons.push('库里没有 ' + mountLabel(lens) + ' → ' + mountCn + ' 的转接方案，这套组合物理上装不上去。');
        addAlternatives();
        return mkResult(camera, lens, null, 0, 'NO', dims, reasons, sugs, focalText + '（等效 35mm）', usableMp, optics, null, null);
      }

      // 画幅覆盖
      if (Meta.sensorRank(lens.coverage) >= Meta.sensorRank(camera.sensor)) {
        dim('画幅覆盖', '完全覆盖', Meta.sensorCn(lens.coverage) + ' 像场 ≥ ' + Meta.sensorCn(camera.sensor) + ' 画幅', 'GOOD');
      } else if (adapter && adapter.focalReducer) {
        dim('画幅覆盖', '减焦后接近覆盖', '0.71x 增光减焦，四角仍有轻微暗角', 'WARN');
        reasons.push(Meta.sensorCn(lens.coverage) + ' 像场经 0.71x 增光减焦后基本能盖满 ' + Meta.sensorCn(camera.sensor) + '，但边缘失光和边角画质会下降。');
        score -= 34;
      } else if (camera.sensor === 'MEDIUM') {
        dim('画幅覆盖', '明显暗角甚至黑圈', Meta.sensorCn(lens.coverage) + ' 像场盖不住 44×33 中画幅', 'BAD');
        reasons.push('中画幅传感器比 ' + Meta.sensorCn(lens.coverage) + ' 大一圈，镜头像场不够，四角会出现明显暗角或黑圈，只能后期裁切。');
        score -= 38;
      } else if (camera.sensor === 'FULL' && lens.coverage === 'APS_C') {
        dim('画幅覆盖', '需开 APS-C 裁切模式', '约 ' + Math.round(usableMp) + ' 万像素可用', 'WARN');
        reasons.push('APS-C 镜头的像场盖不住全画幅，机身会强制裁切到 APS-C 画幅，像素掉到约 ' + Math.round(usableMp) + ' 万。');
        score -= 20;
      } else {
        dim('画幅覆盖', '暗角 / 黑圈', Meta.sensorCn(lens.coverage) + ' 像场小于 ' + Meta.sensorCn(camera.sensor), 'BAD');
        reasons.push('像场不够，画面四角会有黑圈或严重暗角。');
        score -= 36;
      }

      // 自动对焦
      if (!lens.af) {
        dim('自动对焦', '仅手动', '这颗镜头本身没有自动对焦', 'WARN');
        reasons.push('镜头本身是手动对焦设计，靠机身峰值/放大辅助对焦。');
        score -= 18;
      } else if (screwOnly) {
        dim('自动对焦', '仅手动（螺丝刀镜头）', adapter ? '转接环不带螺丝刀马达' : '机身没有对焦马达', 'WARN');
        reasons.push(adapter
          ? '这支 AF / AF-D 镜头没有内置马达，' + adapter.model + ' 也不带螺丝刀马达，转接后只能手动对焦，光圈要在镜头上手动设定。'
          : '这支 AF / AF-D 镜头靠机身螺丝刀马达驱动，而这台机身没有马达，只能手动对焦；光圈仍可由机身联动。');
        score -= 22;
      } else if (!adapter) {
        dim('自动对焦', '原生全速', '机身与镜头同一套协议', 'GOOD');
      } else if (adapter.af === 'FULL') {
        dim('自动对焦', '转接后接近原生', '原厂转接方案，' + Meta.cn('AfLevel', adapter.af), 'GOOD');
      } else if (adapter.af === 'LIMITED') {
        dim('自动对焦', '可自动对焦，速度下降', Meta.cn('AfLevel', adapter.af), 'WARN');
        reasons.push('转接环要把卡口协议翻译一遍，追焦速度和暗光对焦成功率都不如原生。');
      } else {
        dim('自动对焦', '只能用 MF', '该转接环不传递自动对焦协议', 'BAD');
        reasons.push('这个转接环是纯机械的，自动对焦完全用不了。');
      }

      // 对焦速度
      if (lens.af && !screwOnly) {
        var sp = afSpeed(lens);
        if (adapter) sp = { T1: 'T2', T2: 'T3', T3: 'T4', T4: 'T4' }[sp] || 'T4';
        if (sp === 'T1') dim('对焦速度', '一等', 'XD / HyperVCM / 线性马达，追焦反应直接', 'GOOD');
        else if (sp === 'T2') dim('对焦速度', '二等', adapter ? '转接后比原生再慢一档' : '环形超声 / DDSSM 马达，够用但不是运动首选', 'GOOD');
        else if (sp === 'T3') dim('对焦速度', '三等', adapter ? '转接后落到四等，追焦明显吃力' : 'STM 步进马达，日常够用，极速追焦不如线性', adapter ? 'WARN' : 'GOOD');
        else {
          dim('对焦速度', '四等', adapter ? '转接后仍是最慢一档，只适合静态题材' : 'DC 直流马达，追焦最慢', 'WARN');
          if (!adapter) { reasons.push('这颗镜头对焦是四等（最慢一档），拍运动、抓拍会吃力，静态题材没问题。'); score -= 4; }
        }
      }

      // 副厂 E 口连拍限制
      var thirdPartyE = lens.af && lens.mount === 'sony_e' && lens.brand !== 'SONY' && lens.brand !== 'ZEISS';
      var burst = camera.burstFps;
      if (!(burst > 0)) {
        var matches = (String(camera.burstText) + '；' + (camera.highlights || []).join('；')).match(/(\d+(?:\.\d+)?)\s*fps/gi) || [];
        var vals = matches.map(function (m) { return parseFloat(m); }).filter(function (v) { return !isNaN(v); });
        burst = vals.length ? Math.max.apply(null, vals) : 0;
      }
      if (thirdPartyE && camera.mount === 'sony_e' && burst >= 15) {
        var cap = burst >= 20 ? 15 : 10;
        var pen = burst >= 60 ? 10 : (burst >= 30 ? 8 : 6);
        dim('连拍', '副厂镜头有限制', '官方未承诺满速，实际通常约 ' + cap + 'fps 或更低', 'WARN');
        reasons.push('机身最高约 ' + Math.round(burst) + 'fps，但这支副厂 E 口镜头没有索尼的原厂连拍授权，AF/AE 追踪下通常只能到约 ' + cap + 'fps；需要极限连拍时应优先原厂镜头。');
        score -= pen;
      }

      // 光圈控制
      var apOk = (adapter ? !!adapter.aperture : true) && lens.af && (!screwOnly || !adapter);
      if (!apOk) {
        var note = (screwOnly && adapter) ? '螺丝刀镜头转接后无电子光圈'
          : (lens.af ? '转接环不传递光圈信号' : '手动镜头无电子触点');
        dim('光圈控制', '机内不可调', note, 'WARN');
        reasons.push('机内无法电子控制光圈，只能用手拧光圈环，A 档/程序自动会失效。');
        score -= 14;
      } else {
        dim('光圈控制', '机内可调', '机身拨轮直接控制', 'GOOD');
      }

      // 防抖
      var lensStab = hasOis(lens) && (adapter ? !!adapter.stabilizer : true);
      if (camera.ibis && lensStab) dim('防抖', '机身 + 镜头协同', '双防抖可用', 'GOOD');
      else if (camera.ibis) dim('防抖', '仅机身五轴', hasOis(lens) ? '镜头防抖未能传递' : '镜头无光学防抖', 'GOOD');
      else if (lensStab) dim('防抖', '仅镜头光学防抖', '机身无防抖', 'WARN');
      else {
        dim('防抖', '无防抖', '机身与镜头都没有', 'WARN');
        if (lens.focalMax >= 100) { reasons.push('长焦段又没有防抖，手持出片率会明显下降，建议带脚架或提高快门。'); score -= 6; }
      }

      // EXIF
      var exifOk = (adapter ? !!adapter.exif : true) && lens.af && (!screwOnly || !adapter);
      if (!exifOk) {
        var note2 = (screwOnly && adapter) ? '无 CPU 触点的镜头转接后读不到'
          : (lens.af ? '转接后镜头信息读不到' : '手动镜头无电子触点');
        dim('文件信息', 'EXIF 不完整', note2, 'WARN');
        reasons.push('机身读不到镜头信息，EXIF 里焦距/光圈可能缺失或不准。');
        score -= 5;
      } else {
        dim('文件信息', 'EXIF 完整', '焦距、光圈、镜头型号都会写入', 'GOOD');
      }

      dim('等效视角', focalText, '按 ' + Engine.dartNum(crop) + '× 裁剪系数换算到 35mm', 'MUTED');

      if (tele) {
        var stops = mag >= 2.0 ? '2' : (mag >= 1.7 ? '1.5' : '1');
        var pen2 = mag >= 2.0 ? 10 : (mag >= 1.7 ? 8 : 6);
        dim('增距镜', tele.model + ' · ' + tele.magnification,
          '焦距 ×' + Engine.fmt1(mag) + '，最大光圈约减 ' + stops + ' 档；' + tele.compatible, 'WARN');
        reasons.push('加装 ' + tele.model + '（' + tele.magnification + '）后焦距延长到 ' + focalText + '，最大光圈约减 ' + stops + ' 档，二次放大后解析力和暗光对焦都会打折。' + (tele.note ? ' ' + tele.note : ''));
        score -= pen2;
      }
      if (macro) {
        dim('近摄转换器', macro.ratio, macro.compatible, 'MUTED');
        reasons.push('加装 ' + macro.model + ' 后提升近摄放大倍率：' + macro.ratio + '。' + (macro.note ? ' ' + macro.note : ''));
      }

      // 画质匹配
      var tone = (optics.level === 'PLENTY' || optics.level === 'ENOUGH') ? 'GOOD'
        : (optics.level === 'TIGHT' ? 'WARN' : 'BAD');
      dim('画质匹配', Meta.label('OpticalLevel', optics.level) + ' · ' + Meta.mtfEn(optics.lensGrade),
        '等效 ' + Engine.fmt1(optics.equivalentMp) + 'MP，机身要 ' + Meta.mtfEn(optics.needGrade) + ' 以上', tone);
      if (optics.level === 'SHORT') { score -= 13; reasons.push('镜头解析力明显跟不上机身像素密度，这颗传感器的高像素发挥不出来，属于「镜头拖机身后腿」。'); }
      else if (optics.level === 'TIGHT') { score -= 6; reasons.push('镜头解析力比机身像素密度要求低一档，全开光圈和画面四角会明显发软，收缩到 F4–F5.6 能改善。'); }

      if (adapter) {
        addAlternatives();
        if (!sugs.some(function (s) { return s.kind === 'TIP'; })) {
          sugs.push({ kind: 'TIP', title: '追焦、连拍、视频这些场景，原生卡口更稳', subtitle: '转接环本质是协议翻译，静态拍摄问题不大，动态题材容易掉链子。', lensId: null });
        }
      } else if (score < 85) {
        addAlternatives();
      }

      var clamped = Math.max(0, Math.min(100, score));
      var verdict;
      if (clamped >= 93) verdict = (adapter || hasAccessory) ? 'GOOD' : 'NATIVE';
      else if (clamped >= 78) verdict = 'GOOD';
      else if (clamped >= 58) verdict = 'COMPROMISE';
      else if (clamped >= 32) verdict = 'RISKY';
      else verdict = 'NO';

      return mkResult(camera, lens, adapter, clamped, verdict, dims, reasons, sugs,
        focalText + '（等效 35mm）', usableMp, optics, tele, macro);
    },

    overlap: function (a, b) {
      return Math.max(0, Math.min(a.focalMax, b.focalMax) - Math.max(a.focalMin, b.focalMin));
    },

    lensesFor: function (camera) {
      var list = G.lenses.map(function (l) { return Engine.evaluate(camera, l); });
      list.sort(function (a, b) {
        var d = b.score - a.score;
        return d !== 0 ? d : (a.lens.model < b.lens.model ? -1 : 1);
      });
      return list;
    }
  };

  function mkResult(camera, lens, adapter, score, verdict, dims, reasons, sugs, effectiveFocal, usableMp, optics, tele, macro) {
    return {
      camera: camera, lens: lens, adapter: adapter, score: score, verdict: verdict,
      dimensions: dims, reasons: reasons, suggestions: sugs,
      effectiveFocal: effectiveFocal, usableMp: usableMp, optics: optics,
      teleconverter: tele, macro: macro
    };
  }

  // ------------------------------------------------------------ 场景

  var SCENE_ORDER = ['STARRY', 'VLOG', 'LANDSCAPE', 'PORTRAIT', 'STREET', 'TRAVEL', 'MACRO', 'FOOD', 'LIVE', 'VIDEO', 'WILDLIFE', 'SPORTS'];

  function scenes() {
    var src = G.enums.Scene || {};
    var out = [];
    SCENE_ORDER.forEach(function (k) {
      var v = src[k];
      if (!v) return;
      out.push({
        key: k, cn: v.cn, lo: v.lo, hi: v.hi,
        apertureAtMost: v.apertureAtMost == null ? null : v.apertureAtMost,
        needMacro: !!v.needMacro, needFastAf: !!v.needFastAf, needStab: !!v.needStab,
        tip: v.tip || ''
      });
    });
    return out;
  }

  function fitScene(scene, camera, lens) {
    var crop = camera ? Engine.cropFactor(camera) : 1.0;
    var fMin = lens.focalMin * crop, fMax = lens.focalMax * crop;
    var fmt = function (v) { return Number.isInteger(v) ? String(v) : v.toFixed(1); };
    if (fMin > scene.hi || fMax < scene.lo) {
      return { scene: scene, level: 'POOR', detail: '焦段 ' + focalLabel(lens) + '（等效 ' + fmt(fMin) + '–' + fmt(fMax) + 'mm）和' + scene.cn + '常用的 ' + scene.lo + '–' + scene.hi + 'mm 对不上' };
    }
    var issues = [];
    if (scene.apertureAtMost != null) {
      var m = String(lens.aperture).match(/(\d+(?:\.\d+)?)/);
      var fnum = m ? parseFloat(m[1]) : null;
      if (fnum != null && fnum > scene.apertureAtMost + 0.01) issues.push('最大光圈 ' + lens.aperture + '，' + scene.cn + '更吃大光圈');
    }
    if (scene.needMacro && String(lens.model).toLowerCase().indexOf('macro') < 0) issues.push('不是微距结构，近摄放大倍率有限');
    if (scene.needFastAf) {
      if (!lens.af) return { scene: scene, level: 'POOR', detail: '手动对焦镜头，' + scene.cn + '需要的追焦跟不上' };
      if (afSpeed(lens) !== 'T1') issues.push('对焦速度' + speedLabel(lens) + '，抓拍会吃力');
    }
    if (scene.needStab && !hasOis(lens)) {
      if (!(camera && camera.ibis)) issues.push('机身和镜头都没有防抖，手持容易糊');
    }
    if (!issues.length) return { scene: scene, level: 'GOOD', detail: '焦段落在' + scene.cn + '常用区间，' + scene.tip };
    return { scene: scene, level: issues.length === 1 ? 'OK' : 'POOR', detail: issues.join('；') };
  }

  function rankScenes(keys, camera, lenses) {
    var list = scenes().filter(function (s) { return keys.indexOf(s.key) >= 0; });
    if (!list.length) return [];
    var pool = lenses;
    if (camera) {
      pool = lenses.filter(function (l) {
        return mountIds(l).indexOf(camera.mount) >= 0 &&
          Meta.sensorRank(l.coverage) >= Meta.sensorRank(camera.sensor);
      });
    }
    var apsc = camera && camera.sensor === 'APS_C';
    var rows = pool.map(function (l) {
      var fits = list.map(function (s) { return fitScene(s, camera, l); });
      return { lens: l, fits: fits };
    }).filter(function (r) { return r.fits.length; });

    function group(r) {
      if (!camera) return 0;
      var sameFmt = Meta.sensorRank(r.lens.coverage) === Meta.sensorRank(camera.sensor);
      var sameBrand = r.lens.brand === camera.brand;
      if (apsc) {
        var isApsc = Meta.sensorRank(r.lens.coverage) === Meta.sensorRank('APS_C');
        if (isApsc && sameBrand) return 0;
        if (isApsc) return 1;
        return sameBrand ? 2 : 3;
      }
      return sameBrand ? 0 : 1;
    }
    var count = function (r, lv) { return r.fits.filter(function (f) { return f.level === lv; }).length; };
    rows.sort(function (a, b) {
      var g = group(a) - group(b);
      if (g !== 0) return g;
      var gc = count(b, 'GOOD') - count(a, 'GOOD');
      if (gc !== 0) return gc;
      var oc = count(b, 'OK') - count(a, 'OK');
      if (oc !== 0) return oc;
      return (b.lens.mtfScore || 0) - (a.lens.mtfScore || 0);
    });
    return rows;
  }

  // ------------------------------------------------------------ 雷达

  function clamp(v, lo, hi) { return v < lo ? lo : (v > hi ? hi : v); }
  function trimMp(mp) {
    var v = Math.round(mp * 10), frac = v % 10, whole = Math.floor(v / 10);
    return frac === 0 ? String(whole) : whole + '.' + frac;
  }
  function trimNum(v) {
    var i = Math.trunc(v);
    return Math.abs(v - i) < 0.01 ? String(i) : String(Math.trunc(v * 10) / 10);
  }
  function videoScore(s) {
    if (!s) return 0.3;
    if (s.indexOf('8K') >= 0) return 1.0;
    if (s.indexOf('7K') >= 0) return 0.92;
    if (s.indexOf('6K') >= 0) return 0.84;
    if (s.indexOf('无 4K') >= 0 || s.indexOf('1080') >= 0 || s.indexOf('FHD') >= 0) return 0.3;
    if (s.indexOf('4K120') >= 0) return 0.88;
    if (s.indexOf('4K60') >= 0) return 0.72;
    return s.indexOf('4K') >= 0 ? 0.62 : 0.45;
  }

  function radarLens(l) {
    var sharp = G.sharpness[l.id];
    var cg = centerGrade(l);
    var corner = (sharp && sharp.corner) ? sharp.corner : grade(l);
    var adequate = (l.centerStars != null)
      ? ((G.centerStars[String(l.centerStars)] || {}).adequateMp || 0)
      : (gradeIsCharted(l) ? Meta.mtfApscAdequate(cg) : Meta.mtfAdequate(cg));
    var apMatch = String(l.aperture).match(/[FfTt](\d+(?:\.\d)?)/);
    var ap = apMatch ? parseFloat(apMatch[1]) : 0;
    var apScore = ap <= 0 ? 0.3 : clamp(1 - (Math.log2(ap / 1.2) / Math.log2(5.25)), 0.15, 1);
    var centerRaw = sharp ? Meta.mtfEn(cg)
      : (l.centerStars != null ? '评测表 ' + l.centerStars + '★'
        : (gradeKnown(l) ? '估算 ' + Meta.mtfEn(grade(l)) : '未评级'));
    var cornerRaw = sharp ? Meta.mtfEn(corner)
      : (gradeKnown(l) ? '估算 ' + Meta.mtfEn(grade(l)) : '未评级');
    var feed;
    if (l.centerStars != null) {
      feed = ((G.centerStars[String(l.centerStars)] || {}).feedLabel) || '—';
    } else if (gradeKnown(l)) {
      feed = adequate >= 100 ? '任何机身' : Math.round(adequate) + 'MP';
    } else feed = '未收录';
    return [
      { label: '中心锐度', value: gradeKnown(l) ? clamp(Meta.mtfStep(cg) / 6, 0.16, 1) : 0.12, raw: centerRaw },
      { label: '边角锐度', value: (sharp || gradeKnown(l)) ? clamp(Meta.mtfStep(corner) / 6, 0.16, 1) : 0.12, raw: cornerRaw },
      { label: '解析上限', value: clamp(adequate / 61, 0.12, 1), raw: feed },
      { label: '最大光圈', value: apScore, raw: l.aperture },
      { label: '对焦速度', value: l.af ? ({ T1: 1.0, T2: 0.78, T3: 0.55, T4: 0.28 })[afSpeed(l)] : 0.12, raw: speedLabel(l) },
      { label: '光学防抖', value: hasOis(l) ? 1.0 : 0.12, raw: hasOis(l) ? '有' : '无' }
    ];
  }

  root.LF = {
    init: init, Meta: Meta, Engine: Engine,
    lens: {
      mountIds: mountIds, mounts: mountsOf, mountLabel: mountLabel, display: display,
      focalLabel: focalLabel, specLabel: specLabel, hasOis: hasOis, grade: grade,
      centerGrade: centerGrade, gradeKnown: gradeKnown, gradeSourceLabel: gradeSourceLabel,
      afSpeed: afSpeed, speedLabel: speedLabel, motorLabel: motorLabel, priceLabel: priceLabel
    },
    scenes: scenes, fitScene: fitScene, rankScenes: rankScenes, radarLens: radarLens,
    CAM: function () { return CAM; }, LEN: function () { return LEN; }
  };
})(typeof window !== 'undefined' ? window : globalThis);
