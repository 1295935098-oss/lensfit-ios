import 'package:flutter/material.dart';

import '../app.dart';
import '../models.dart';
import '../radar.dart';
import 'fit.dart';
import 'radar_chart.dart';
import 'theme.dart';
import 'widgets.dart';

class _HeaderCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Widget> chips;
  final String? price;

  const _HeaderCard({required this.title, required this.subtitle, this.chips = const [], this.price});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [p.accentSoft, p.card],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: p.textHi, height: 1.25)),
          const SizedBox(height: 6),
          Text(subtitle, style: TextStyle(fontSize: 13, color: p.textMid, height: 1.5)),
          if (chips.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: chips),
          ],
          if (price != null) ...[
            const SizedBox(height: 12),
            Text(price!, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: p.accentDeep)),
          ],
        ],
      ),
    );
  }
}

class CameraDetailPage extends StatelessWidget {
  final Camera camera;
  const CameraDetailPage({super.key, required this.camera});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    final app = AppScope.of(context);
    final inMine = app.store.myCameras.contains(camera.id);

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: Text(camera.display, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        actions: [
          IconButton(
            tooltip: inMine ? '从我的器材移除' : '加入我的器材',
            icon: Icon(inMine ? Icons.check_circle : Icons.add_circle_outline,
                color: inMine ? p.accent : p.textMid),
            onPressed: () => app.toggleMyCamera(camera.id),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _HeaderCard(
            title: camera.model,
            subtitle: '${Meta.brandCn(camera.brand)} · ${camera.releaseDate} 发布',
            price: '参考价 ${camera.priceLabel}',
            chips: [
              Pill(camera.sensorCn, color: p.accentDeep, bg: p.accentSoft),
              Pill(camera.mountObj.cn, color: p.textMid),
              Pill('${camera.mp.toStringAsFixed(0)}MP', color: p.textMid),
            ],
          ),
          const SizedBox(height: 14),
          GradientButton(
            label: '看这台机身能装哪些镜头',
            icon: Icons.camera_outlined,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => LensFitListPage(camera: camera)),
            ),
          ),
          const SizedBox(height: 18),
          LFCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('六维', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.textHi)),
                const SizedBox(height: 4),
                Center(child: RadarChart(series: [Radar.camera(camera)], size: 290)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (camera.desc.isNotEmpty) ...[
            LFCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('定位', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.textHi)),
                  const SizedBox(height: 8),
                  Text(camera.desc, style: TextStyle(fontSize: 13.5, height: 1.6, color: p.textMid)),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (camera.highlights.isNotEmpty) ...[
            LFCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('亮点', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.textHi)),
                  const SizedBox(height: 10),
                  for (final h in camera.highlights)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(h,
                                style: TextStyle(fontSize: 13, height: 1.55, color: p.textMid)),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          LFCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('规格', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.textHi)),
                const SizedBox(height: 6),
                SpecLine(label: '传感器', value: '${camera.sensorType}（${camera.sensorCn}）'),
                SpecLine(label: '有效像素', value: camera.pixelText),
                SpecLine(label: '处理器', value: camera.processor),
                SpecLine(label: '对焦', value: camera.afSpec),
                SpecLine(label: '识别对象', value: camera.afSubject),
                SpecLine(label: '连拍', value: camera.burstDetail),
                SpecLine(label: '视频', value: camera.videoSpec),
                SpecLine(label: 'Log', value: camera.logProfile),
                SpecLine(label: '取景器', value: camera.evfSpec),
                SpecLine(label: '屏幕', value: camera.screenSpec),
                SpecLine(label: '防抖', value: camera.ibisText),
                SpecLine(label: '存储', value: camera.cardSlots),
                SpecLine(label: '电池', value: camera.battery),
                SpecLine(label: '重量', value: '${camera.weightBody}（含电池 ${camera.weightKit}）'),
                SpecLine(label: '尺寸', value: camera.dimensions),
                if (camera.note.isNotEmpty) SpecLine(label: '备注', value: camera.note),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class LensDetailPage extends StatelessWidget {
  final Lens lens;
  const LensDetailPage({super.key, required this.lens});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    final app = AppScope.of(context);
    final fav = app.store.favorites.contains(lens.id);
    final inMine = app.store.myLenses.contains(lens.id);
    final gradeEn = Meta.mtfEn(lens.grade);
    final gradeDesc = (Meta.enums['MtfGrade']?[lens.grade] as Map<String, dynamic>?)?['desc'] as String? ?? '';

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: Text(lens.display,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        actions: [
          IconButton(
            icon: Icon(fav ? Icons.favorite : Icons.favorite_border, color: fav ? p.bad : p.textMid),
            onPressed: () => app.toggleFavorite(lens.id),
          ),
          IconButton(
            icon: Icon(inMine ? Icons.check_circle : Icons.add_circle_outline,
                color: inMine ? p.accent : p.textMid),
            onPressed: () => app.toggleMyLens(lens.id),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _HeaderCard(
            title: lens.model,
            subtitle: '${Meta.brandCn(lens.brand)} · ${lens.mountLabel} 卡口 · ${lens.releaseDate}',
            price: '参考价 ${lens.priceLabel}',
            chips: [
              Pill(lens.specLabel, color: p.accentDeep, bg: p.accentSoft),
              Pill(lens.resolvingLabel, color: p.textMid),
              if (lens.af) Pill('自动对焦', color: p.good) else Pill('手动对焦', color: p.warn),
            ],
          ),
          const SizedBox(height: 14),
          GradientButton(
            label: '看这支镜头能装哪些机身',
            icon: Icons.camera_alt_outlined,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => CameraFitListPage(lens: lens)),
            ),
          ),
          const SizedBox(height: 18),
          LFCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('画质等级', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.textHi)),
                    const Spacer(),
                    Pill('$gradeEn · ${lens.gradeSourceLabel}', color: p.accentDeep, bg: p.accentSoft),
                  ],
                ),
                if (gradeDesc.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(gradeDesc, style: TextStyle(fontSize: 13, height: 1.6, color: p.textMid)),
                ],
                const SizedBox(height: 4),
                SpecLine(label: '中心锐度', value: Meta.mtfEn(lens.centerGrade)),
                SpecLine(label: 'MTF 评分', value: lens.mtfScore > 0 ? lens.mtfScore.toStringAsFixed(0) : ''),
                if (lens.starAdequateMp != null)
                  SpecLine(label: '可喂饱', value: '约 ${lens.starAdequateMp!.toStringAsFixed(0)}MP 以内'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          LFCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('六维', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.textHi)),
                const SizedBox(height: 4),
                Center(child: RadarChart(series: [Radar.lens(lens)], size: 290)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          LFCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('规格', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.textHi)),
                const SizedBox(height: 6),
                SpecLine(label: '焦段', value: lens.focalLabel),
                SpecLine(label: '最大光圈', value: lens.aperture),
                SpecLine(label: '像场', value: Meta.sensorCn(lens.coverage)),
                SpecLine(label: '卡口', value: lens.mountLabel),
                SpecLine(label: '最近对焦', value: lens.minFocus),
                SpecLine(label: '滤镜口径', value: lens.filterMm.isEmpty ? '' : '${lens.filterMm}mm'),
                SpecLine(label: '重量', value: lens.weightG == null ? '' : '${lens.weightG}g'),
                SpecLine(label: '长度', value: lens.lengthMm > 0 ? '${lens.lengthMm.toStringAsFixed(1)}mm' : ''),
                SpecLine(label: '对焦马达', value: lens.motorLabel),
                SpecLine(label: '对焦速度', value: lens.speedLabel),
                SpecLine(label: '防抖', value: lens.hasOis ? '有' : '无'),
                SpecLine(label: '变焦方式', value: lens.zoomLabel),
                if (lens.note.isNotEmpty) SpecLine(label: '说明', value: lens.note),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
