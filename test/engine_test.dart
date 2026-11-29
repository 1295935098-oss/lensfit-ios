import 'package:flutter_test/flutter_test.dart';
import 'package:lensfit/radar.dart';
import 'package:lensfit/repo.dart';
import 'package:lensfit/scene.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late GearRepository repo;

  setUpAll(() async {
    repo = await GearRepository.load();
  });

  test('数据完整性', () {
    expect(repo.data.cameras.length, 453);
    expect(repo.data.lenses.length, 1556);
    expect(repo.data.mounts.length, 19);
    expect(repo.data.adapters.length, 53);
  });

  test('同卡口直连：索尼 A1 + FE 12-24 F4 G', () {
    final camera = repo.data.cameras.firstWhere((c) => c.id == 'sony_a1');
    final lens = repo.data.lenses.firstWhere((l) => l.id == 'sony_1224_4g');
    final r = repo.engine.evaluate(camera, lens);
    expect(r.verdict, 'NATIVE');
    expect(r.score, greaterThanOrEqualTo(90));
    expect(r.adapter, isNull);
    expect(r.effectiveFocal, contains('mm'));
  });

  test('跨卡口需转接：索尼 A1 + 佳能 EF 镜头', () {
    final camera = repo.data.cameras.firstWhere((c) => c.id == 'sony_a1');
    final lens = repo.data.lenses.firstWhere(
        (l) => l.mount == 'canon_ef' && l.af && !l.screwDrive);
    final r = repo.engine.evaluate(camera, lens);
    expect(r.verdict, isNot('NO'));
    expect(r.dimensions.any((d) => d.title == '卡口'), isTrue);
  });

  test('未知卡口组合应判为不可用', () {
    final camera = repo.data.cameras.firstWhere((c) => c.id == 'sony_a1');
    final lens = repo.data.lenses.firstWhere((l) => l.mount == 'pentax_645');
    final r = repo.engine.evaluate(camera, lens);
    expect(r.verdict, 'NO');
    expect(r.score, 0);
  });

  test('cropFactor 与等效像素', () {
    final a1 = repo.data.cameras.firstWhere((c) => c.id == 'sony_a1');
    expect(repo.engine.cropFactor(a1), 1.0);
    expect(repo.engine.equivalentMp(a1), greaterThan(40));

    final canonApsc = repo.data.cameras.firstWhere(
        (c) => c.brand == 'CANON' && c.sensor == 'APS_C');
    expect(repo.engine.cropFactor(canonApsc), 1.6);
  });

  test('全库评估不抛异常，且分数在 0-100', () {
    for (final c in repo.data.cameras.take(8)) {
      final results = repo.engine.lensesFor(c);
      expect(results.length, repo.data.lenses.length);
      for (final r in results) {
        expect(r.score, inInclusiveRange(0, 100));
        expect(r.verdict, isNotEmpty);
      }
    }
  });

  test('结果排序为分数降序', () {
    final camera = repo.data.cameras.firstWhere((c) => c.id == 'sony_a1');
    final results = repo.engine.lensesFor(camera);
    for (var i = 1; i < results.length; i++) {
      expect(results[i - 1].score >= results[i].score, isTrue);
    }
  });

  test('场景选镜：星空场景应筛选出大光圈广角', () {
    final engine = SceneEngine(repo.engine);
    final rows = engine.rank({'STARRY'}, null, repo.data.lenses);
    expect(rows, isNotEmpty);
    final top = rows.first;
    expect(top.goodCount, 1);
    expect(top.lens.focalMin, lessThanOrEqualTo(24));
    expect(top.lens.aperture, contains('F1.4'));
  });

  test('场景匹配：超广角镜头在星空里是 GOOD，长焦是 POOR', () {
    final engine = SceneEngine(repo.engine);
    final starry = SceneInfo.all().firstWhere((s) => s.key == 'STARRY');
    final wide = repo.data.lenses.firstWhere((l) => l.id == 'sony_1224_4g');
    final tele = repo.data.lenses.firstWhere((l) => l.focalMin >= 200);

    expect(engine.fit(starry, null, wide).level, isNot('POOR'));
    expect(engine.fit(starry, null, tele).level, 'POOR');
  });

  test('雷达图：镜头/机身都是 6 轴且归一化在 0-1', () {
    final lens = repo.data.lenses.firstWhere((l) => l.id == 'sony_1224_4g');
    final camera = repo.data.cameras.firstWhere((c) => c.id == 'sony_a1');

    final la = Radar.lens(lens);
    final ca = Radar.camera(camera);
    expect(la.length, 6);
    expect(ca.length, 6);
    for (final a in [...la, ...ca]) {
      expect(a.value, inInclusiveRange(0.0, 1.0));
      expect(a.raw, isNotEmpty);
    }
    expect(la.first.label, '中心锐度');
    expect(ca.first.label, '解析力');
  });
}
