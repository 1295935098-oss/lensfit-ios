import 'package:flutter/material.dart';

import '../app.dart';
import '../filters.dart';
import '../models.dart';
import 'about_page.dart';
import 'compare_page.dart';
import 'detail.dart';
import 'guide_page.dart';
import 'library.dart';
import 'theme.dart';
import 'widgets.dart';

/// 器材清单里的一个配件（转接环 / 增距镜 / 近摄转换器）
class _Accessory {
  final String id;
  final String kind; // ADAPTER / TELE / MACRO
  final String model;
  final String detail;

  const _Accessory(this.id, this.kind, this.model, this.detail);
}

List<_Accessory> _allAccessories(GearData data) {
  final out = <_Accessory>[];
  for (final a in data.adapters) {
    out.add(_Accessory(a.id, 'ADAPTER', a.model, a.route));
  }
  for (final t in data.teles) {
    out.add(_Accessory(t.id, 'TELE', t.model, '${t.magnification} · ${t.mountCn}'));
  }
  for (final m in data.macros) {
    out.add(_Accessory(m.id, 'MACRO', m.model, '${m.ratio} · ${m.mountCn}'));
  }
  return out;
}

class MyGearPage extends StatefulWidget {
  const MyGearPage({super.key});

  @override
  State<MyGearPage> createState() => _MyGearPageState();
}

class _MyGearPageState extends State<MyGearPage> with SingleTickerProviderStateMixin {
  static const _tabs = ['CAMERA', 'ACTION', 'DRONE', 'GIMBAL', 'LENS', 'ACCESSORY', 'FAV'];

