import 'package:flutter/material.dart';

import '../app.dart';
import '../models.dart';
import 'detail.dart';
import 'theme.dart';
import 'widgets.dart';

class LensFitListPage extends StatefulWidget {
  final Camera camera;
  const LensFitListPage({super.key, required this.camera});

  @override
  State<LensFitListPage> createState() => _LensFitListPageState();
}

class _LensFitListPageState extends State<LensFitListPage> {
  late final List<MatchResult> _all;
  bool _onlyFits = true;
  String _query = '';
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _all = AppScope.of(context).repo.engine.lensesFor(widget.camera);
    _search.addListener(() => setState(() => _query = _search.text.trim()));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    final q = _query.toLowerCase();
    final list = _all.where((r) {
      if (_onlyFits && r.verdict == 'NO') return false;
      if (q.isEmpty) return true;
      return r.lens.model.toLowerCase().contains(q) ||
          Meta.brandCn(r.lens.brand).contains(q) ||
          (r.lens.searchAliases).toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: Text('${widget.camera.model} 适配镜头',
            maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
            child: TextField(
              controller: _search,
              style: TextStyle(fontSize: 14, color: p.textHi),
              decoration: InputDecoration(
                hintText: '在结果里筛选',
                hintStyle: TextStyle(fontSize: 14, color: p.textLo),
                prefixIcon: Icon(Icons.search, size: 20, color: p.textLo),
                filled: true,
                fillColor: p.card,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999), borderSide: BorderSide(color: p.line)),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999), borderSide: BorderSide(color: p.line)),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text('${list.length} 支', style: TextStyle(fontSize: 12.5, color: p.textLo)),
                const Spacer(),
                Text('只看装得上的', style: TextStyle(fontSize: 12.5, color: p.textMid)),
                Switch(
                  value: _onlyFits,
                  onChanged: (v) => setState(() => _onlyFits = v),
                  activeThumbColor: p.accent,
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) => _MatchTile(
                result: list[i],
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => MatchPage(camera: widget.camera, lens: list[i].lens),
                )),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CameraFitListPage extends StatefulWidget {
  final Lens lens;
  const CameraFitListPage({super.key, required this.lens});

  @override
  State<CameraFitListPage> createState() => _CameraFitListPageState();
}

class _CameraFitListPageState extends State<CameraFitListPage> {
  late final List<MatchResult> _all;
  bool _onlyFits = true;

  @override
  void initState() {
    super.initState();
    _all = AppScope.of(context).repo.engine.camerasFor(widget.lens);
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    final list = _onlyFits ? _all.where((r) => r.verdict != 'NO').toList() : _all;

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: Text('${widget.lens.model} 适配机身',
            maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                Text('${list.length} 台', style: TextStyle(fontSize: 12.5, color: p.textLo)),
                const Spacer(),
                Text('只看装得上的', style: TextStyle(fontSize: 12.5, color: p.textMid)),
                Switch(
                  value: _onlyFits,
                  onChanged: (v) => setState(() => _onlyFits = v),
                  activeThumbColor: p.accent,
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) => _MatchTile(
                result: list[i],
                cameraMode: true,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => MatchPage(camera: list[i].camera, lens: widget.lens),
                )),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MatchTile extends StatelessWidget {
  final MatchResult result;
  final bool cameraMode;
  final VoidCallback onTap;

  const _MatchTile({required this.result, required this.onTap, this.cameraMode = false});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    final color = switch (result.verdict) {
      'NATIVE' || 'GOOD' => p.good,
      'COMPROMISE' => p.warn,
      _ => p.bad,
    };
    return LFCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          SizedBox(
            width: 38,
            child: Column(
              children: [
                Text('${result.score}',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color, height: 1)),
                Text('分', style: TextStyle(fontSize: 10, color: p.textLo)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cameraMode ? result.camera.model : result.lens.model,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: p.textHi),
                ),
                const SizedBox(height: 3),
                Text(
                  cameraMode
                      ? '${Meta.brandCn(result.camera.brand)} · ${result.camera.sensorCn} · ${result.camera.mp.toStringAsFixed(0)}MP'
                      : '${result.lens.specLabel} · ${result.lens.mountLabel}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: p.textMid),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Pill(result.verdictLabel, color: color, size: 11),
        ],
      ),
    );
  }
}

class MatchPage extends StatefulWidget {
  final Camera camera;
  final Lens lens;
  const MatchPage({super.key, required this.camera, required this.lens});

