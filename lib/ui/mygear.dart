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
  final int price;

  const _Accessory(this.id, this.kind, this.model, this.detail, this.price);
}

List<_Accessory> _allAccessories(GearData data) {
  final out = <_Accessory>[];
  for (final a in data.adapters) {
    out.add(_Accessory(a.id, 'ADAPTER', a.model, a.route,
        a.priceRef));
  }
  for (final t in data.teles) {
    out.add(_Accessory(t.id, 'TELE', t.model, '${t.magnification} · ${t.mountCn}', t.priceRef));
  }
  for (final m in data.macros) {
    out.add(_Accessory(m.id, 'MACRO', m.model, '${m.ratio} · ${m.mountCn}', m.priceRef));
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

  late final TabController _tab = TabController(length: _tabs.length, vsync: this);
  final _search = TextEditingController();
  String _query = '';
  bool _manage = false;
  final Set<String> _picked = {};

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() => _query = _search.text));
    _tab.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _tab.dispose();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    final app = AppScope.of(context);
    final data = app.data;

    final mine = app.store.myCameras;
    final myLenses = app.myLenses; // List<Lens>
    final myAcc = app.store.myAccessories;

    // 分类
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
          _SummaryCard(counts: counts, onTab: (i) {
            _tab.index = i;
            setState(() {});
          }),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: TextField(
              controller: _search,
              style: TextStyle(fontSize: 14, color: p.textHi),
              decoration: InputDecoration(
                hintText: '搜机身 / 镜头 / 配件，直接加入清单',
                hintStyle: TextStyle(fontSize: 13.5, color: p.textLo),
                prefixIcon: Icon(Icons.search, size: 20, color: p.textLo),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: Icon(Icons.close, size: 18, color: p.textLo),
                        onPressed: () => _search.clear()),
                filled: true,
                fillColor: p.card,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999), borderSide: BorderSide(color: p.line)),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999), borderSide: BorderSide(color: p.line)),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999), borderSide: BorderSide(color: p.accent)),
              ),
            ),
          ),
          if (_query.trim().isNotEmpty)
            Expanded(child: _searchResults(app, data))
          else ...[
            TabBar(
              controller: _tab,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelColor: p.accentDeep,
              unselectedLabelColor: p.textMid,
              indicatorColor: p.accent,
              indicatorSize: TabBarIndicatorSize.label,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              tabs: [
                for (final t in _tabs) Tab(text: '${_tabLabel(t)} ${counts[t]}'),
              ],
            ),
            Expanded(
              child: _tabList(app, bodies, myLenses, accessories, favs),
            ),
          ],
        ],
      ),
      bottomNavigationBar: _manage && _picked.length >= 1 ? _batchBar(context, app) : null,
    );
  }

  String _tabLabel(String key) => switch (key) {
        'CAMERA' => '机身',
        'ACTION' => '运动',
        'DRONE' => '无人机',
        'GIMBAL' => '云台',
        'LENS' => '镜头',
        'ACCESSORY' => '配件',
        _ => '收藏',
      };

  Widget _tabList(
    AppState app,
    Map<String, List<Camera>> bodies,
    List<Lens> lenses,
    List<_Accessory> accessories,
    List<Lens> favs,
  ) {
    final key = _tabs[_tab.index];
    final p = AppTheme.of(context);

    if (key == 'LENS') {
      return lenses.isEmpty
          ? const _EmptyGear('还没有镜头，在上方搜索框查找型号')
          : _list([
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
      return accessories.isEmpty
          ? const _EmptyGear('还没有配件，在上方搜索转接环 / 增距镜 / 近摄环')
          : _list([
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
      return favs.isEmpty
          ? const _EmptyGear('还没有收藏镜头，在镜头详情页点右上角红心')
          : _list([
              for (final l in favs)
                _LensRow(
                  lens: l,
                  manage: false,
                  picked: false,
                  onTap: () => _openLens(l),
                  onPick: () {},
                  onRemove: () => app.toggleFavorite(l.id),
                  removeLabel: '取消收藏',
                )
            ]);
    }
    final list = bodies[key] ?? const <Camera>[];
    if (list.isEmpty) {
      return _EmptyGear('还没有${_tabLabel(key)}，在上方搜索框查找型号');
    }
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
        padding: EdgeInsets.fromLTRB(16, 12, 16, _manage ? 90 : 24),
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
        .where((l) => '${l.model} ${Meta.brandCn(l.brand)} ${l.searchAliases}'.toLowerCase().contains(q))
        .take(8)
        .toList();
    final accs = _allAccessories(data)
        .where((a) => '${a.model} ${a.detail}'.toLowerCase().contains(q))
        .take(6)
        .toList();

    if (cams.isEmpty && lenses.isEmpty && accs.isEmpty) {
      return EmptyHint('没有匹配的器材');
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
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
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

  void _openCamera(Camera c) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => CameraDetailPage(camera: c)));

  void _openLens(Lens l) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => LensDetailPage(lens: l)));

  Widget _batchBar(BuildContext context, AppState app) {
    final p = AppTheme.of(context);
    final ids = _picked.toList();
    final lenses = ids.map(app.repo.lensById).whereType<Lens>().toList();
    final cams = ids.map(app.repo.cameraById).whereType<Camera>().toList();
    final sameType = (lenses.length == 2 && cams.isEmpty) || (cams.length == 2 && lenses.isEmpty);
    final canCompare = ids.length == 2 && sameType;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 22),
      decoration: BoxDecoration(
        color: p.card,
        border: Border(top: BorderSide(color: p.line)),
      ),
      child: Row(
        children: [
          Text('已选 ${ids.length}',
              style: TextStyle(fontSize: 13, color: p.textMid)),
          const Spacer(),
          Text(
            canCompare ? '开始对比' : '勾选 2 件同类器材后对比',
            style: TextStyle(fontSize: 12, color: p.textLo),
          ),
          const SizedBox(width: 10),
          GradientButton(
            label: '对比',
            expand: false,
            onTap: !canCompare
                ? null
                : () {
                    if (lenses.length == 2) {
                      Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => ComparePage(initialA: lenses[0], initialB: lenses[1]),
                      ));
                    } else {
                      Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => ComparePage(
                            initialLensMode: false,
                            initialCamA: cams[0],
                            initialCamB: cams[1]),
                      ));
                    }
                    setState(() {
                      _picked.clear();
                      _manage = false;
                    });
                  },
          ),
        ],
      ),
    );
  }
}