  int _tabIndex = 0;
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  String _query = '';
  bool _manage = false;
  final Set<String> _picked = {};

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() => _query = _search.text));
  }

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  String get _tabKey => _tabs[_tabIndex];

  String _tabLabel(String key) => switch (key) {
        'CAMERA' => '机身',
        'ACTION' => '运动',
        'DRONE' => '无人机',
        'GIMBAL' => '云台',
        'LENS' => '镜头',
        'ACCESSORY' => '配件',
        _ => '收藏',
      };

  String get _searchHint => switch (_tabKey) {
        'CAMERA' => '搜索机身，可直接输入 A7R5、Z8、R5',
        'ACTION' => '搜 Osmo Action、X5、HERO13 …',
        'DRONE' => '搜 Mini 4 Pro、Air 3、Avata …',
        'GIMBAL' => '搜 Osmo Pocket、Luna …',
        'LENS' => '搜镜头，可直接输入 Batis 85、SEL85F18',
        'ACCESSORY' => '搜转接环、增距镜、近摄环 …',
        _ => '搜收藏的镜头',
      };

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    final app = AppScope.of(context);
    final data = app.data;

    final mine = app.store.myCameras;
    final myLenses = app.myLenses;
    final myAcc = app.store.myAccessories;

    final bodies = <String, List<Camera>>{'CAMERA': [], 'ACTION': [], 'DRONE': [], 'GIMBAL': []};
    for (final c in data.cameras) {
      if (!mine.contains(c.id)) continue;
      final kind = bodyKindOf(c);
      (bodies[kind] ?? bodies['CAMERA']!).add(c);
    }
    final accessories = _allAccessories(data).where((a) => myAcc.contains(a.id)).toList();
    final favs = app.favoriteLenses;

    final counts = {
      'CAMERA': bodies['CAMERA']!.length,
      'ACTION': bodies['ACTION']!.length,
      'DRONE': bodies['DRONE']!.length,
      'GIMBAL': bodies['GIMBAL']!.length,
      'LENS': myLenses.length,
      'ACCESSORY': accessories.length,
      'FAV': favs.length,
    };
    final total = mine.length + myLenses.length + myAcc.length;

    final currentEmpty = counts[_tabKey] == 0;

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: const Text('我的器材', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            tooltip: '适配避坑指南',
            icon: Icon(Icons.menu_book_outlined, size: 20, color: p.textMid),
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const GuidePage())),
          ),
          IconButton(
            tooltip: '关于',
            icon: Icon(Icons.info_outline, size: 20, color: p.textMid),
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const AboutPage())),
          ),
          TextButton(
            onPressed: () => setState(() {
              _manage = !_manage;
              _picked.clear();
            }),
            child: Text(_manage ? '完成' : '管理',
                style: TextStyle(fontSize: 13.5, color: p.accent)),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          _SummaryCard(counts: counts, total: total, onTap: (i) => setState(() => _tabIndex = i)),
          const SizedBox(height: 10),
          _TabChips(
            tabs: _tabs,
            index: _tabIndex,
            label: _tabLabel,
            counts: counts,
            onTap: (i) => setState(() {
              _tabIndex = i;
              _picked.clear();
            }),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: TextField(
              controller: _search,
              focusNode: _searchFocus,
              style: TextStyle(fontSize: 14, color: p.textHi),
              decoration: InputDecoration(
                hintText: _searchHint,
                hintStyle: TextStyle(fontSize: 13, color: p.textLo),
                prefixIcon: Icon(Icons.search, size: 19, color: p.textLo),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: Icon(Icons.close, size: 18, color: p.textLo),
                        onPressed: () => _search.clear()),
                filled: true,
                fillColor: p.card,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 13),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999), borderSide: BorderSide(color: p.line)),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999), borderSide: BorderSide(color: p.line)),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999), borderSide: BorderSide(color: p.accent)),
              ),
            ),
          ),
          // 工具栏：已选 / 批量对比 / + 添加
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Row(
              children: [
                Text('已选 ${_picked.length} 项',
                    style: TextStyle(fontSize: 12, color: p.textLo)),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: _picked.length == 2 ? () => _batchCompare(app) : null,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _picked.length == 2 ? p.accentSoft : p.card2,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: _picked.length == 2 ? p.accent : p.line),
                    ),
                    child: Text('批量对比',
                        style: TextStyle(
                            fontSize: 12,
                            color: _picked.length == 2 ? p.accentDeep : p.textLo)),
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => _searchFocus.requestFocus(),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: p.accentSoft,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: p.accent),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.add, size: 14, color: p.accentDeep),
                        const SizedBox(width: 3),
                        Text('添加',
                            style: TextStyle(fontSize: 12, color: p.accentDeep)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _query.trim().isNotEmpty
                ? _searchResults(app, data)
                : (currentEmpty
                    ? _EmptyGear(
                        hint: switch (_tabKey) {
                          'CAMERA' || 'ACTION' || 'DRONE' || 'GIMBAL' =>
                            '还没有${_tabLabel(_tabKey)}，在上方搜索框查找型号',
                          'LENS' => '还没有镜头，在上方搜索框查找型号',
                          'ACCESSORY' => '还没有配件，在上方搜索转接环 / 增距镜 / 近摄环',
                          _ => '还没有收藏，在镜头详情页点右上角红心',
                        },
                      )
                    : _tabList(app, bodies, myLenses, accessories, favs)),
          ),
          if (currentEmpty && _query.trim().isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: GestureDetector(
                onTap: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => const LibraryPage())),
                child: Container(
                  height: 46,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: p.accent),
                  ),
                  child: Text('去器材库挑选',
                      style: TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w600, color: p.accent)),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _tabList(
    AppState app,
    Map<String, List<Camera>> bodies,
    List<Lens> lenses,
    List<_Accessory> accessories,
    List<Lens> favs,
  ) {
    final key = _tabKey;

    if (key == 'LENS') {
      return _list([
        for (final l in lenses)
          _LensRow(
            lens: l,
            manage: _manage,
            picked: _picked.contains(l.id),
            onTap: () => _openLens(l),
            onPick: () => _togglePick(l.id),
            onRemove: () => app.toggleMyLens(l.id),
          )
      ]);
    }
    if (key == 'ACCESSORY') {
      return _list([
        for (final a in accessories)
          _AccessoryRow(
            item: a,
            manage: _manage,
            picked: _picked.contains(a.id),
            onTap: () => _togglePick(a.id),
            onRemove: () => app.toggleMyAccessory(a.id),
          )
      ]);
    }
    if (key == 'FAV') {
      return _list([
        for (final l in favs)
          _LensRow(
            lens: l,
            manage: false,
            picked: false,
            onTap: () => _openLens(l),
            onPick: () {},
            onRemove: () => app.toggleFavorite(l.id),
          )
      ]);
    }
    final list = bodies[key] ?? const <Camera>[];
    return _list([
      for (final c in list)
        _CameraRow(
          camera: c,
          manage: _manage,
          picked: _picked.contains(c.id),
          onTap: () => _openCamera(c),
          onPick: () => _togglePick(c.id),
          onRemove: () => app.toggleMyCamera(c.id),
        )
    ]);
  }

  Widget _list(List<Widget> children) => ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: children.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (_, i) => children[i],
      );

  Widget _searchResults(AppState app, GearData data) {
    final p = AppTheme.of(context);
    final q = _query.trim().toLowerCase();
    final cams = data.cameras
        .where((c) => '${c.model} ${Meta.brandCn(c.brand)}'.toLowerCase().contains(q))
        .take(8)
        .toList();
    final lenses = data.lenses
        .where((l) =>
            '${l.model} ${Meta.brandCn(l.brand)} ${l.searchAliases}'.toLowerCase().contains(q))
        .take(8)
        .toList();
    final accs = _allAccessories(data)
        .where((a) => '${a.model} ${a.detail}'.toLowerCase().contains(q))
        .take(6)
        .toList();

    if (cams.isEmpty && lenses.isEmpty && accs.isEmpty) {
      return const EmptyHint('没有匹配的器材');
    }

    Widget row(String title, String sub, bool owned, VoidCallback onToggle) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: LFCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w600, color: p.textHi)),
                      const SizedBox(height: 3),
                      Text(sub, style: TextStyle(fontSize: 12, color: p.textMid)),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: onToggle,
                  child: Icon(owned ? Icons.check_circle : Icons.add_circle_outline,
                      size: 22, color: owned ? p.accent : p.textLo),
                ),
              ],
            ),
          ),
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        if (cams.isNotEmpty) ...[
          _section('机身', p),
          for (final c in cams)
            row(c.model, '${Meta.brandCn(c.brand)} · ${c.sensorCn} · ${c.mountObj.cn}',
                app.store.myCameras.contains(c.id), () => app.toggleMyCamera(c.id)),
        ],
        if (lenses.isNotEmpty) ...[
          _section('镜头', p),
          for (final l in lenses)
            row(l.model, '${Meta.brandCn(l.brand)} · ${l.specLabel} · ${l.mountLabel}',
                app.store.myLenses.contains(l.id), () => app.toggleMyLens(l.id)),
        ],
        if (accs.isNotEmpty) ...[
          _section('配件', p),
          for (final a in accs)
            row(a.model, a.detail, app.store.myAccessories.contains(a.id),
                () => app.toggleMyAccessory(a.id)),
        ],
      ],
    );
  }

  Widget _section(String text, LF p) => Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 6, left: 2),
        child: Text(text, style: TextStyle(fontSize: 12.5, color: p.textLo)),
      );

  void _togglePick(String id) {
    setState(() {
      _picked.contains(id) ? _picked.remove(id) : _picked.add(id);
      if (_picked.length > 2) _picked.remove(_picked.first);
    });
  }

  void _batchCompare(AppState app) {
    final ids = _picked.toList();
    final lenses = ids.map(app.repo.lensById).whereType<Lens>().toList();
    final cams = ids.map(app.repo.cameraById).whereType<Camera>().toList();
    if (lenses.length == 2) {
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ComparePage(initialA: lenses[0], initialB: lenses[1]),
      ));
    } else if (cams.length == 2) {
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ComparePage(
            initialLensMode: false, initialCamA: cams[0], initialCamB: cams[1]),
      ));
    }
    setState(() {
      _picked.clear();
      _manage = false;
    });
  }

  void _openCamera(Camera c) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => CameraDetailPage(camera: c)));

  void _openLens(Lens l) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => LensDetailPage(lens: l)));
}

