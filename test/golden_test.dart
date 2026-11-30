import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lensfit/app.dart';
import 'package:lensfit/repo.dart';
import 'package:lensfit/ui/about_page.dart';
import 'package:lensfit/ui/adapter_dir.dart';
import 'package:lensfit/ui/brand_dir.dart';
import 'package:lensfit/ui/compare_page.dart';
import 'package:lensfit/ui/detail.dart';
import 'package:lensfit/ui/fit.dart';
import 'package:lensfit/ui/guide_page.dart';
import 'package:lensfit/ui/home.dart';
import 'package:lensfit/ui/library.dart';
import 'package:lensfit/ui/mygear.dart';
import 'package:lensfit/ui/reco_page.dart';
import 'package:lensfit/ui/scene_page.dart';
import 'package:lensfit/ui/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 用系统中文字体渲染，golden 截图才能看到真实文案而不是方块。
Future<void> _loadCjkFont() async {
  final candidates = [
    r'C:\Windows\Fonts\Deng.ttf',
    r'C:\Windows\Fonts\simhei.ttf',
  ];
  for (final path in candidates) {
    final f = File(path);
    if (!f.existsSync()) continue;
    final bytes = await f.readAsBytes();
    final loader = FontLoader('Roboto')
      ..addFont(Future.value(ByteData.view(Uint8List.fromList(bytes).buffer)));
    await loader.load();
    return;
  }
}

Widget _wrap(AppState state, Widget child) {
  final palette = state.darkMode ? LF.darkPalette : LF.light;
  return AppScope(
    state: state,
    child: AppTheme(
      palette: palette,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(palette),
        home: child,
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppState state;

  setUpAll(() async {
    // 预置一点「我的器材」，用来验证选择器的置顶分组与「我的」页
    SharedPreferences.setMockInitialValues({
      'lensfit.myg.gear.cameras': jsonEncode(['sony_a1']),
      'lensfit.myg.gear.lenses': jsonEncode(['fe_2470_28gm2']),
      'lensfit.favorites': jsonEncode(['sony_1224_4g']),
    });
    await _loadCjkFont();
    final repo = await GearRepository.load();
    final store = await GearStore.load();
    state = AppState(repo: repo, store: store);
  });

  Future<void> shot(WidgetTester tester, Widget screen, String name, {Size size = const Size(1170, 2532)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(state, screen));
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
  }

  testWidgets('首页', (tester) async {
    await shot(tester, const HomePage(), 'home');
  });

  testWidgets('器材库', (tester) async {
    await shot(tester, const LibraryPage(), 'library');
  });

  testWidgets('结果页', (tester) async {
    final camera = state.repo.data.cameras.firstWhere((c) => c.id == 'sony_a1');
    final lens = state.repo.data.lenses.firstWhere((l) => l.id == 'sony_1224_4g');
    await shot(tester, MatchPage(camera: camera, lens: lens), 'match');
  });

  testWidgets('镜头详情', (tester) async {
    final lens = state.repo.data.lenses.firstWhere((l) => l.id == 'sony_1224_4g');
    await shot(tester, LensDetailPage(lens: lens), 'lens_detail');
  });

  testWidgets('机身详情', (tester) async {
    final camera = state.repo.data.cameras.firstWhere((c) => c.id == 'sony_a1');
    await shot(tester, CameraDetailPage(camera: camera), 'camera_detail');
  });

  testWidgets('我的', (tester) async {
    await shot(tester, const MyGearPage(), 'mygear');
  });

  testWidgets('场景选镜', (tester) async {
    await shot(tester, const ScenePage(), 'scene');
  });

  testWidgets('对比', (tester) async {
    final a = state.repo.data.lenses.firstWhere((l) => l.id == 'sony_1224_4g');
    final b = state.repo.data.lenses.firstWhere((l) => l.id == 'fe_2470_28gm2');
    await shot(tester, ComparePage(initialA: a, initialB: b), 'compare');
  });

  testWidgets('转接环目录', (tester) async {
    await shot(tester, const AdapterDirectoryPage(), 'adapters');
  });

  testWidgets('品牌', (tester) async {
    await shot(tester, const BrandDirectoryPage(), 'brands');
  });

  testWidgets('指南', (tester) async {
    await shot(tester, const GuidePage(), 'guide');
  });

  testWidgets('关于', (tester) async {
    await shot(tester, const AboutPage(), 'about');
  });

  testWidgets('镜头推荐', (tester) async {
    await shot(tester, const RecoPage(cameraMode: false), 'reco_lens');
  });

  testWidgets('首页（窄屏 320pt）', (tester) async {
    await shot(tester, const HomePage(), 'home_narrow', size: const Size(960, 1707));
  });

  testWidgets('我的器材（窄屏 320pt）', (tester) async {
    await shot(tester, const MyGearPage(), 'mygear_narrow', size: const Size(960, 1707));
  });

  testWidgets('选择器（我的置顶）', (tester) async {
    await shot(tester, const LibraryPage(pickCamera: true), 'picker');
  });

  testWidgets('库筛选面板（镜头）', (tester) async {
    await shot(tester, const LibraryPage(initialTab: 1, initialFilterOpen: true), 'library_filter_lens');
  });

  testWidgets('库筛选面板（机身）', (tester) async {
    await shot(tester, const LibraryPage(initialFilterOpen: true), 'library_filter_camera');
  });
}
