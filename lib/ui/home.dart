import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app.dart';
import '../version.dart';
import 'about_page.dart';
import 'adapter_dir.dart';
import 'brand_dir.dart';
import 'compare_page.dart';
import 'guide_page.dart';
import 'library.dart';
import 'reco_page.dart';
import 'scene_page.dart';
import 'theme.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _search = TextEditingController();
  bool _more = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _openLibrary({int tab = 0, String? query, bool focus = false}) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => LibraryPage(
        initialTab: tab,
        initialQuery: query,
        autofocusSearch: focus,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    final app = AppScope.of(context);
    final data = app.data;
    final accessories = data.adapters.length + data.teles.length + data.macros.length;

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            // 标题行
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text('镜配',
                    style: TextStyle(
                        fontSize: 27, fontWeight: FontWeight.w800, color: p.textHi, height: 1.1)),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: p.card2,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: p.line),
                  ),
                  child: Text('v$appVersion',
                      style: TextStyle(fontSize: 11, color: p.textLo)),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => app.setDark(!app.darkMode),
                  child: Icon(
                      app.darkMode ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                      size: 21,
                      color: p.textMid),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // 三颗大按钮
            Row(
              children: [
                Expanded(
                  child: _BigAction(
                    icon: Icons.camera_alt_outlined,
                    label: '选机身',
                    onTap: () => _openLibrary(tab: 0),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _BigAction(
                    icon: Icons.lens_outlined,
                    label: '选镜头',
                    onTap: () => _openLibrary(tab: 1),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _BigAction(
                    icon: Icons.search,
                    label: '查适配',
                    onTap: () => _openLibrary(focus: true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Center(
              child: GestureDetector(
                onTap: () => setState(() => _more = !_more),
                child: Text(
                  _more ? '更多工具 收起' : '更多工具 展开',
                  style: TextStyle(fontSize: 12, color: p.textLo),
                ),
              ),
            ),
            if (_more) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  _SmallTool(
                    icon: Icons.auto_awesome_outlined,
                    label: '场景选镜',
                    onTap: () => Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => const ScenePage())),
                  ),
                  _SmallTool(
                    icon: Icons.swap_horiz,
                    label: '对比',
                    onTap: () => Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => const ComparePage())),
                  ),
                  _SmallTool(
                    icon: Icons.settings_input_component,
                    label: '转接环',
                    onTap: () => Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => const AdapterDirectoryPage())),
                  ),
                  _SmallTool(
                    icon: Icons.storefront_outlined,
                    label: '品牌',
                    onTap: () => Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => const BrandDirectoryPage())),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 14),

            // 搜索
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _search,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (v) {
                      if (v.trim().isEmpty) return;
                      _openLibrary(query: v.trim());
                    },
                    style: TextStyle(fontSize: 14, color: p.textHi),
                    decoration: InputDecoration(
                      hintText: '输入镜头 / 机身型号',
                      hintStyle: TextStyle(fontSize: 13.5, color: p.textLo),
                      prefixIcon: Icon(Icons.search, size: 19, color: p.textLo),
                      filled: true,
                      fillColor: p.card,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: BorderSide(color: p.line)),
                      enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: BorderSide(color: p.line)),
                      focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: BorderSide(color: p.accent)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () {
                    final v = _search.text.trim();
                    _openLibrary(query: v.isEmpty ? null : v, focus: v.isEmpty);
                  },
                  child: Container(
                    height: 46,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [p.buttonStart, p.buttonEnd]),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text('搜索',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600, color: p.buttonText)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // 统计条
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: p.line),
              ),
              child: Row(
                children: [
                  Icon(Icons.camera_alt_outlined, size: 18, color: p.accent),
                  const SizedBox(width: 8),
                  Icon(Icons.lens_outlined, size: 18, color: p.textLo),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '机身 ${data.cameras.length} 台 · 镜头 ${data.lenses.length} 支 · 配件 $accessories 件',
                      style: TextStyle(fontSize: 12.5, color: p.textMid),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 好镜推荐
            Row(
              children: [
                Text('好镜推荐',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: p.textHi)),
                const Spacer(),
                GestureDetector(
                  onTap: () => _openLibrary(),
                  child: Row(
                    children: [
                      Text('更多', style: TextStyle(fontSize: 12, color: p.textLo)),
                      Icon(Icons.chevron_right, size: 15, color: p.textLo),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            LayoutBuilder(builder: (context, c) {
              final four = (c.maxWidth - 21) / 4 >= 76;
              final w = four ? (c.maxWidth - 21) / 4 : (c.maxWidth - 7) / 2;
              return Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  SizedBox(
                    width: w,
                    child: _RecoCard(
                        label: '机身推荐',
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => const RecoPage(cameraMode: true)))),
                  ),
                  SizedBox(
                    width: w,
                    child: _RecoCard(
                        label: '镜头推荐',
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => const RecoPage(cameraMode: false)))),
                  ),
                  SizedBox(
                    width: w,
                    child: _RecoCard(
                        label: '人像专区',
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => const ScenePage(initialScenes: ['PORTRAIT'])))),
                  ),
                  SizedBox(
                    width: w,
                    child: _RecoCard(
                        label: '风光专区',
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => const ScenePage(initialScenes: ['LANDSCAPE'])))),
                  ),
                ],
              );
            }),
            const SizedBox(height: 16),

            // 两张宽卡
            _WideCard(
              title: '关于 · 更新日志',
              subtitle: '版本 $appVersion · 数据 $accessories 件配件',
              icon: Icons.info_outline,
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const AboutPage())),
            ),
            const SizedBox(height: 8),
            _WideCard(
              title: '器材适配避坑指南',
              subtitle: '卡口、法兰距与转接兼容性要点',
              icon: Icons.menu_book_outlined,
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const GuidePage())),
            ),
            const SizedBox(height: 14),
              Center(
                child: Text('数据与算法移植自 Android 版「镜配」v2.00.37 · 完全离线',
                    style: TextStyle(fontSize: 11, color: p.textLo)),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }
}