/// 摘要卡：左侧两行计数，右侧相机图标 + 总数
class _SummaryCard extends StatelessWidget {
  final Map<String, int> counts;
  final int total;
  final ValueChanged<int> onTap;

  const _SummaryCard({required this.counts, required this.total, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.line),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('我的设备清单',
                    style: TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700, color: p.textHi)),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () => onTap(0),
                  child: Text(
                    '机身 ×${counts['CAMERA']} ｜ 运动 ×${counts['ACTION']} ｜ '
                    '无人机 ×${counts['DRONE']} ｜ 云台 ×${counts['GIMBAL']}',
                    style: TextStyle(fontSize: 11.5, color: p.textMid),
                  ),
                ),
                const SizedBox(height: 4),
                GestureDetector(
                  onTap: () => onTap(4),
                  child: Text(
                    '镜头 ×${counts['LENS']} ｜ 配件 ×${counts['ACCESSORY']}',
                    style: TextStyle(fontSize: 11.5, color: p.textMid),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.camera_alt_outlined, size: 34, color: p.accent),
          const SizedBox(width: 10),
          Text('$total',
              style: TextStyle(
                  fontSize: 34, fontWeight: FontWeight.w800, color: p.accent, height: 1)),
        ],
      ),
    );
  }
}

/// 分类 chip 行（替代 TabBar，对应原版顶部胶囊分类）
class _TabChips extends StatelessWidget {
  final List<String> tabs;
  final int index;
  final String Function(String) label;
  final Map<String, int> counts;
  final ValueChanged<int> onTap;

  const _TabChips({
    required this.tabs,
    required this.index,
    required this.label,
    required this.counts,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          for (var i = 0; i < tabs.length; i++)
            GestureDetector(
              onTap: () => onTap(i),
              child: Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: index == i ? p.accentSoft : p.card,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: index == i ? p.accent : p.line),
                ),
                child: Text(
                  '${label(tabs[i])} ${counts[tabs[i]]}',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: index == i ? p.accentDeep : p.textMid,
                    fontWeight: index == i ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _EmptyGear extends StatelessWidget {
  final String hint;
  const _EmptyGear({required this.hint});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 132,
            height: 96,
            child: CustomPaint(painter: _CameraArtPainter(p.textLo)),
          ),
          const SizedBox(height: 14),
          Text('暂无器材',
              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: p.textHi)),
          const SizedBox(height: 6),
          Text(hint,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, height: 1.6, color: p.textLo)),
        ],
      ),
    );
  }
}

