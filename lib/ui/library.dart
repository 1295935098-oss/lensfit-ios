import 'package:flutter/material.dart';

import '../app.dart';
import '../filters.dart';
import '../models.dart';
import '../repo.dart';
import 'detail.dart';
import 'theme.dart';
import 'widgets.dart';

/// 器材库：机身 / 镜头两个页签，带原版那套筛选面板。
/// [pickCamera] / [pickLens] 为 true 时用于选择器，点击即返回。
class LibraryPage extends StatefulWidget {
  final bool pickCamera;
  final bool pickLens;
  final int initialTab;
  final String? initialBrand;
  final bool initialFilterOpen;
  final String? initialQuery;
  final bool autofocusSearch;

  const LibraryPage({
    super.key,
    this.pickCamera = false,
    this.pickLens = false,
    this.initialTab = 0,
    this.initialBrand,
    this.initialFilterOpen = false,
    this.initialQuery,
    this.autofocusSearch = false,
  });

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final _search = TextEditingController();
  final _lensFilter = LensFilter();
  final _camFilter = CameraFilter();

  String _query = '';
  late bool _filterOpen = widget.initialFilterOpen;

  @override
  void initState() {
    super.initState();
    if (widget.initialBrand != null) {
      if (widget.initialTab == 0) {
        _camFilter.brands.add(widget.initialBrand!);
      } else {
        _lensFilter.brand = widget.initialBrand;
      }
    }
    if (widget.initialQuery != null) {
      _query = widget.initialQuery!;
      _search.text = widget.initialQuery!;
    }
    _tabs = TabController(length: 2, vsync: this, initialIndex: widget.initialTab);
    _tabs.addListener(() => setState(() {}));
    _search.addListener(() => setState(() => _query = _search.text));
  }

  @override
  void dispose() {
    _tabs.dispose();
    _search.dispose();
    super.dispose();
  }

  bool get _isCameraTab => _tabs.index == 0;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    final app = AppScope.of(context);
    final repo = app.repo;

    final cameras = _isCameraTab
        ? repo.cameras(query: _query).where(_camFilter.matches).toList()
        : const <Camera>[];
    final lenses = _isCameraTab
        ? const <Lens>[]
        : repo.lenses(query: _query).where(_lensFilter.matches).toList();

    final isFilterActive = _isCameraTab ? _camFilter.isActive : _lensFilter.isActive;
    final summary = _isCameraTab ? _camFilter.summary : _lensFilter.summary;
    final count = _isCameraTab ? cameras.length : lenses.length;

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: Text(widget.pickCamera ? '选择机身' : widget.pickLens ? '选择镜头' : '器材库',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        bottom: TabBar(
          controller: _tabs,
          labelColor: p.accentDeep,
          unselectedLabelColor: p.textMid,
          indicatorColor: p.accent,
          indicatorSize: TabBarIndicatorSize.label,
          tabs: const [Tab(text: '机身'), Tab(text: '镜头')],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: TextField(
              controller: _search,
              autofocus: widget.autofocusSearch,
              style: TextStyle(fontSize: 14, color: p.textHi),
              decoration: InputDecoration(
                hintText: _isCameraTab ? '搜机身型号，如 A7M4、R5' : '搜镜头，如 24-70、50 1.8',
                hintStyle: TextStyle(fontSize: 14, color: p.textLo),
                prefixIcon: Icon(Icons.search, size: 20, color: p.textLo),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: Icon(Icons.close, size: 18, color: p.textLo),
                        onPressed: () => _search.clear(),
                      ),
                filled: true,
                fillColor: p.card,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: BorderSide(color: p.line),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: BorderSide(color: p.line),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: BorderSide(color: p.accent),
                ),
              ),
            ),
          ),
          _FilterBar(
            open: _filterOpen,
            active: isFilterActive,
            summary: summary,
            count: count,
            isCamera: _isCameraTab,
            onToggle: () => setState(() => _filterOpen = !_filterOpen),
            onReset: () => setState(() {
              _isCameraTab ? _camFilter.reset() : _lensFilter.reset();
            }),
          ),
          if (_filterOpen)
            _FilterPanel(
              isCamera: _isCameraTab,
              lensFilter: _lensFilter,
              camFilter: _camFilter,
              repo: repo,
              onChanged: () => setState(() {}),
            ),
          Expanded(
            child: Builder(builder: (ctx) {
              final entries = _buildEntries(app, cameras, lenses);
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                itemCount: entries.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final e = entries[i];
                  if (e is String) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 6, left: 2, bottom: 2),
                      child: Text(e, style: TextStyle(fontSize: 12.5, color: p.textLo)),
                    );
                  }
                  if (e is Camera) {
                    return _CameraTile(camera: e, onTap: () => _open(context, camera: e));
                  }
                  final l = e as Lens;
                  return _LensTile(lens: l, onTap: () => _open(context, lens: l));
                },
              );
            }),
          ),
        ],
      ),
    );
  }

  /// 选择器模式下把「我的机身 / 我的镜头」提到最前面（对应原版 PickCamera/PickLens）
  List<Object> _buildEntries(AppState app, List<Camera> cameras, List<Lens> lenses) {
    final picking = widget.pickCamera || widget.pickLens;
    if (!picking) {
      return _isCameraTab ? List<Object>.from(cameras) : List<Object>.from(lenses);
    }
    final out = <Object>[];
    if (_isCameraTab) {
      final my = cameras.where((c) => app.store.myCameras.contains(c.id)).toList();
      final rest = cameras.where((c) => !app.store.myCameras.contains(c.id)).toList();
      if (my.isNotEmpty) {
        out.add('我的机身');
        out.addAll(my);
        if (rest.isNotEmpty) out.add('其他机身');
      }
      out.addAll(rest);
    } else {
      final my = lenses.where((l) => app.store.myLenses.contains(l.id)).toList();
      final rest = lenses.where((l) => !app.store.myLenses.contains(l.id)).toList();
      if (my.isNotEmpty) {
        out.add('我的镜头');
        out.addAll(my);
        if (rest.isNotEmpty) out.add('其他镜头');
      }
      out.addAll(rest);
    }
    return out;
  }

  void _open(BuildContext context, {Camera? camera, Lens? lens}) {
    if (camera != null && widget.pickCamera) {
      Navigator.of(context).pop(camera);
      return;
    }
    if (lens != null && widget.pickLens) {
      Navigator.of(context).pop(lens);
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => camera != null ? CameraDetailPage(camera: camera) : LensDetailPage(lens: lens!),
    ));
  }
}

