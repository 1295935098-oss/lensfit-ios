import 'package:flutter/material.dart';

import '../app.dart';
import '../models.dart';
import 'about_page.dart';
import 'detail.dart';
import 'guide_page.dart';
import 'theme.dart';
import 'widgets.dart';

class MyGearPage extends StatefulWidget {
  const MyGearPage({super.key});

  @override
  State<MyGearPage> createState() => _MyGearPageState();
}

class _MyGearPageState extends State<MyGearPage> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    final app = AppScope.of(context);

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: const Text('我的器材', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            tooltip: '适配避坑指南',
            icon: Icon(Icons.menu_book_outlined, size: 20, color: p.textMid),
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const GuidePage())),
          ),
          IconButton(
            tooltip: '关于',
            icon: Icon(Icons.info_outline, size: 20, color: p.textMid),
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const AboutPage())),
          ),
          const SizedBox(width: 4),
        ],
        bottom: TabBar(
          controller: _tabs,
          labelColor: p.accentDeep,
          unselectedLabelColor: p.textMid,
          indicatorColor: p.accent,
          indicatorSize: TabBarIndicatorSize.label,
          tabs: [
            Tab(text: '机身 ${app.myCameras.length}'),
            Tab(text: '镜头 ${app.myLenses.length}'),
            Tab(text: '收藏 ${app.favoriteLenses.length}'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _list(
            context,
            children: [
              for (final c in app.myCameras)
                LFCard(
                  onTap: () => Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => CameraDetailPage(camera: c))),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(c.model,
                                style: TextStyle(
                                    fontSize: 14.5, fontWeight: FontWeight.w600, color: p.textHi)),
                            const SizedBox(height: 3),
                            Text('${Meta.brandCn(c.brand)} · ${c.sensorCn} · ${c.mountObj.cn}',
                                style: TextStyle(fontSize: 12, color: p.textMid)),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.remove_circle_outline, size: 18, color: p.textLo),
                        onPressed: () => app.toggleMyCamera(c.id),
                      ),
                    ],
                  ),
                ),
            ],
            empty: '还没有添加机身\n在机身详情页点右上角「+」',
          ),
          _list(
            context,
            children: [
              for (final l in app.myLenses)
                LFCard(
                  onTap: () => Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => LensDetailPage(lens: l))),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l.model,
                                style: TextStyle(
                                    fontSize: 14.5, fontWeight: FontWeight.w600, color: p.textHi)),
                            const SizedBox(height: 3),
                            Text('${l.specLabel} · ${l.mountLabel}',
                                style: TextStyle(fontSize: 12, color: p.textMid)),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.remove_circle_outline, size: 18, color: p.textLo),
                        onPressed: () => app.toggleMyLens(l.id),
                      ),
                    ],
                  ),
                ),
            ],
            empty: '还没有添加镜头\n在镜头详情页点右上角「+」',
          ),
          _list(
            context,
            children: [
              for (final l in app.favoriteLenses)
                LFCard(
                  onTap: () => Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => LensDetailPage(lens: l))),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l.model,
                                style: TextStyle(
                                    fontSize: 14.5, fontWeight: FontWeight.w600, color: p.textHi)),
                            const SizedBox(height: 3),
                            Text('${Meta.brandCn(l.brand)} · ${l.specLabel}',
                                style: TextStyle(fontSize: 12, color: p.textMid)),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.favorite, size: 18, color: p.bad),
                        onPressed: () => app.toggleFavorite(l.id),
                      ),
                    ],
                  ),
                ),
            ],
            empty: '还没有收藏镜头\n在镜头详情页点右上角红心',
          ),
        ],
      ),
    );
  }

  Widget _list(BuildContext context,
      {required List<Widget> children, required String empty}) {
    if (children.isEmpty) return EmptyHint(empty);
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      itemCount: children.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) => children[i],
    );
  }
}
