import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'repo.dart';
import 'ui/compare_page.dart';
import 'ui/home.dart';
import 'ui/library.dart';
import 'ui/mygear.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final repo = await GearRepository.load();
  final store = await GearStore.load();
  final state = AppState(repo: repo, store: store);
  runApp(LensFitApp(state: state));
}

class LensFitApp extends StatelessWidget {
  final AppState state;
  const LensFitApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: AnimatedBuilder(
        animation: state,
        builder: (context, _) {
          final palette = state.darkMode ? LF.darkPalette : LF.light;
          return AppTheme(
            palette: palette,
            child: MaterialApp(
              title: '镜配',
              debugShowCheckedModeBanner: false,
              theme: buildTheme(palette),
              // 限制系统字号放大倍数，避免固定高度卡片被撑变形
              builder: (context, child) => MediaQuery.withClampedTextScaling(
                minScaleFactor: 0.9,
                maxScaleFactor: 1.2,
                child: child ?? const SizedBox.shrink(),
              ),
              home: const RootShell(),
            ),
          );
        },
      ),
    );
  }
}

class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;

  static const _pages = [HomePage(), LibraryPage(), ComparePage(), MyGearPage()];

  static const _items = [
    (Icons.home_outlined, Icons.home, '首页'),
    (Icons.grid_view_outlined, Icons.grid_view, '器材库'),
    (Icons.swap_horiz, Icons.swap_horiz, '对比'),
    (Icons.camera_outlined, Icons.camera, '我的器材'),
  ];

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    return Scaffold(
      backgroundColor: p.bg,
      body: IndexedStack(index: _index, children: _pages),
      // 悬浮胶囊导航（对应原版 GlassBottomBar）
      bottomNavigationBar: Container(
        color: p.bg,
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
        child: Container(
          height: 62,
          decoration: BoxDecoration(
            color: p.dark ? const Color(0xF2121216) : p.card,
            borderRadius: BorderRadius.circular(31),
            border: Border.all(color: p.line),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: p.dark ? 0.45 : 0.08),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _index = i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _index == i ? _items[i].$2 : _items[i].$1,
                          size: 21,
                          color: _index == i ? p.accent : p.textLo,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _items[i].$3,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: _index == i ? p.accent : p.textLo,
                            fontWeight: _index == i ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