/// 相机线稿（对应原版空状态的插图）
class _CameraArtPainter extends CustomPainter {
  final Color color;
  _CameraArtPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = color
      ..strokeJoin = StrokeJoin.round;
    final w = size.width, h = size.height;

    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.06, h * 0.30, w * 0.88, h * 0.58),
      const Radius.circular(8),
    );
    canvas.drawRRect(body, paint);

    // 顶部取景器凸起
    final top = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.28, h * 0.18, w * 0.26, h * 0.14),
      const Radius.circular(4),
    );
    canvas.drawRRect(top, paint);

    // 镜头
    final c = Offset(w * 0.52, h * 0.60);
    canvas.drawCircle(c, h * 0.20, paint);
    canvas.drawCircle(c, h * 0.12, paint);

    // 取景窗与指示灯
    canvas.drawRect(Rect.fromLTWH(w * 0.14, h * 0.38, w * 0.16, h * 0.10), paint);
    canvas.drawCircle(Offset(w * 0.84, h * 0.40), 2.2, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _CameraArtPainter old) => old.color != color;
}

class _PickCircle extends StatelessWidget {
  final bool picked;
  const _PickCircle(this.picked);

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    return Icon(picked ? Icons.check_circle : Icons.radio_button_unchecked,
        size: 20, color: picked ? p.accent : p.textLo);
  }
}

class _CameraRow extends StatelessWidget {
  final Camera camera;
  final bool manage;
  final bool picked;
  final VoidCallback onTap;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  const _CameraRow({
    required this.camera,
    required this.manage,
    required this.picked,
    required this.onTap,
    required this.onPick,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    return LFCard(
      onTap: manage ? onPick : onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          if (manage) ...[_PickCircle(picked), const SizedBox(width: 10)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(camera.model,
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: p.textHi)),
                const SizedBox(height: 3),
                Text('${Meta.brandCn(camera.brand)} · ${camera.sensorCn} · ${camera.mountObj.cn}',
                    style: TextStyle(fontSize: 12, color: p.textMid)),
              ],
            ),
          ),
          if (manage)
            IconButton(
              icon: Icon(Icons.delete_outline, size: 18, color: p.textLo),
              onPressed: onRemove,
            )
          else
            Icon(Icons.chevron_right, size: 18, color: p.textLo),
        ],
      ),
    );
  }
}

class _LensRow extends StatelessWidget {
  final Lens lens;
  final bool manage;
  final bool picked;
  final VoidCallback onTap;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  const _LensRow({
    required this.lens,
    required this.manage,
    required this.picked,
    required this.onTap,
    required this.onPick,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    return LFCard(
      onTap: manage ? onPick : onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          if (manage) ...[_PickCircle(picked), const SizedBox(width: 10)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(lens.model,
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: p.textHi)),
                const SizedBox(height: 3),
                Text('${lens.specLabel} · ${lens.mountLabel}',
                    style: TextStyle(fontSize: 12, color: p.textMid)),
              ],
            ),
          ),
          if (manage)
            IconButton(
              icon: Icon(Icons.delete_outline, size: 18, color: p.textLo),
              onPressed: onRemove,
            )
          else
            Icon(Icons.chevron_right, size: 18, color: p.textLo),
        ],
      ),
    );
  }
}

class _AccessoryRow extends StatelessWidget {
  final _Accessory item;
  final bool manage;
  final bool picked;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  const _AccessoryRow({
    required this.item,
    required this.manage,
    required this.picked,
    required this.onTap,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    final kindLabel = switch (item.kind) {
      'TELE' => '增距镜',
      'MACRO' => '近摄环',
      _ => '转接环',
    };
    return LFCard(
      onTap: manage ? onTap : null,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          if (manage) ...[_PickCircle(picked), const SizedBox(width: 10)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.model,
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: p.textHi)),
                const SizedBox(height: 3),
                Text('$kindLabel · ${item.detail}',
                    style: TextStyle(fontSize: 12, color: p.textMid)),
              ],
            ),
          ),
          if (manage)
            IconButton(
              icon: Icon(Icons.delete_outline, size: 18, color: p.textLo),
              onPressed: onRemove,
            )
          else
            Pill(kindLabel, color: p.accentDeep, bg: p.accentSoft, size: 11),
        ],
      ),
    );
  }
}
