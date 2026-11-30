import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lensfit/app.dart';
import 'package:lensfit/main.dart';
import 'package:lensfit/repo.dart';
import 'package:lensfit/ui/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppState state;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({
      'lensfit.myg.gear.cameras': '["sony_a1"]',
      'lensfit.myg.gear.lenses': '["sony_1224_4g","fe_2470_28gm2"]',
      'lensfit.myg.gear.accessories': '["megadap_etz21pro"]',
      'lensfit.favorites': '["sony_1224_4g"]',
    });
    final repo = await GearRepository.load();
    final store = await GearStore.load();
    state = AppState(repo: repo, store: store);
  });

  testWidgets('我的器材：摘要计数、分类页签、批量对比', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(LensFitApp(state: state));
    await tester.pump(const Duration(milliseconds: 200));

    // 进入「我的器材」
    await tester.tap(find.descendant(
        of: find.byType(NavigationBar), matching: find.text('我的器材')));
    await tester.pump(const Duration(milliseconds: 200));

    // 摘要卡与计数
    expect(find.text('我的设备清单'), findsOneWidget);
    expect(find.text('机身 1'), findsWidgets);
    expect(find.text('镜头 2'), findsWidgets);
    expect(find.text('配件 1'), findsWidgets);

    // 页签可横向滚动，先把「镜头」滚进可视区
    await tester.drag(find.byType(TabBar), const Offset(-260, 0));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.widgetWithText(Tab, '镜头 2'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('FE 24-70mm F2.8 GM II'), findsOneWidget);

    // 管理 → 勾选两支镜头
    await tester.tap(find.text('管理'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('FE 24-70mm F2.8 GM II'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('FE 12-24mm F4 G'));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('已选 2'), findsOneWidget);

    // 开始对比
    await tester.tap(find.widgetWithText(GradientButton, '对比'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('开始对比'), findsNothing);
    // 对比页出现（雷达图 + 规格表）
    expect(find.text('对比'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
