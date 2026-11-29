import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lensfit/app.dart';
import 'package:lensfit/main.dart';
import 'package:lensfit/repo.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppState state;

  // 资源加载必须在 setUpAll 里做：testWidgets 的假异步环境会卡住 rootBundle。
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    final repo = await GearRepository.load();
    final store = await GearStore.load();
    state = AppState(repo: repo, store: store);
  });

  testWidgets('App 启动渲染首页', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(LensFitApp(state: state));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byType(RootShell), findsOneWidget);
    expect(find.text('镜配'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
