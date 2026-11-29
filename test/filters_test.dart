import 'package:flutter_test/flutter_test.dart';
import 'package:lensfit/filters.dart';
import 'package:lensfit/repo.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late GearRepository repo;
  setUpAll(() async {
    repo = await GearRepository.load();
  });

  test('镜头类型筛选：定焦 / 变焦 / 手动 互斥', () {
    final all = repo.data.lenses;
    final f = LensFilter()..kind = 'PRIME';
    final primes = all.where(f.matches).toList();
    expect(primes, isNotEmpty);
    expect(primes.every((l) => !l.isZoom), isTrue);

    f.kind = 'ZOOM';
    final zooms = all.where(f.matches).toList();
    expect(zooms, isNotEmpty);
    expect(zooms.every((l) => l.isZoom), isTrue);

    f.kind = 'MANUAL';
    final manuals = all.where(f.matches).toList();
    expect(manuals, isNotEmpty);
    expect(manuals.every((l) => !l.af), isTrue);

    expect(primes.length + zooms.length + manuals.length, greaterThan(all.length));
  });

  test('对焦方式筛选', () {
    final all = repo.data.lenses;
    final f = LensFilter()..focus = 'AF';
    expect(all.where(f.matches).every((l) => l.af), isTrue);
    f.focus = 'MF';
    expect(all.where(f.matches).every((l) => !l.af), isTrue);
  });

  test('焦段筛选按区间重叠判断', () {
    final wide = repo.data.lenses.firstWhere((l) => l.focalMin == 24 && l.focalMax == 70);
    final tele = repo.data.lenses.firstWhere((l) => l.focalMin >= 70 && l.focalMax >= 200);
    final f = LensFilter()..band = 'WIDE'; // 24–37
    expect(f.matches(wide), isTrue);
    expect(f.matches(tele), isFalse);

    f.band = 'SUPER_TELE'; // 200+
    expect(f.matches(tele), isTrue);
    expect(f.matches(wide), isFalse);
  });

  test('卡口筛选支持多卡口镜头', () {
    final l = repo.data.lenses.firstWhere((l) => l.otherMounts.isNotEmpty);
    final f = LensFilter()..mounts.add(l.mount);
    expect(f.matches(l), isTrue);
    final f2 = LensFilter()..mounts.add(l.otherMounts.first);
    expect(f2.matches(l), isTrue);
  });

  test('机身形态判定', () {
    final canonDslr = repo.data.cameras.firstWhere((c) => c.mount == 'canon_ef');
    expect(bodyKindOf(canonDslr), 'DSLR');
    final sonyMirrorless = repo.data.cameras.firstWhere((c) => c.mount == 'sony_e');
    expect(bodyKindOf(sonyMirrorless), 'MIRRORLESS');
    final drone = repo.data.cameras.firstWhere((c) => c.sensor == 'DRONE');
    expect(bodyKindOf(drone), 'DRONE');
    final action = repo.data.cameras.firstWhere((c) => c.mount == 'fixed');
    expect(bodyKindOf(action), 'ACTION');
  });

  test('价格带与像素带边界', () {
    expect(priceBandOf(3000), 'LOW');
    expect(priceBandOf(5000), 'LOW');
    expect(priceBandOf(5001), 'MID');
    expect(priceBandOf(20000), 'HIGH');
    expect(priceBandOf(20001), 'ULTRA');

    expect(pixelBandOf(12), 'LOW');
    expect(pixelBandOf(20), 'LOW');
    expect(pixelBandOf(24), 'MID');
    expect(pixelBandOf(33), 'HIGH');
    expect(pixelBandOf(61), 'ULTRA');
  });

  test('机身筛选组合生效', () {
    final f = CameraFilter()
      ..prices.add('ULTRA')
      ..sensors.add('FULL');
    final list = repo.data.cameras.where(f.matches).toList();
    expect(list, isNotEmpty);
    expect(list.every((c) => c.sensor == 'FULL' && c.priceRef > 20000), isTrue);
    expect(f.isActive, isTrue);
    expect(f.summary, isNotEmpty);
    f.reset();
    expect(f.isActive, isFalse);
  });
}