  @override
  State<MatchPage> createState() => _MatchPageState();
}

class _MatchPageState extends State<MatchPage> {
  Adapter? _adapter;
  Teleconverter? _tele;
  MacroConverter? _macro;
  bool _initAccessories = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initAccessories) {
      _initAccessories = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    final app = AppScope.of(context);
    final engine = app.repo.engine;
    final result = engine.evaluate(
      widget.camera,
      widget.lens,
      PickedAccessory(adapter: _adapter, teleconverter: _tele, macro: _macro),
    );
    final adapters = engine.adaptersBetween(widget.lens, widget.camera);
    final teles = app.data.teles
        .where((t) => widget.lens.mountIds.contains(t.mount))
        .toList();
    final macros = app.data.macros
        .where((m) => widget.lens.mountIds.contains(m.mount))
        .toList();

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: const Text('适配结果', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          LFCard(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ScoreBadge(score: result.score, verdict: result.verdict),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(result.verdictLabel,
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.textHi)),
                      const SizedBox(height: 4),
                      Text(result.verdictHint,
                          style: TextStyle(fontSize: 12.5, height: 1.45, color: p.textMid)),
                      const SizedBox(height: 8),
                      Text('${widget.camera.model}  ×  ${widget.lens.model}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: p.textLo)),
                      Text(result.effectiveFocal,
                          style: TextStyle(fontSize: 12, color: p.accentDeep)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (adapters.isNotEmpty)
            LFCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('转接环', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.textHi)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _adapterChip(context, p, null, '不指定'),
                      for (final a in adapters)
                        _adapterChip(context, p, a, '${a.display} · ${Meta.cn('AfLevel', a.af)}'),
                    ],
                  ),
                ],
              ),
            ),
          if (teles.isNotEmpty) ...[
            const SizedBox(height: 12),
            LFCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('增距镜', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.textHi)),
                  Text('只列同卡口型号；是否兼容这支镜头由引擎判断',
                      style: TextStyle(fontSize: 11.5, color: p.textLo)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _pickChip(context, p, _tele == null, '不装增距镜',
                          () => setState(() => _tele = null)),
                      for (final t in teles)
                        _pickChip(
                          context,
                          p,
                          _tele?.id == t.id,
                          '${t.display} ${t.magnification}',
                          () => setState(() => _tele = t),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          if (macros.isNotEmpty) ...[
            const SizedBox(height: 12),
            LFCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('近摄转换器',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.textHi)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _pickChip(context, p, _macro == null, '不装',
                          () => setState(() => _macro = null)),
                      for (final m in macros)
                        _pickChip(
                          context,
                          p,
                          _macro?.id == m.id,
                          '${m.display} · ${m.ratio}',
                          () => setState(() => _macro = m),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          LFCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('逐项判断', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.textHi)),
                const SizedBox(height: 4),
                for (final d in result.dimensions) DimRow(d),
              ],
            ),
          ),
          if (result.reasons.isNotEmpty) ...[
            const SizedBox(height: 12),
            LFCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('说明', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.textHi)),
                  const SizedBox(height: 8),
                  for (final r in result.reasons)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(r, style: TextStyle(fontSize: 13, height: 1.6, color: p.textMid)),
                    ),
                ],
              ),
            ),
          ],
          if (result.suggestions.isNotEmpty) ...[
            const SizedBox(height: 12),
            LFCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('建议', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.textHi)),
                  const SizedBox(height: 8),
                  for (final s in result.suggestions)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: GestureDetector(
                        onTap: s.lensId == null
                            ? null
                            : () {
                                final l = app.repo.lensById(s.lensId);
                                if (l != null) {
                                  Navigator.of(context).push(MaterialPageRoute(
                                    builder: (_) => LensDetailPage(lens: l),
                                  ));
                                }
                              },
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              s.kind == 'LENS'
                                  ? Icons.swap_horiz
                                  : s.kind == 'ADAPTER'
                                      ? Icons.settings_input_component
                                      : Icons.lightbulb_outline,
                              size: 16,
                              color: p.accent,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(s.title,
                                      style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                          color: p.textHi)),
                                  if (s.subtitle.isNotEmpty)
                                    Text(s.subtitle,
                                        style: TextStyle(fontSize: 12, height: 1.45, color: p.textMid)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          Text(
            '结论仅供参考：兼容性来自镜头库的卡口与电子协议数据，个体差异请以实拍为准。',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, height: 1.5, color: p.textLo),
          ),
        ],
      ),
    );
  }

  Widget _pickChip(BuildContext context, LF p, bool active, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: active ? p.accentSoft : p.card2,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? p.accent : p.line),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            color: active ? p.accentDeep : p.textMid,
            fontWeight: active ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }

  Widget _adapterChip(BuildContext context, LF p, Adapter? a, String label) {
    final active = _adapter?.id == a?.id;
    return GestureDetector(
      onTap: () => setState(() => _adapter = a),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: active ? p.accentSoft : p.card2,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? p.accent : p.line),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 12.5,
                color: active ? p.accentDeep : p.textMid,
                fontWeight: active ? FontWeight.w600 : FontWeight.w400)),
      ),
    );
  }
}
