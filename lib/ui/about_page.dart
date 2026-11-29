import 'package:flutter/material.dart';

import '../app.dart';
import '../version.dart';
import 'guide_page.dart';
import 'theme.dart';
import 'widgets.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    final data = AppScope.of(context).data;

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: const Text('关于', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
        children: [
          Center(
            child: Column(
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0D0C0F),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Center(
                    child: SizedBox(
                      width: 52,
                      height: 52,
                      child: CustomPaint(painter: _MarkPainter(p.accent)),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text('镜配',
                    style: TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w800, color: p.textHi)),
                const SizedBox(height: 4),
                Text('版本 $appVersion ($appBuild)',
                    style: TextStyle(fontSize: 12, color: p.textLo)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          LFCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('这是什么',
                    style: TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700, color: p.textHi)),
                const SizedBox(height: 8),
                Text(
                  '镜配帮你判断一支镜头装到一台机身上到底能不能用：卡口能不能接、要不要转接环、'
                  '自动对焦和光圈还在不在、画幅盖不盖得住、镜头的解析力喂不喂得饱这颗传感器。',
                  style: TextStyle(fontSize: 13, height: 1.7, color: p.textMid),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          LFCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('收录数据',
                    style: TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700, color: p.textHi)),
                const SizedBox(height: 10),
                _stat(p, '机身', '${data.cameras.length} 台'),
                _stat(p, '镜头', '${data.lenses.length} 支'),
                _stat(p, '卡口', '${data.mounts.length} 种'),
                _stat(p, '转接环', '${data.adapters.length} 个'),
                _stat(p, '增距镜', '${data.teles.length} 个'),
                _stat(p, '近摄转换器', '${data.macros.length} 个'),
              ],
            ),
          ),
          const SizedBox(height: 10),
          LFCard(
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const GuidePage())),
            child: Row(
              children: [
                Icon(Icons.menu_book_outlined, size: 18, color: p.accent),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('适配避坑指南',
                      style: TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w600, color: p.textHi)),
                ),
                Icon(Icons.chevron_right, size: 18, color: p.textLo),
              ],
            ),
          ),
          const SizedBox(height: 10),
          LFCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('说明',
                    style: TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700, color: p.textHi)),
                const SizedBox(height: 8),
                Text(
                  '· 数据与匹配逻辑移植自 Android 版「镜配」v2.00.37。\n'
                  '· 结论基于卡口、像场与官方/评测数据的推算，个体差异、转接环固件版本都会影响实际表现，'
                  '重要采购决策请以实拍为准。\n'
                  '· 价格是参考二手/新品行价，不构成报价。\n'
                  '· 本 App 完全离线运行，不联网、不收集任何信息。',
                  style: TextStyle(fontSize: 12.5, height: 1.75, color: p.textMid),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Center(
            child: Text('Flutter · iOS 版',
                style: TextStyle(fontSize: 11, color: p.textLo)),
          ),
        ],
      ),
    );
  }

  Widget _stat(LF p, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Text(label, style: TextStyle(fontSize: 13, color: p.textMid)),
          const Spacer(),
          Text(value,
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600, color: p.textHi)),
        ],
      ),
    );
  }
}

/// 用原版图标同一套几何画的矢量标记
class _MarkPainter extends CustomPainter {
  final Color color;
  _MarkPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.46;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.055;
    canvas.drawCircle(c, r, paint);
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r * 0.69),
      3.58,
      5.32,
      false,
      paint..strokeWidth = size.width * 0.034,
    );
    canvas.drawCircle(c, r * 0.37, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _MarkPainter old) => old.color != color;
}
