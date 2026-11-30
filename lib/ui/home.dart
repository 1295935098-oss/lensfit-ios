import 'package:flutter/material.dart';

import '../app.dart';
import '../models.dart';
import 'adapter_dir.dart';
import 'brand_dir.dart';
import 'compare_page.dart';
import 'detail.dart';
import 'fit.dart';
import 'library.dart';
import 'scene_page.dart';
import 'theme.dart';
import 'widgets.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    final app = AppScope.of(context);
    final data = app.data;

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        titleSpacing: 18,
        title: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: p.accent, width: 2.5),
              ),
              child: Center(
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text('镜配', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: p.textHi)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: '切换深浅色',
            icon: Icon(app.darkMode ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                color: p.textMid, size: 20),
            onPressed: () => app.setDark(!app.darkMode),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [p.accentSoft, p.card],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: p.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('先算清楚\n能不能装、装得好不好',
                    style: TextStyle(
                        fontSize: 22, height: 1.35, fontWeight: FontWeight.w800, color: p.textHi)),
                const SizedBox(height: 8),
                Text(
                  '${data.cameras.length} 台机身 · ${data.lenses.length} 支镜头 · ${data.mounts.length} 种卡口',
                  style: TextStyle(fontSize: 12.5, color: p.textMid),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: GradientButton(
                        label: '选机身',
                        icon: Icons.camera_alt_outlined,
                        onTap: () async {
                          final c = await Navigator.of(context).push<Camera>(
                            MaterialPageRoute(builder: (_) => const LibraryPage(pickCamera: true)),
                          );
                          if (c != null && context.mounted) {
                            Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => LensFitListPage(camera: c),
                            ));
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GestureDetector(
                        onTap: () async {
                          final l = await Navigator.of(context).push<Lens>(
                            MaterialPageRoute(
                                builder: (_) => const LibraryPage(pickLens: true, initialTab: 1)),
                          );
                          if (l != null && context.mounted) {
                            Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => CameraFitListPage(lens: l),
                            ));
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          decoration: BoxDecoration(
                            color: p.card,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: p.accent.withValues(alpha: 0.55)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.camera_outlined, size: 18, color: p.accentDeep),
                              const SizedBox(width: 8),
                              Text('选镜头',
                                  style: TextStyle(
                                      color: p.accentDeep, fontSize: 15, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const SectionHeader(title: '工具'),
          Row(
            children: [
              Expanded(
                child: _ToolCard(
                  icon: Icons.auto_awesome_outlined,
                  title: '场景选镜',
                  subtitle: '按题材推荐',
                  onTap: () => Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => const ScenePage())),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ToolCard(
                  icon: Icons.compare_arrows,
                  title: '对比',
                  subtitle: '六维对阵',
                  onTap: () => Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => const ComparePage())),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ToolCard(
                  icon: Icons.settings_input_component,
                  title: '转接环',
                  subtitle: '${data.adapters.length} 方案',
                  onTap: () => Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => const AdapterDirectoryPage())),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const BrandDirectoryPage())),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: p.line),
              ),
              child: Row(
                children: [
                  Icon(Icons.storefront_outlined, size: 20, color: p.accent),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('品牌',
                            style: TextStyle(
                                fontSize: 13.5, fontWeight: FontWeight.w700, color: p.textHi)),
                        const SizedBox(height: 2),
                        Text(
                            '${data.lenses.map((l) => l.brand).toSet().length} 个镜头品牌 · '
                            '${data.cameras.map((c) => c.brand).toSet().length} 个机身品牌',
                            style: TextStyle(fontSize: 10.5, color: p.textLo)),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, size: 18, color: p.textLo),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          if (app.myCameras.isNotEmpty) ...[
            const SectionHeader(title: '我的机身'),
            SizedBox(
              height: 106,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: app.myCameras.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (_, i) {
                  final c = app.myCameras[i];
                  return SizedBox(
                    width: 178,
                    child: LFCard(
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => LensFitListPage(camera: c),
                      )),
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(c.model,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 14, fontWeight: FontWeight.w700, color: p.textHi)),
                          const SizedBox(height: 4),
                          Text('${c.sensorCn} · ${c.mp.toStringAsFixed(0)}MP',
                              style: TextStyle(fontSize: 11.5, color: p.textMid)),
                          const SizedBox(height: 2),
                          Text('看适配镜头', style: TextStyle(fontSize: 11, color: p.accent)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (app.myLenses.isNotEmpty) ...[
            const SectionHeader(title: '我的镜头'),
            SizedBox(
              height: 106,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: app.myLenses.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (_, i) {
                  final l = app.myLenses[i];
                  return SizedBox(
                    width: 178,
                    child: LFCard(
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => CameraFitListPage(lens: l),
                      )),
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(l.model,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 14, fontWeight: FontWeight.w700, color: p.textHi)),
                          const SizedBox(height: 4),
                          Text('${l.specLabel} · ${l.mountLabel}',
                              style: TextStyle(fontSize: 11.5, color: p.textMid)),
                          const SizedBox(height: 2),
                          Text('看适配机身', style: TextStyle(fontSize: 11, color: p.accent)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
          ],
          const SectionHeader(title: '按卡口找'),
          LFCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(
              children: [
                for (final m in _mountsByCount(data))
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => MountLensPage(mountId: m.$4, title: m.$1),
                    )),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(m.$1,
                                    style: TextStyle(
                                        fontSize: 14, fontWeight: FontWeight.w600, color: p.textHi)),
                                const SizedBox(height: 2),
                                Text('${m.$3} 支镜头 · 法兰距 ${m.$2.toStringAsFixed(1)}mm',
                                    style: TextStyle(fontSize: 11.5, color: p.textMid)),
                              ],
                            ),
                          ),
                          Icon(Icons.chevron_right, size: 18, color: p.textLo),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Center(
            child: Text('数据与逻辑来自 Android 版「镜配」v2.00.37',
                style: TextStyle(fontSize: 11, color: p.textLo)),
          ),
        ],
      ),
    );
  }

  List<(String, double, int, String)> _mountsByCount(GearData data) {
    final out = <(String, double, int, String)>[];
    for (final m in data.mounts.values) {
      final count = data.lenses.where((l) => l.mountIds.contains(m.id)).length;
      if (count == 0) continue;
      out.add((m.cn, m.flange, count, m.id));
    }
    out.sort((a, b) => b.$3.compareTo(a.$3));
    return out.take(8).toList();
  }
}

