import 'package:flutter_test/flutter_test.dart';
import 'package:lensfit/models.dart';
import 'package:lensfit/repo.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late GearRepository repo;

  setUpAll(() async {
    repo = await GearRepository.load();
  });

  test('机身 / 镜头 id 唯一', () {
    final camIds = repo.data.cameras.map((c) => c.id).toList();
    final lensIds = repo.data.lenses.map((l) => l.id).toList();
    expect(camIds.toSet().length, camIds.length, reason: '存在重复机身 id');
    expect(lensIds.toSet().length, lensIds.length, reason: '存在重复镜头 id');
  });

  test('所有机身卡口都能在卡口表里找到', () {
    final missing = <String>{};
    for (final c in repo.data.cameras) {
      if (!repo.data.mounts.containsKey(c.mount)) missing.add('${c.id} -> ${c.mount}');
    }
    expect(missing, isEmpty, reason: '缺失卡口: $missing');
  });

  test('所有镜头卡口都能在卡口表里找到', () {
    final missing = <String>{};
    for (final l in repo.data.lenses) {
      for (final m in l.mountIds) {
        if (!repo.data.mounts.containsKey(m)) missing.add('${l.id} -> $m');
      }
    }
    expect(missing, isEmpty, reason: '缺失卡口: $missing');
  });

  test('转接环 / 增距镜 / 近摄镜的卡口引用有效', () {
    final mounts = repo.data.mounts.keys.toSet();
    for (final a in repo.data.adapters) {
      expect(mounts.contains(a.from), isTrue, reason: '${a.id} from=${a.from}');
      expect(mounts.contains(a.to), isTrue, reason: '${a.id} to=${a.to}');
    }
    for (final t in repo.data.teles) {
      expect(mounts.contains(t.mount), isTrue, reason: '${t.id} mount=${t.mount}');
    }
    for (final m in repo.data.macros) {
      expect(mounts.contains(m.mount), isTrue, reason: '${m.id} mount=${m.mount}');
    }
  });

  test('镜头焦段与光圈字段合法', () {
    final bad = <String>[];
    for (final l in repo.data.lenses) {
      if (l.focalMin <= 0 || l.focalMax < l.focalMin) bad.add('${l.id} 焦段 ${l.focalMin}-${l.focalMax}');
      if (!l.aperture.startsWith('F') && !l.aperture.startsWith('T')) bad.add('${l.id} 光圈 ${l.aperture}');
      if (l.mountIds.isEmpty) bad.add('${l.id} 无卡口');
    }
    expect(bad, isEmpty, reason: bad.take(10).join('; '));
  });

  test('机身像素与画幅字段合法', () {
    final bad = <String>[];
    for (final c in repo.data.cameras) {
      if (c.mp <= 0) bad.add('${c.id} mp=${c.mp}');
      if (Meta.sensorRank(c.sensor) == 0 && c.sensor != 'ACTION' && c.sensor != 'DRONE') {
        bad.add('${c.id} sensor=${c.sensor}');
      }
    }
    expect(bad, isEmpty, reason: bad.take(10).join('; '));
  });

  test('增距镜兼容列表里的镜头 id 都存在', () {
    final ids = repo.data.lenses.map((l) => l.id).toSet();
    final missing = repo.data.teleOk.where((id) => !ids.contains(id)).toList();
    expect(missing, isEmpty, reason: '不存在的镜头 id: ${missing.take(10)}');
  });

  test('品牌枚举覆盖了所有器材用到的品牌', () {
    final brands = (Meta.enums['Brand'] ?? const {}).keys.toSet();
    final used = <String>{
      ...repo.data.cameras.map((c) => c.brand),
      ...repo.data.lenses.map((l) => l.brand),
    };
    expect(used.difference(brands), isEmpty);
  });
}
