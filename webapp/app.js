/* 镜配 · 网页版 UI（无框架，直接操作 DOM） */
(function () {
  'use strict';

  var LF = window.LF;
  var G = window.GEAR;
  LF.init(G);

  var LS_CAM = 'lensfit.web.cameras';
  var LS_LENS = 'lensfit.web.lenses';

  function loadSet(key) {
    try { return new Set(JSON.parse(localStorage.getItem(key) || '[]')); } catch (e) { return new Set(); }
  }
  function saveSet(key, set) {
    try { localStorage.setItem(key, JSON.stringify(Array.from(set))); } catch (e) {}
  }

  var myCams = loadSet(LS_CAM);
  var myLens = loadSet(LS_LENS);

  var state = {
    view: 'home',
    query: '',
    onlyFits: true,
    camera: null,
    lens: null,
    result: null,
    adapter: null,
    tele: null,
    macro: null,
    scenes: ['STARRY'],
    sceneCamera: null
  };

  var CAM = {}, LEN = {};
  G.cameras.forEach(function (c) { CAM[c.id] = c; });
  G.lenses.forEach(function (l) { LEN[l.id] = l; });

  // 逐机身缓存评估结果：1556 支镜头一次全算约 0.1-0.3s，不能每次输入都重算
  var fitsCache = {};
  function lensesFor(camera) {
    if (!fitsCache[camera.id]) fitsCache[camera.id] = LF.Engine.lensesFor(camera);
    return fitsCache[camera.id];
  }

  // ---------------------------------------------------------------- 工具

  function esc(s) {
    return String(s == null ? '' : s)
      .replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;');
  }

  function normalize(s) {
    return String(s || '').toLowerCase().replace(/[^0-9a-z\u4e00-\u9fff]+/g, '');
  }

  var BRAND_PREFIX = ['索尼', 'sony', '尼康', 'nikon', '佳能', 'canon', '富士', 'fuji', 'fujifilm', '松下',
    'panasonic', 'lumix', '哈苏', 'hasselblad', '徕卡', 'leica', '适马', 'sigma', '腾龙', 'tamron',
    '唯卓仕', 'viltrox', '老蛙', 'laowa', '七工匠', '7artisans', '铭匠', 'ttartisan', '中一', 'mitakon',
    '思锐', 'sirui', '永诺', 'yongnuo', '森养', 'samyang', '星曜', 'brightinstar', '深光', 'sgimage',
    '美科', 'meike', '岩石星', 'astrhori', '图丽', 'tokina', '蔡司', 'zeiss', '福伦达', 'voigtlander',
    '宾得', 'pentax', '奥林巴斯', 'olympus', '美能达', 'minolta', '大疆', 'dji', '影石', 'insta360', 'gopro'];

  function tokens(q) {
    var parts = String(q).trim().split(/\s+/).filter(Boolean);
    var out = [];
    parts.forEach(function (p) {
      var n = normalize(p);
      if (!n) return;
      var expanded = null;
      BRAND_PREFIX.forEach(function (bp) {
        var nb = normalize(bp);
        if (!expanded && n.length > nb.length && n.indexOf(nb) === 0) {
          expanded = [nb, n.slice(nb.length)];
        }
      });
      (expanded || [n]).forEach(function (t) { if (t) out.push(t); });
    });
    return out;
  }

  function camText(c) {
    return normalize([c.model, LF.Meta.brandCn(c.brand), c.brand, LF.Meta.mount(c.mount).cn].join(' '));
  }
  function lensText(l) {
    return normalize([l.model, l.model.replace(/mm/gi, ''), l.searchAliases || '',
      LF.Meta.brandCn(l.brand), l.brand, LF.lens.mountLabel(l)].join(' '));
  }

  function filterCameras() {
    var t = tokens(state.query);
    return G.cameras.filter(function (c) {
      var hay = camText(c);
      return t.every(function (x) { return hay.indexOf(x) >= 0; });
    });
  }
  function filterLenses() {
    var t = tokens(state.query);
    return G.lenses.filter(function (l) {
      var hay = lensText(l);
      return t.every(function (x) { return hay.indexOf(x) >= 0; });
    });
  }

  function verdictColor(v) {
    if (v === 'NATIVE' || v === 'GOOD') return 'good';
    if (v === 'COMPROMISE') return 'warn';
    return 'bad';
  }

  // ---------------------------------------------------------------- 视图

  function viewHome() {
    var myCamList = Array.from(myCams).map(function (id) { return CAM[id]; }).filter(Boolean);
    var myLensList = Array.from(myLens).map(function (id) { return LEN[id]; }).filter(Boolean);

    return '' +
      '<section class="hero">' +
        '<h1>先算清楚<br>能不能装、装得好不好</h1>' +
        '<p class="muted">' + G.cameras.length + ' 台机身 · ' + G.lenses.length + ' 支镜头 · ' +
          Object.keys(G.mounts).length + ' 种卡口</p>' +
        '<div class="row">' +
          '<button class="btn primary" data-go="pickCamera">选机身</button>' +
          '<button class="btn ghost" data-go="pickLens">选镜头</button>' +
        '</div>' +
      '</section>' +
      '<section class="tools">' +
        '<button class="tool" data-go="scenes"><b>场景选镜</b><span>按题材推荐</span></button>' +
        '<button class="tool" data-go="about"><b>关于</b><span>数据与说明</span></button>' +
      '</section>' +
      (myCamList.length ? '<h2 class="sec">我的机身</h2><div class="cards">' +
        myCamList.map(function (c) {
          return '<button class="mini" data-camera-fits="' + c.id + '">' +
            '<b>' + esc(c.model) + '</b><span>' + esc(LF.Meta.brandCn(c.brand)) + ' · ' +
            esc(LF.Meta.sensorCn(c.sensor)) + ' · ' + Math.round(c.mp) + 'MP</span>' +
            '<em>看适配镜头</em></button>';
        }).join('') + '</div>' : '') +
      (myLensList.length ? '<h2 class="sec">我的镜头</h2><div class="cards">' +
        myLensList.map(function (l) {
          return '<button class="mini" data-lens-cams="' + l.id + '">' +
            '<b>' + esc(l.model) + '</b><span>' + esc(LF.lens.specLabel(l)) + ' · ' +
            esc(LF.lens.mountLabel(l)) + '</span><em>看适配机身</em></button>';
        }).join('') + '</div>' : '') +
      '<p class="foot">数据与算法移植自 Android 版「镜配」v2.00.37 · 纯离线</p>';
  }

  function viewPicker(kind) {
    var isCam = kind === 'cameras';
    var list = isCam ? filterCameras() : filterLenses();
    var mySet = isCam ? myCams : myLens;
    var mine = list.filter(function (x) { return mySet.has(x.id); });
    var rest = list.filter(function (x) { return !mySet.has(x.id); });
    var rows = [];
    if (mine.length) {
      rows.push('<h2 class="sec">我的' + (isCam ? '机身' : '镜头') + '</h2>');
      mine.forEach(function (x) { rows.push(isCam ? camRow(x) : lensRow(x)); });
      if (rest.length) rows.push('<h2 class="sec">其他' + (isCam ? '机身' : '镜头') + '</h2>');
    }
    rest.slice(0, 120).forEach(function (x) { rows.push(isCam ? camRow(x) : lensRow(x)); });
    if (list.length > mine.length + 120) {
      rows.push('<p class="foot">还有 ' + (list.length - mine.length - 120) + ' 项，输入关键词缩小范围</p>');
    }
    if (!list.length) rows.push('<p class="empty">没有匹配的' + (isCam ? '机身' : '镜头') + '</p>');

    return '<div class="searchbar"><input id="q" type="search" placeholder="' +
      (isCam ? '搜机身型号，如 A7M4、R5' : '搜镜头，如 24-70、50 1.8') +
      '" value="' + esc(state.query) + '"></div>' + rows.join('');
  }

  function camRow(c) {
    return '<button class="item" data-pick-cam="' + c.id + '">' +
      '<div class="grow"><b>' + esc(c.model) + '</b>' +
      '<span>' + esc(LF.Meta.brandCn(c.brand)) + ' · ' + esc(LF.Meta.sensorCn(c.sensor)) +
      ' · ' + Math.round(c.mp) + 'MP · ' + esc(LF.Meta.mount(c.mount).cn) + '</span></div>' +
      '<i class="price">' + esc(LF.lens.priceLabel(c)) + '</i></button>';
  }

  function lensRow(l) {
    return '<button class="item" data-pick-lens="' + l.id + '">' +
      '<div class="grow"><b>' + esc(l.model) + '</b>' +
      '<span>' + esc(LF.Meta.brandCn(l.brand)) + ' · ' + esc(LF.lens.specLabel(l)) +
      ' · ' + esc(LF.lens.mountLabel(l)) + '</span></div>' +
      '<i class="tag">' + esc(LF.Meta.mtfCn(LF.lens.grade(l))) + '</i></button>';
  }

  function viewFits() {
    var camera = state.camera;
    var results = lensesFor(camera);
    var q = normalize(state.query);
    var list = results.filter(function (r) {
      if (state.onlyFits && r.verdict === 'NO') return false;
      if (!q) return true;
      return lensText(r.lens).indexOf(q) >= 0;
    });
    return '<div class="searchbar"><input id="q" type="search" placeholder="在结果里筛选" value="' +
        esc(state.query) + '"></div>' +
      '<div class="subbar"><span>' + list.length + ' 支</span>' +
      '<button class="link" data-toggle-my-cam="' + camera.id + '">' +
        (myCams.has(camera.id) ? '已在我的机身 ✓' : '加入我的机身') + '</button>' +
      '<label class="switch"><input type="checkbox" id="onlyFits"' + (state.onlyFits ? ' checked' : '') + '>只看装得上的</label></div>' +
      list.slice(0, 200).map(function (r) { return fitRow(r); }).join('') +
      (list.length > 200 ? '<p class="foot">还有 ' + (list.length - 200) + ' 支，用搜索缩小范围</p>' : '');
  }

  function fitRow(r) {
    return '<button class="item" data-result="' + r.lens.id + '">' +
      '<div class="score ' + verdictColor(r.verdict) + '"><b>' + r.score + '</b><i>分</i></div>' +
      '<div class="grow"><b>' + esc(r.lens.model) + '</b>' +
      '<span>' + esc(LF.lens.specLabel(r.lens)) + ' · ' + esc(LF.lens.mountLabel(r.lens)) + '</span></div>' +
      '<i class="pill ' + verdictColor(r.verdict) + '">' + esc(LF.Meta.label('Verdict', r.verdict)) + '</i></button>';
  }

  function radarSvg(axes) {
    var n = axes.length, R = 74, cx = 100, cy = 100;
    function pt(i, r) {
      var a = -Math.PI / 2 + i * 2 * Math.PI / n;
      return [cx + Math.cos(a) * r, cy + Math.sin(a) * r];
    }
    var g = '';
    [0.25, 0.5, 0.75, 1].forEach(function (k) {
      var pts = [];
      for (var i = 0; i < n; i++) pts.push(pt(i, R * k).join(','));
      g += '<polygon points="' + pts.join(' ') + '" fill="none" stroke="var(--line)" stroke-width="1"/>';
    });
    for (var i = 0; i < n; i++) {
      var p = pt(i, R);
      g += '<line x1="' + cx + '" y1="' + cy + '" x2="' + p[0] + '" y2="' + p[1] + '" stroke="var(--line)"/>';
    }
    var dp = axes.map(function (a, i) { return pt(i, R * Math.max(0, Math.min(1, a.value))).join(','); });
    g += '<polygon points="' + dp.join(' ') + '" fill="rgba(169,113,28,.18)" stroke="var(--accent)" stroke-width="2"/>';
    axes.forEach(function (a, i) {
      var p = pt(i, R * Math.max(0, Math.min(1, a.value)));
      g += '<circle cx="' + p[0] + '" cy="' + p[1] + '" r="2.6" fill="var(--accent)"/>';
      var l = pt(i, R + 20);
      g += '<text x="' + l[0] + '" y="' + l[1] + '" font-size="9" fill="var(--text-mid)" text-anchor="middle">' +
        esc(a.label) + '</text>';
      g += '<text x="' + l[0] + '" y="' + (l[1] + 10) + '" font-size="8" fill="var(--text-lo)" text-anchor="middle">' +
        esc(a.raw) + '</text>';
    });
    return '<svg viewBox="0 0 200 200" class="radar">' + g + '</svg>';
  }

  function viewResult() {
    var r = state.result;
    var lens = r.lens, camera = r.camera;
    var color = verdictColor(r.verdict);

    var dims = r.dimensions.map(function (d) {
      return '<div class="dim"><i class="dot ' + d.tone.toLowerCase() + '"></i>' +
        '<u>' + esc(d.title) + '</u><div><b class="' + d.tone.toLowerCase() + '">' + esc(d.value) + '</b>' +
        (d.detail ? '<span>' + esc(d.detail) + '</span>' : '') + '</div></div>';
    }).join('');

    var reasons = r.reasons.map(function (x) { return '<p>' + esc(x) + '</p>'; }).join('');
    var sugs = r.suggestions.map(function (s) {
      return '<div class="sug">' +
        '<em>' + (s.kind === 'LENS' ? '替代' : s.kind === 'ADAPTER' ? '转接' : '提示') + '</em>' +
        '<div><b>' + esc(s.title) + '</b>' + (s.subtitle ? '<span>' + esc(s.subtitle) + '</span>' : '') + '</div>' +
        (s.lensId ? '<button class="link" data-switch-lens="' + s.lensId + '">查看</button>' : '') +
        '</div>';
    }).join('');

    // 配件
    var adapters = LF.Engine.adaptersBetween(lens, camera);
    var teles = G.teleconverters.filter(function (t) {
      return LF.lens.mountIds(lens).indexOf(t.mount) >= 0;
    });
    var macros = G.macros.filter(function (m) {
      return LF.lens.mountIds(lens).indexOf(m.mount) >= 0;
    });

    function chips(kind, list, current) {
      if (!list.length) return '';
      var out = '<div class="acc"><h3>' + kind + '</h3><div class="chips">';
      if (kind === '增距镜') out += chip('none', '不装增距镜', !current, 'tele-none');
      else if (kind === '近摄转换器') out += chip('none', '不装', !current, 'macro-none');
      else out += chip('none', '自动选', !current, 'adapter-none');
      list.forEach(function (x) {
        var on = current && current.id === x.id;
        out += chip(x.id, kind === '转接环' ? x.model : x.model + ' ' + (x.magnification || x.ratio || ''),
          on, kind === '转接环' ? 'adapter-pick' : (kind === '增距镜' ? 'tele-pick' : 'macro-pick'));
      });
      return out + '</div></div>';
    }
    function chip(id, label, on, action) {
      return '<button class="chip' + (on ? ' on' : '') + '" data-' + action.replace('-pick', '-set').replace('-none', '-clear') +
        '="' + id + '">' + esc(label) + '</button>';
    }

    var accHtml =
      chips('转接环', adapters, state.adapter) +
      chips('增距镜', teles, state.tele) +
      chips('近摄转换器', macros, state.macro);

    return '<div class="result-head ' + color + '">' +
        '<div class="ring"><b>' + r.score + '</b><i>分</i></div>' +
        '<div class="grow"><h1>' + esc(LF.Meta.label('Verdict', r.verdict)) + '</h1>' +
        '<p>' + esc(LF.Meta.hint('Verdict', r.verdict)) + '</p>' +
        '<small>' + esc(camera.model) + ' × ' + esc(lens.model) + '</small>' +
        '<small class="accent">' + esc(r.effectiveFocal) + '</small></div>' +
      '</div>' +
      accHtml +
      '<section class="card"><h3>逐项判断</h3>' + dims + '</section>' +
      (reasons ? '<section class="card"><h3>说明</h3>' + reasons + '</section>' : '') +
      (sugs ? '<section class="card"><h3>建议</h3>' + sugs + '</section>' : '') +
      '<section class="card"><h3>六维</h3><div class="center">' + radarSvg(LF.radarLens(lens)) + '</div></section>' +
      '<div class="row actions">' +
        '<button class="btn ghost" data-toggle-mine="' + lens.id + '">' +
          (myLens.has(lens.id) ? '移出我的镜头' : '加入我的镜头') + '</button>' +
        '<button class="btn primary" data-back="fits">换一支镜头</button>' +
      '</div>';
  }

  function viewScenes() {
    var all = LF.scenes();
    var rows = LF.rankScenes(state.scenes, state.sceneCamera, G.lenses);
    var chips = all.map(function (s) {
      return '<button class="chip' + (state.scenes.indexOf(s.key) >= 0 ? ' on' : '') +
        '" data-scene="' + s.key + '">' + esc(s.cn) + '</button>';
    }).join('');

    var list = rows.slice(0, 40).map(function (row) {
      var good = row.fits.filter(function (f) { return f.level === 'GOOD'; }).length;
      var fits = row.fits.map(function (f) {
        return '<div class="fitline"><i class="dot ' + f.level.toLowerCase().replace('good', 'good').replace('ok', 'warn').replace('poor', 'bad') + '"></i>' +
          '<u>' + esc(f.scene.cn) + '</u><span>' + esc(f.detail) + '</span></div>';
      }).join('');
      return '<div class="card scene-card"><div class="scene-head"><b>' + esc(row.lens.model) + '</b>' +
        '<i class="pill ' + (good === row.fits.length ? 'good' : good ? 'warn' : 'bad') + '">' +
        good + '/' + row.fits.length + ' 合适</i></div>' +
        '<p class="muted">' + esc(LF.Meta.brandCn(row.lens.brand)) + ' · ' + esc(LF.lens.specLabel(row.lens)) +
        ' · ' + esc(LF.lens.priceLabel(row.lens)) + '</p>' + fits +
        '<button class="link" data-pick-lens="' + row.lens.id + '">看这支镜头</button></div>';
    }).join('');

    return '<div class="chips">' + chips + '</div>' +
      '<div class="subbar"><span>' + rows.length + ' 支镜头匹配这些场景</span>' +
      (state.sceneCamera ? '<button class="link" data-scene-cam-clear="1">' + esc(state.sceneCamera.model) + ' ✕</button>'
        : '<button class="link" data-scene-cam="1">不限机身</button>') + '</div>' +
      (list || '<p class="empty">先选一个场景</p>');
  }

  function viewAbout() {
    return '<section class="card"><h2>这是什么</h2>' +
      '<p>镜配帮你判断一支镜头装到一台机身上到底能不能用：卡口能不能接、要不要转接环、' +
      '自动对焦和光圈还在不在、画幅盖不盖得住、镜头的解析力喂不喂得饱这颗传感器。</p></section>' +
      '<section class="card"><h2>收录数据</h2>' +
      '<div class="kv"><span>机身</span><b>' + G.cameras.length + ' 台</b></div>' +
      '<div class="kv"><span>镜头</span><b>' + G.lenses.length + ' 支</b></div>' +
      '<div class="kv"><span>卡口</span><b>' + Object.keys(G.mounts).length + ' 种</b></div>' +
      '<div class="kv"><span>转接环</span><b>' + G.adapters.length + ' 个</b></div>' +
      '<div class="kv"><span>增距镜</span><b>' + G.teleconverters.length + ' 个</b></div></section>' +
      '<section class="card"><h2>说明</h2>' +
      '<p>· 数据与匹配逻辑移植自 Android 版「镜配」v2.00.37。</p>' +
      '<p>· 结论基于卡口、像场与官方/评测数据的推算，个体差异、转接环固件版本都会影响实际表现。</p>' +
      '<p>· 价格是参考行价，不构成报价。</p>' +
      '<p>· 这个网页版完全离线，数据都在本地 HTML 里，不联网、不上传任何信息。</p></section>';
  }

  // ---------------------------------------------------------------- 渲染

  var app = document.getElementById('app');
  var title = document.getElementById('title');
  var backBtn = document.getElementById('back');

  function titleFor() {
    switch (state.view) {
      case 'pickCamera': return '选择机身';
      case 'pickLens': return '选择镜头';
      case 'fits': return (state.camera ? state.camera.model : '') + ' 适配镜头';
      case 'result': return '适配结果';
      case 'scenes': return '场景选镜';
      case 'about': return '关于';
      default: return '镜配';
    }
  }

  function render() {
    var html;
    switch (state.view) {
      case 'pickCamera': html = viewPicker('cameras'); break;
      case 'pickLens': html = viewPicker('lenses'); break;
      case 'fits': html = viewFits(); break;
      case 'result': html = viewResult(); break;
      case 'scenes': html = viewScenes(); break;
      case 'about': html = viewAbout(); break;
      default: html = viewHome();
    }
    app.innerHTML = html;
    title.textContent = titleFor();
    backBtn.style.visibility = state.view === 'home' ? 'hidden' : 'visible';
    var q = document.getElementById('q');
    if (q) {
      q.addEventListener('input', function (e) {
        state.query = e.target.value;
        var pos = e.target.selectionStart;
        render();
        var nq = document.getElementById('q');
        if (nq) { nq.focus(); nq.setSelectionRange(pos, pos); }
      });
    }
    var of = document.getElementById('onlyFits');
    if (of) of.addEventListener('change', function (e) {
      state.onlyFits = e.target.checked; render();
    });
  }

  function goBack() {
    if (state.forScene) {
      state.forScene = false;
      state.view = 'scenes';
      state.query = '';
      render();
      window.scrollTo(0, 0);
      return;
    }
    if (state.view === 'result') { state.view = 'fits'; }
    else if (state.view === 'fits' || state.view === 'pickCamera' || state.view === 'pickLens' || state.view === 'about') { state.view = 'home'; state.query = ''; }
    else if (state.view === 'scenes') { state.view = 'home'; }
    else { state.view = 'home'; }
    render();
    window.scrollTo(0, 0);
  }

  function pickCamera(id) {
    if (state.forScene) {
      state.sceneCamera = CAM[id];
      state.forScene = false;
      state.view = 'scenes';
      render();
      window.scrollTo(0, 0);
      return;
    }
    state.camera = CAM[id];
    state.query = '';
    state.adapter = state.tele = state.macro = null;
    state.view = 'fits';
    render();
    window.scrollTo(0, 0);
  }

  function pickLens(id) {
    state.lens = LEN[id];
    if (state.view === 'fits') {
      openResult(state.camera, state.lens);
    } else {
      // 从无机身状态进入：用第一台兼容机身
      var cam = G.cameras.find(function (c) { return LF.lens.mountIds(state.lens).indexOf(c.mount) >= 0; }) || G.cameras[0];
      openResult(cam, state.lens);
    }
  }

  function openResult(camera, lens) {
    state.camera = camera;
    state.lens = lens;
    state.adapter = state.tele = state.macro = null;
    state.result = LF.Engine.evaluate(camera, lens, {});
    state.view = 'result';
    render();
    window.scrollTo(0, 0);
  }

  function recompute() {
    state.result = LF.Engine.evaluate(state.camera, state.lens, {
      adapter: state.adapter, teleconverter: state.tele, macro: state.macro
    });
    var y = window.scrollY;
    render();
    window.scrollTo(0, y);
  }

  // ---------------------------------------------------------------- 事件

  document.addEventListener('click', function (e) {
    var t = e.target.closest('[data-go],[data-pick-cam],[data-pick-lens],[data-result],[data-back],' +
      '[data-camera-fits],[data-lens-cams],[data-scene],[data-scene-cam],[data-scene-cam-clear],' +
      '[data-adapter-set],[data-adapter-clear],[data-tele-set],[data-tele-clear],' +
      '[data-macro-set],[data-macro-clear],[data-toggle-mine],[data-toggle-my-cam],[data-switch-lens]');
    if (!t) return;

    var d = t.dataset;

    if (d.go === 'pickCamera') { state.view = 'pickCamera'; state.query = ''; render(); }
    else if (d.go === 'pickLens') { state.view = 'pickLens'; state.query = ''; render(); }
    else if (d.go === 'scenes') { state.view = 'scenes'; render(); }
    else if (d.go === 'about') { state.view = 'about'; render(); }
    else if (d.back) { goBack(); }
    else if (d.pickCam) { pickCamera(d.pickCam); }
    else if (d.pickLens) { pickLens(d.pickLens); }
    else if (d.result) { openResult(state.camera, LEN[d.result]); }
    else if (d.cameraFits) { state.camera = CAM[d.cameraFits]; state.view = 'fits'; state.query = ''; render(); }
    else if (d.lensCams) { var l = LEN[d.lensCams]; openResult(G.cameras.find(function (c) { return LF.lens.mountIds(l).indexOf(c.mount) >= 0; }) || G.cameras[0], l); }
    else if (d.scene) {
      var k = d.scene;
      var i = state.scenes.indexOf(k);
      if (i >= 0) state.scenes.splice(i, 1); else state.scenes.push(k);
      render();
    } else if (d.sceneCam) { state.forScene = true; state.query = ''; state.view = 'pickCamera'; render(); }
    else if (d.sceneCamClear) { state.sceneCamera = null; state.view = 'scenes'; render(); }
    else if (d.adapterSet) { state.adapter = G.adapters.find(function (a) { return a.id === d.adapterSet; }) || null; recompute(); }
    else if (d.adapterClear) { state.adapter = null; recompute(); }
    else if (d.teleSet) { state.tele = G.teleconverters.find(function (x) { return x.id === d.teleSet; }) || null; recompute(); }
    else if (d.teleClear) { state.tele = null; recompute(); }
    else if (d.macroSet) { state.macro = G.macros.find(function (x) { return x.id === d.macroSet; }) || null; recompute(); }
    else if (d.macroClear) { state.macro = null; recompute(); }
    else if (d.toggleMine) {
      if (myLens.has(d.toggleMine)) myLens.delete(d.toggleMine); else myLens.add(d.toggleMine);
      saveSet(LS_LENS, myLens); render();
    } else if (d.toggleMyCam) {
      if (myCams.has(d.toggleMyCam)) myCams.delete(d.toggleMyCam); else myCams.add(d.toggleMyCam);
      saveSet(LS_CAM, myCams);
      render();
    } else if (d.switchLens) { openResult(state.camera, LEN[d.switchLens]); }
  });

  backBtn.addEventListener('click', goBack);

  render();
})();
