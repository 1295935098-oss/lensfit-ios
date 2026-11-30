import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lensfit/app.dart';
import 'package:lensfit/main.dart';
import 'package:lensfit/repo.dart';
import 'package:lensfit/ui/compare_page.dart';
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

  testWidgets('我的器材：摘要、分类 chip、批量对比', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(LensFitApp(state: state));
    await tester.pump(const Duration(milliseconds: 200));

    // 切到「我的器材」
    await tester.tap(find.text('我的器材'));
    await tester.pump(const Duration(milliseconds: 250));

    // 摘要卡
    expect(find.text('我的设备清单'), findsOneWidget);
    expect(find.textContaining('机身 ×1'), findsOneWidget);
    expect(find.textContaining('镜头 ×2'), findsOneWidget);
    expect(find.textContaining('配件 ×1'), findsOneWidget);

    // 点摘要里的「镜头 ×2」切到镜头分类（同时也是摘要可点击的验证）
    await tester.tap(find.textContaining('镜头 ×2'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('FE 24-70mm F2.8 GM II'), findsOneWidget);

    // 管理 → 勾两件
    await tester.tap(find.text('管理'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('FE 24-70mm F2.8 GM II'));
    await tester.pump(const Duration(milliseconds: 120));
    await tester.tap(find.text('FE 12-24mm F4 G'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('已选 2 项'), findsOneWidget);

    // 批量对比 → 对比页
    await tester.tap(find.text('批量对比'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(ComparePage), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(tester.takeException(), isNull);
  });
}