/// 筛选条：筛选按钮 + 已选摘要 + 当前数量
class _FilterBar extends StatelessWidget {
  final bool open;
  final bool active;
  final List<String> summary;
  final int count;
  final bool isCamera;
  final VoidCallback onToggle;
  final VoidCallback onReset;

  const _FilterBar({
    required this.open,
    required this.active,
    required this.summary,
    required this.count,
    required this.isCamera,
    required this.onToggle,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: onToggle,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: active ? p.accentSoft : p.card,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: active ? p.accent : p.line),
              ),
              child: Row(
                children: [
                  Icon(Icons.tune, size: 15,
                      color: active ? p.accentDeep : p.textMid),
                  const SizedBox(width: 5),
                  Text('筛选',
                      style: TextStyle(
                          fontSize: 13,
                          color: active ? p.accentDeep : p.textMid,
                          fontWeight: active ? FontWeight.w600 : FontWeight.w400)),
                  Icon(open ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                      size: 16, color: active ? p.accentDeep : p.textLo),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              summary.isEmpty ? '共 $count ${isCamera ? '台' : '支'}' : summary.join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: p.textLo),
            ),
          ),
          if (active)
            GestureDetector(
              onTap: onReset,
              child: Text('重置', style: TextStyle(fontSize: 12.5, color: p.accent)),
            ),
        ],
      ),
    );
  }
}

class _FilterPanel extends StatelessWidget {
  final bool isCamera;
  final LensFilter lensFilter;
  final CameraFilter camFilter;
  final GearRepository repo;
  final VoidCallback onChanged;

