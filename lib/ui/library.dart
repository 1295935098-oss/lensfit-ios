import 'package:flutter/material.dart';

import '../app.dart';
import '../models.dart';
import 'detail.dart';
import 'theme.dart';
import 'widgets.dart';

/// 器材库：机身 / 镜头两个页签，支持搜索与品牌筛选。
/// [pickCamera] / [pickLens] 为 true 时用于选择器，点击即返回。
class LibraryPage extends StatefulWidget {
  final bool pickCamera;
  final bool pickLens;
  final int initialTab;
  final String? initialBrand;

  const LibraryPage({
    super.key,
    this.pickCamera = false,
    this.pickLens = false,
    this.initialTab = 0,
    this.initialBrand,
  });

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final _search = TextEditingController();
  String _query = '';
  String? _brand;

  @override
  void initState() {
    super.initState();
    _brand = widget.initialBrand;
    _tabs = TabController(length: 2, vsync: this, initialIndex: widget.initialTab);
    _tabs.addListener(() => setState(() => _brand = null));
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

    final brands = _isCameraTab ? repo.cameraBrands() : repo.lensBrands();
    if (_brand != null && !brands.contains(_brand)) _brand = null;

    final cameras = _isCameraTab ? repo.cameras(query: _query, brand: _brand) : const <Camera>[];
    final lenses = _isCameraTab ? const <Lens>[] : repo.lenses(query: _query, brand: _brand);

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
          BrandRow(brands: brands, selected: _brand, onSelect: (b) => setState(() => _brand = b)),
          const SizedBox(height: 6),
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
          Pill(lens.resolvingLabel,
              color: p.accentDeep, bg: p.accentSoft, size: 11),
        ],
      ),
    );
  }
}