class _BigAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _BigAction({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 58),
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [p.buttonStart, p.buttonEnd],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: p.accent.withValues(alpha: 0.22),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: p.buttonText),
            const SizedBox(height: 4),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 12.5, fontWeight: FontWeight.w700, color: p.buttonText)),
          ],
        ),
      ),
    );
  }
}

class _SmallTool extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _SmallTool({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.line),
              ),
              child: Icon(icon, size: 20, color: p.accent),
            ),
            const SizedBox(height: 5),
            Text(label, style: TextStyle(fontSize: 10.5, color: p.textMid)),
          ],
        ),
      ),
    );
  }
}

class _RecoCard extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _RecoCard({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 76),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.line),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // 镜头光环图形（原版是椭圆镜片插画）
            SizedBox(
              width: 40,
              height: 40,
              child: CustomPaint(painter: _LensRingPainter(p.accent, p.line)),
            ),
            const SizedBox(height: 8),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: p.textHi)),
          ],
        ),
      ),
    );
  }
}

class _LensRingPainter extends CustomPainter {
  final Color ring;
  final Color faint;
  _LensRingPainter(this.ring, this.faint);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) / 2;
    // 同心圆（正圆，不再画扁椭圆）
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = faint,
    );
    canvas.drawCircle(
      c,
      r * 0.68,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = ring.withValues(alpha: 0.8),
    );
    canvas.drawCircle(c, r * 0.22, Paint()..color = ring);
  }

  @override
  bool shouldRepaint(covariant _LensRingPainter old) => old.ring != ring;
}

class _WideCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _WideCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.line),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: p.accent),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w700, color: p.textHi)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: TextStyle(fontSize: 11.5, color: p.textLo)),
                ],
              ),
            ),
            Icon(Icons.chevron_right, size: 18, color: p.textLo),
          ],
        ),
      ),
    );
  }
}
