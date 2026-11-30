import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app.dart';
import '../models.dart';
import 'detail.dart';
import 'theme.dart';

/// 机身 / 镜头推荐列表
///
/// 排序口径（页面上会写清，避免"凭感觉"）：
/// · 镜头：画质等级 → MTF 评分 → 参考价（同等级越便宜越靠前）
/// · 机身：画幅等级 → 有效像素 → 防抖/连拍
class RecoPage extends StatelessWidget {
  final bool cameraMode;
  const RecoPage({super.key, required this.cameraMode});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    final data = AppScope.of(context).data;

    final cameras = cameraMode ? _rankCameras(data) : const <Camera>[];
    final lenses = cameraMode ? const <Lens>[] : _rankLenses(data);

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: Text(cameraMode ? '机身推荐' : '镜头推荐',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: p.accentSoft.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              cameraMode
                  ? '按画幅、有效像素、机身防抖与连拍综合排序，不是价格榜。'
                  : '按画质等级（官方评级 / 评测表 / 半画幅天梯图）排序，同档位价格低的靠前。',
              style: TextStyle(fontSize: 12, height: 1.6, color: p.accentDeep),
            ),
          ),
          const SizedBox(height: 12),
          if (cameraMode)
            for (final c in cameras) _CameraRecoCard(camera: c)
          else
            for (final l in lenses) _LensRecoCard(lens: l),
        ],
      ),
    );
  }

  static List<Camera> _rankCameras(GearData data) {
    final list = data.cameras.toList()
      ..sort((a, b) {
        final s = _cameraScore(b).compareTo(_cameraScore(a));
        if (s != 0) return s;
        return a.priceRef.compareTo(b.priceRef);
      });
    return list.take(40).toList();
  }

  static double _cameraScore(Camera c) {
    final rank = Meta.sensorRank(c.sensor) * 1000;
    final mp = c.mp;
    final ibis = c.ibis ? 40.0 : 0.0;
    final burst = math.min(c.burstFps, 40) * 2;
    return rank + mp + ibis + burst;
  }

  static List<Lens> _rankLenses(GearData data) {
    final list = data.lenses.toList()
      ..sort((a, b) {
        final ga = Meta.mtfStep(a.grade);
        final gb = Meta.mtfStep(b.grade);
        if (ga != gb) return gb.compareTo(ga);
        final ma = a.mtfScore;
        final mb = b.mtfScore;
        if (ma != mb) return mb.compareTo(ma);
        return a.priceRef.compareTo(b.priceRef);
      });
    return list.take(60).toList();
  }
}

class _LensRecoCard extends StatelessWidget {
  final Lens lens;
  const _LensRecoCard({required this.lens});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        onTap: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => LensDetailPage(lens: lens))),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: p.line),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(lens.model,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 14.5, fontWeight: FontWeight.w600, color: p.textHi)),
                    const SizedBox(height: 4),
                    Text(
                      '${Meta.brandCn(lens.brand)} · ${lens.specLabel} · ${lens.mountLabel}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: p.textMid),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _tag(p, '画质 ${Meta.mtfCn(lens.grade)}', accent: true),
                        if (lens.af) _tag(p, lens.screwDrive ? '螺丝刀 AF' : 'AF'),
                        if (lens.hasOis) _tag(p, '防抖'),
                        _tag(p, lens.priceLabel),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, size: 18, color: p.textLo),
            ],
          ),
        ),
      ),
    );
  }
}

class _CameraRecoCard extends StatelessWidget {
  final Camera camera;
  const _CameraRecoCard({required this.camera});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        onTap: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => CameraDetailPage(camera: camera))),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: p.line),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(camera.model,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 14.5, fontWeight: FontWeight.w600, color: p.textHi)),
                    const SizedBox(height: 4),
                    Text(
                      '${Meta.brandCn(camera.brand)} · ${camera.sensorCn} · ${camera.mountObj.cn}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: p.textMid),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _tag(p, '${camera.mp.toStringAsFixed(0)}MP', accent: true),
                        if (camera.ibis) _tag(p, '机身防抖'),
                        if (camera.burstFps >= 10) _tag(p, '连拍 ${camera.burstFps.toStringAsFixed(0)}fps'),
                        _tag(p, camera.priceLabel),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, size: 18, color: p.textLo),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _tag(LF p, String text, {bool accent = false}) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: accent ? p.accentSoft : p.card2,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(text,
          style: TextStyle(fontSize: 10.5, color: accent ? p.accentDeep : p.textMid)),
    );
