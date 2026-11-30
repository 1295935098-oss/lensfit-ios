import 'package:flutter/material.dart';

import '../app.dart';
import '../models.dart';
import '../radar.dart';
import 'library.dart';
import 'radar_chart.dart';
import 'theme.dart';
import 'widgets.dart';

class ComparePage extends StatefulWidget {
  final Lens? initialA;
  final Lens? initialB;
  final Camera? initialCamA;
  final Camera? initialCamB;
  final bool initialLensMode;

  const ComparePage({
    super.key,
    this.initialA,
    this.initialB,
    this.initialCamA,
    this.initialCamB,
    this.initialLensMode = true,
  });

  @override
  State<ComparePage> createState() => _ComparePageState();
}

class _ComparePageState extends State<ComparePage> {
  late bool _lensMode = widget.initialLensMode;
  late Lens? _lensA = widget.initialA;
  late Lens? _lensB = widget.initialB;
  late Camera? _camA = widget.initialCamA;
  late Camera? _camB = widget.initialCamB;

  Future<void> _pick(BuildContext context, bool isA) async {
    if (_lensMode) {
      final l = await Navigator.of(context).push<Lens>(
        MaterialPageRoute(builder: (_) => const LibraryPage(pickLens: true, initialTab: 1)),
      );
      if (l != null) setState(() => isA ? _lensA = l : _lensB = l);
    } else {
      final c = await Navigator.of(context).push<Camera>(
        MaterialPageRoute(builder: (_) => const LibraryPage(pickCamera: true)),
      );
      if (c != null) setState(() => isA ? _camA = c : _camB = c);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);

    final aName = _lensMode ? _lensA?.model : _camA?.model;
    final bName = _lensMode ? _lensB?.model : _camB?.model;

    List<(String, String, String)> rows = const [];
    if (_lensMode && _lensA != null && _lensB != null) {
      rows = _lensRows(_lensA!, _lensB!);
    } else if (!_lensMode && _camA != null && _camB != null) {
      rows = _camRows(_camA!, _camB!);
    }

    final series = <List<RadarAxis>>[];
    if (_lensMode && _lensA != null && _lensB != null) {
      series.add(Radar.lens(_lensA!));
      series.add(Radar.lens(_lensB!));
    } else if (!_lensMode && _camA != null && _camB != null) {
      series.add(Radar.camera(_camA!));
      series.add(Radar.camera(_camB!));
    }

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: const Text('对比', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
        children: [
          Row(
            children: [
              _modeChip(p, '镜头', _lensMode, () => setState(() => _lensMode = true)),
              const SizedBox(width: 8),
              _modeChip(p, '机身', !_lensMode, () => setState(() => _lensMode = false)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _slot(p, 'A', aName, p.accent, () => _pick(context, true))),
              const SizedBox(width: 10),
              Expanded(child: _slot(p, 'B', bName, p.good, () => _pick(context, false))),
            ],
          ),
          const SizedBox(height: 8),
          if (series.length == 2) ...[
            Center(child: RadarChart(series: series, size: 320, colors: [p.accent, p.good])),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 16,
                runSpacing: 6,
                children: [
                  _legendDot(p, p.accent, aName ?? 'A'),
                  _legendDot(p, p.good, bName ?? 'B'),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ] else
            const EmptyHint('选两支镜头（或两台机身）就能对比'),
          if (rows.isNotEmpty)
            LFCard(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
              child: Column(
                children: [
                  for (var i = 0; i < rows.length; i++) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 56,
                            child: Text(rows[i].$1,
                                style: TextStyle(fontSize: 12, color: p.textLo)),
                          ),
                          Expanded(
                            child: Text(rows[i].$2,
                                style: TextStyle(fontSize: 12.5, height: 1.45, color: p.textHi)),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(rows[i].$3,
                                style: TextStyle(fontSize: 12.5, height: 1.45, color: p.textHi)),
                          ),
                        ],
                      ),
                    ),
                    if (i != rows.length - 1) Divider(height: 0.5, color: p.line),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _modeChip(LF p, String label, bool active, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: active ? p.accentSoft : p.card,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: active ? p.accent : p.line),
          ),
          child: Text(label,
              style: TextStyle(
                  fontSize: 13,
                  color: active ? p.accentDeep : p.textMid,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400)),
        ),
      );

  Widget _slot(LF p, String tag, String? name, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 90,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: name == null ? p.line : color.withValues(alpha: 0.6)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 18,
                  height: 18,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                  child: Text(tag,
                      style: TextStyle(
                          fontSize: 10, fontWeight: FontWeight.w700, color: p.onAccent)),
                ),
                const Spacer(),
                if (name == null) Icon(Icons.add, size: 16, color: p.textLo),
              ],
            ),
            const Spacer(),
            Text(
              name ?? '点这里选择',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                height: 1.3,
                fontWeight: name == null ? FontWeight.w400 : FontWeight.w600,
                color: name == null ? p.textLo : p.textHi,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _legendDot(LF p, Color c, String label) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 8, height: 8, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
          const SizedBox(width: 5),
          Flexible(
            child: Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: p.textMid)),
          ),
        ],
      );

  List<(String, String, String)> _lensRows(Lens a, Lens b) {
    String w(int? g) => g == null ? '—' : '${g}g';
    String fl(String v) => v.isEmpty ? '—' : '${v}mm';
    return [
      ('焦段', a.focalLabel, b.focalLabel),
      ('光圈', a.aperture, b.aperture),
      ('像场', Meta.sensorCn(a.coverage), Meta.sensorCn(b.coverage)),
      ('卡口', a.mountLabel, b.mountLabel),
      ('画质', Meta.mtfEn(a.grade), Meta.mtfEn(b.grade)),
      ('对焦', a.motorLabel, b.motorLabel),
      ('防抖', a.hasOis ? '有' : '无', b.hasOis ? '有' : '无'),
      ('重量', w(a.weightG), w(b.weightG)),
      ('滤镜', fl(a.filterMm), fl(b.filterMm)),
      ('价格', a.priceLabel, b.priceLabel),
    ];
  }

  List<(String, String, String)> _camRows(Camera a, Camera b) => [
        ('画幅', a.sensorCn, b.sensorCn),
        ('像素', '${a.mp.toStringAsFixed(0)}MP', '${b.mp.toStringAsFixed(0)}MP'),
        ('卡口', a.mountObj.cn, b.mountObj.cn),
        ('连拍', a.burstText.isEmpty ? '—' : a.burstText, b.burstText.isEmpty ? '—' : b.burstText),
        ('视频', a.videoSpec.isEmpty ? '—' : a.videoSpec, b.videoSpec.isEmpty ? '—' : b.videoSpec),
        ('防抖', a.ibis ? '有' : '无', b.ibis ? '有' : '无'),
        ('重量', a.weightBody.isEmpty ? '—' : a.weightBody, b.weightBody.isEmpty ? '—' : b.weightBody),
        ('发布', a.releaseDate, b.releaseDate),
        ('价格', a.priceLabel, b.priceLabel),
      ];
}