class MountLensPage extends StatelessWidget {
  final String mountId;
  final String title;
  const MountLensPage({super.key, required this.mountId, required this.title});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    final repo = AppScope.of(context).repo;
    final lenses = repo.data.lenses.where((l) => l.mountIds.contains(mountId)).toList()
      ..sort((a, b) => a.model.compareTo(b.model));

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(title: Text('$title 卡口镜头', style: const TextStyle(fontSize: 16))),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        itemCount: lenses.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (_, i) => LFCard(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => LensDetailPage(lens: lenses[i])),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(lenses[i].model,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 14.5, fontWeight: FontWeight.w600, color: p.textHi)),
                    const SizedBox(height: 3),
                    Text('${Meta.brandCn(lenses[i].brand)} · ${lenses[i].specLabel}',
                        style: TextStyle(fontSize: 12, color: p.textMid)),
                  ],
                ),
              ),
              Text(lenses[i].priceLabel, style: TextStyle(fontSize: 12, color: p.accent)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToolCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ToolCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: p.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: p.accent),
            const SizedBox(height: 10),
            Text(title,
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: p.textHi)),
            const SizedBox(height: 2),
            Text(subtitle, style: TextStyle(fontSize: 10.5, color: p.textLo)),
          ],
        ),
      ),
    );
  }
}
