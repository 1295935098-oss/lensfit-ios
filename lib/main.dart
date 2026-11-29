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

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: p.line)),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          height: 64,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          backgroundColor: p.card,
          indicatorColor: p.accentSoft,
          destinations: const [
            NavigationDestination(
                icon: Icon(Icons.home_outlined, size: 22),
                selectedIcon: Icon(Icons.home, size: 22),
                label: '首页'),
            NavigationDestination(
                icon: Icon(Icons.grid_view_outlined, size: 22),
                selectedIcon: Icon(Icons.grid_view, size: 22),
                label: '器材库'),
            NavigationDestination(
                icon: Icon(Icons.compare_arrows, size: 22),
                selectedIcon: Icon(Icons.compare_arrows, size: 22),
                label: '对比'),
            NavigationDestination(
                icon: Icon(Icons.camera_outlined, size: 22),
                selectedIcon: Icon(Icons.camera, size: 22),
                label: '我的器材'),
          ],
        ),
      ),
    );
  }
}
