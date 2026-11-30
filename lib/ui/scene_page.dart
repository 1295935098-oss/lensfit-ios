import 'package:flutter/material.dart';

import '../app.dart';
import '../models.dart';
import '../scene.dart';
import 'detail.dart';
import 'library.dart';
import 'theme.dart';
import 'widgets.dart';

class ScenePage extends StatefulWidget {
  final List<String>? initialScenes;
  const ScenePage({super.key, this.initialScenes});

  @override
  State<ScenePage> createState() => _ScenePageState();
}

class _ScenePageState extends State<ScenePage> {
  final Set<String> _selected = {};
  Camera? _camera;
  late final List<SceneInfo> _scenes = SceneInfo.all();

  @override
  void initState() {
    super.initState();
    final preset = widget.initialScenes;
    if (preset != null && preset.isNotEmpty) {
      _selected.addAll(preset.where((k) => _scenes.any((s) => s.key == k)));
    } else if (_scenes.isNotEmpty) {
      _selected.add(_scenes.first.key);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    final app = AppScope.of(context);
    final engine = app.repo.engine;
    final sceneEngine = SceneEngine(engine);

    final rows = _selected.isEmpty
        ? <SceneLensRow>[]
        : sceneEngine.rank(_selected, _camera, app.data.lenses);

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: const Text('场景选镜', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
            child: Text('想拍什么？可多选',
                style: TextStyle(fontSize: 12.5, color: p.textLo)),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 34,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final s in _scenes)
                  GestureDetector(
                    onTap: () => setState(() {
                      _selected.contains(s.key) ? _selected.remove(s.key) : _selected.add(s.key);
                    }),
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: _selected.contains(s.key) ? p.accentSoft : p.card,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                            color: _selected.contains(s.key) ? p.accent : p.line),
                      ),
                      child: Text(
                        s.cn,
                        style: TextStyle(
                          fontSize: 13,
                          color: _selected.contains(s.key) ? p.accentDeep : p.textMid,
                          fontWeight:
                              _selected.contains(s.key) ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: GestureDetector(
              onTap: () async {
                final c = await Navigator.of(context).push<Camera>(
                  MaterialPageRoute(builder: (_) => const LibraryPage(pickCamera: true)),
                );
                if (c != null) setState(() => _camera = c);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.line),
                ),
                child: Row(
                  children: [
                    Icon(Icons.camera_alt_outlined, size: 16, color: p.textLo),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _camera == null ? '不限机身（按所有卡口推荐）' : '已选机身：${_camera!.display}',
                        style: TextStyle(fontSize: 13, color: _camera == null ? p.textMid : p.textHi),
                      ),
                    ),
                    if (_camera != null)
                      GestureDetector(
                        onTap: () => setState(() => _camera = null),
                        child: Icon(Icons.close, size: 16, color: p.textLo),
                      )
                    else
                      Icon(Icons.chevron_right, size: 18, color: p.textLo),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text('${rows.length} 支镜头匹配这些场景',
                style: TextStyle(fontSize: 12.5, color: p.textLo)),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: rows.isEmpty
                ? const EmptyHint('先选一个场景')
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                    itemCount: rows.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) => _SceneRowCard(
                      row: rows[i],
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => LensDetailPage(lens: rows[i].lens),
                      )),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _SceneRowCard extends StatelessWidget {
  final SceneLensRow row;
  final VoidCallback onTap;

  const _SceneRowCard({required this.row, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    final levelColor = switch (row.level) {
      'GOOD' => p.good,
      'OK' => p.warn,
      _ => p.bad,
    };
    return LFCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  row.lens.model,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: p.textHi),
                ),
              ),
              Pill('${row.goodCount}/${row.fits.length} 合适', color: levelColor, size: 11),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            '${Meta.brandCn(row.lens.brand)} · ${row.lens.specLabel} · ${row.lens.mountLabel}'
            ' · ${row.lens.priceLabel}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: p.textMid),
          ),
          const SizedBox(height: 8),
          for (final f in row.fits)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 5),
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: switch (f.level) {
                        'GOOD' => p.good,
                        'OK' => p.warn,
                        _ => p.bad,
                      },
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  SizedBox(
                    width: 46,
                    child: Text(f.scene.cn,
                        style: TextStyle(fontSize: 11.5, color: p.textLo)),
                  ),
                  Expanded(
                    child: Text(
                      f.detail,
                      style: TextStyle(fontSize: 11.5, height: 1.45, color: p.textMid),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