/// 摘要卡：机身 / 运动 / 无人机 / 云台 / 镜头 / 配件 计数
class _SummaryCard extends StatelessWidget {
  final Map<String, int> counts;
  final ValueChanged<int> onTab;

  const _SummaryCard({required this.counts, required this.onTab});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    Widget item(String label, int n, int tabIndex) => GestureDetector(
          onTap: () => onTab(tabIndex),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: n > 0 ? p.accentSoft : p.card2,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text('$label $n',
                style: TextStyle(
                    fontSize: 12,
                    color: n > 0 ? p.accentDeep : p.textLo,
                    fontWeight: n > 0 ? FontWeight.w600 : FontWeight.w400)),
          ),
        );

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [p.accentSoft, p.card]),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('我的设备清单',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: p.textHi)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              item('机身', counts['CAMERA'] ?? 0, 0),
              item('运动', counts['ACTION'] ?? 0, 1),
              item('无人机', counts['DRONE'] ?? 0, 2),
              item('云台', counts['GIMBAL'] ?? 0, 3),
              item('镜头', counts['LENS'] ?? 0, 4),
              item('配件', counts['ACCESSORY'] ?? 0, 5),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyGear extends StatelessWidget {
  final String text;
  const _EmptyGear(this.text);

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('暂无器材', style: TextStyle(fontSize: 14, color: p.textMid)),
            const SizedBox(height: 8),
            Text(text, textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, height: 1.6, color: p.textLo)),
            const SizedBox(height: 16),
            GradientButton(
              label: '去器材库挑选',
              expand: false,
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const LibraryPage())),
            ),
          ],
        ),
      ),
    );
  }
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
  final String removeLabel;

  const _LensRow({
    required this.lens,
    required this.manage,
    required this.picked,
    required this.onTap,
    required this.onPick,
    required this.onRemove,
    this.removeLabel = '移除',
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