  const _FilterPanel({
    required this.isCamera,
    required this.lensFilter,
    required this.camFilter,
    required this.repo,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    final sections = <Widget>[];

    void section(String title, List<Widget> chips) {
      sections.add(Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(fontSize: 12, color: p.textLo)),
            const SizedBox(height: 6),
            Wrap(spacing: 7, runSpacing: 7, children: chips),
          ],
        ),
      ));
    }

    Widget chip(String label, bool on, VoidCallback onTap) => GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: on ? p.accentSoft : p.card2,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: on ? p.accent : p.line),
            ),
            child: Text(label,
                style: TextStyle(
                    fontSize: 12,
                    color: on ? p.accentDeep : p.textMid,
                    fontWeight: on ? FontWeight.w600 : FontWeight.w400)),
          ),
        );

    if (isCamera) {
      final brands = repo.cameraBrands();
      final mounts = repo.data.mounts.keys.toList();
      section('品牌', [
        for (final b in brands)
          chip(Meta.brandCn(b), camFilter.brands.contains(b), () {
            camFilter.brands.contains(b) ? camFilter.brands.remove(b) : camFilter.brands.add(b);
            onChanged();
          })
      ]);
      section('价格', [
        for (final k in FilterOptions.priceBands)
          chip(Meta.cn('PriceBand', k), camFilter.prices.contains(k), () {
            camFilter.prices.contains(k) ? camFilter.prices.remove(k) : camFilter.prices.add(k);
            onChanged();
          })
      ]);
      section('产品类型', [
        for (final k in FilterOptions.bodyKinds)
          chip(Meta.cn('BodyKind', k), camFilter.bodyKinds.contains(k), () {
            camFilter.bodyKinds.contains(k)
                ? camFilter.bodyKinds.remove(k)
                : camFilter.bodyKinds.add(k);
            onChanged();
          })
      ]);
      section('传感器尺寸', [
        for (final s in FilterOptions.sensorOrder)
          chip(Meta.sensorCn(s), camFilter.sensors.contains(s), () {
            camFilter.sensors.contains(s) ? camFilter.sensors.remove(s) : camFilter.sensors.add(s);
            onChanged();
          })
      ]);
      section('有效像素', [
        for (final k in FilterOptions.pixelBands)
          chip(Meta.cn('PixelBand', k), camFilter.bands.contains(k), () {
            camFilter.bands.contains(k) ? camFilter.bands.remove(k) : camFilter.bands.add(k);
            onChanged();
          })
      ]);
      section('镜头卡口', [
        for (final m in mounts)
          chip(Meta.mounts[m]?.cn ?? m, camFilter.mounts.contains(m), () {
            camFilter.mounts.contains(m) ? camFilter.mounts.remove(m) : camFilter.mounts.add(m);
            onChanged();
          })
      ]);
    } else {
      final brands = repo.lensBrands();
      final mounts = repo.data.mounts.keys.toList();
      section('镜头类型', [
        for (final k in FilterOptions.lensKinds)
          chip(Meta.cn('LensKind', k), lensFilter.kind == k, () {
            lensFilter.kind = k;
            onChanged();
          })
      ]);
      section('对焦方式', [
        for (final k in FilterOptions.focusModes)
          chip(Meta.cn('FocusMode', k), lensFilter.focus == k, () {
            lensFilter.focus = k;
            onChanged();
          })
      ]);
      section('焦段', [
        for (final k in FilterOptions.focalBands)
          chip(Meta.cn('FocalBand', k), lensFilter.band == k, () {
            lensFilter.band = lensFilter.band == k ? null : k;
            onChanged();
          })
      ]);
      section('画幅类型', [
        for (final s in FilterOptions.sensorOrder)
          chip(Meta.sensorCn(s), lensFilter.coverage == s, () {
            lensFilter.coverage = lensFilter.coverage == s ? null : s;
            onChanged();
          })
      ]);
      section('卡口', [
        for (final m in mounts)
          chip(Meta.mounts[m]?.cn ?? m, lensFilter.mounts.contains(m), () {
            lensFilter.toggleMount(m);
            onChanged();
          })
      ]);
      section('品牌', [
        for (final b in brands)
          chip(Meta.brandCn(b), lensFilter.brand == b, () {
            lensFilter.brand = lensFilter.brand == b ? null : b;
            onChanged();
          })
      ]);
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.line),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.42),
        child: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: sections),
        ),
      ),
    );
  }
}

class _CameraTile extends StatelessWidget {
  final Camera camera;
  final VoidCallback onTap;
  const _CameraTile({required this.camera, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    return LFCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(camera.model,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: p.textHi)),
                const SizedBox(height: 4),
                Text(
                  '${Meta.brandCn(camera.brand)} · ${camera.sensorCn} · ${camera.mp.toStringAsFixed(0)}MP · ${camera.mountObj.cn}',
                  style: TextStyle(fontSize: 12.5, color: p.textMid),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(camera.priceLabel, style: TextStyle(fontSize: 12.5, color: p.accent)),
        ],
      ),
    );
  }
}

class _LensTile extends StatelessWidget {
  final Lens lens;
  final VoidCallback onTap;
  const _LensTile({required this.lens, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    return LFCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(lens.model,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: p.textHi)),
                const SizedBox(height: 4),
                Text(
                  '${Meta.brandCn(lens.brand)} · ${lens.specLabel} · ${lens.mountLabel}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, color: p.textMid),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Pill(lens.resolvingLabel, color: p.accentDeep, bg: p.accentSoft, size: 11),
        ],
      ),
    );
  }
}
