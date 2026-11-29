import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

import 'engine.dart';
import 'models.dart';

/// 器材库检索与持久化（对应原 App 的 GearRepo / FavoritesStore / MyGearStore）。
class GearRepository {
  final GearData data;
  final Engine engine;

  GearRepository(this.data) : engine = Engine(data);

  late final Map<String, Camera> _camerasById = {for (final c in data.cameras) c.id: c};
  late final Map<String, Lens> _lensesById = {for (final l in data.lenses) l.id: l};
  late final Map<String, Adapter> _adaptersById = {for (final a in data.adapters) a.id: a};

  static Future<GearRepository> load() async {
    final raw = await rootBundle.loadString('assets/data/gear.json');
    return GearRepository(GearData.fromJsonString(raw));
  }

  Camera? cameraById(String? id) => id == null ? null : _camerasById[id];
  Lens? lensById(String? id) => id == null ? null : _lensesById[id];
  Adapter? adapterById(String? id) => id == null ? null : _adaptersById[id];

  // -------------------------------------------------------------- 检索

  static final RegExp _nonWord = RegExp(r'[^0-9a-z\u4e00-\u9fff]');

  static String normalize(String input) => input.toLowerCase().replaceAll(_nonWord, '');

  static List<String> searchTokens(String query) {
    final parts = query.trim().split(RegExp(r'\s+')).where((e) => e.trim().isNotEmpty);
    final out = <String>[];
    for (final p in parts) {
      out.addAll(expandBrandToken(normalize(p)));
    }
    return out.where((e) => e.isNotEmpty).toList();
  }

  static const List<String> _brandPrefixes = [
    '索尼', 'sony', '尼康', 'nikon', '佳能', 'canon', '富士', 'fuji', 'fujifilm', '松下', 'panasonic',
    'lumix', '哈苏', 'hasselblad', '徕卡', 'leica', '适马', 'sigma', '腾龙', 'tamron', '唯卓仕',
    'viltrox', '老蛙', 'laowa', '七工匠', '7artisans', '铭匠', 'ttartisan', '中一', '中一光学',
    'mitakon', '思锐', 'sirui', '永诺', 'yongnuo', '三阳', '森养', '森阳', 'samyang', '星曜',
    'brightinstar', '深光', 'sgimage', '美科', 'meike', '岩石星', 'astrhori', '图丽', 'tokina',
    '蔡司', 'zeiss', '福伦达', 'voigtlander', '宾得', 'pentax', '理光', 'ricoh', '奥林巴斯',
    'olympus', '奥之心', 'om system', 'omsystem', '美能达', 'minolta', '柯尼卡', '柯美', 'konica',
    '松若', 'songraw', '叙', 'thypoch', '大疆', 'dji', '影石', 'insta360', 'gopro',
  ];

  static List<String> expandBrandToken(String token) {
    for (final p in _brandPrefixes) {
      final np = normalize(p);
      if (np.isEmpty || np.length < 1) continue;
      if (token.length > np.length && token.startsWith(np)) {
        return [np, token.substring(np.length)];
      }
    }
    return [token];
  }

  static List<String> cameraAliases(String model) {
    final a = model.replaceFirst(RegExp(r'^Alpha\s+', caseSensitive: false), 'A');
    final b = a.replaceFirstMapped(
        RegExp(r'\s+(IV|V|VI|III|II|I)$'),
        (m) => ' ${const {'I': '1', 'II': '2', 'III': '3', 'IV': '4', 'V': '5', 'VI': '6'}[m.group(1)]}');
    final c = a == 'A7' ? 'A7M1' : (b != a ? b.replaceFirst(' ', 'M') : a);
    return [a, b, c, b.replaceAll(RegExp(r'\bmark\b', caseSensitive: false), ' ').replaceAll(RegExp(r'\s+'), ' ').trim()];
  }

  String _cameraText(Camera c) => [
        ...cameraAliases(c.model),
        c.model,
        Meta.brandCn(c.brand),
        c.brand,
        c.mountObj.cn,
        c.mountObj.id,
      ].join(' ');

  String _lensText(Lens l) {
    final noMm = l.model.replaceAll(RegExp('mm', caseSensitive: false), '');
    final noF = noMm.replaceAll(RegExp(r'f(?=\d)', caseSensitive: false), '');
    return [
      ...cameraAliases(l.model),
      l.model,
      noMm,
      noF,
      l.searchAliases,
      Meta.brandCn(l.brand),
      l.brand,
      l.mountLabel,
      ...l.mountIds,
    ].join(' ');
  }

  static const Map<String, List<String>> _mountTokens = {
    'nikon_f': ['f', 'f口', 'f卡口', '尼康f', '尼康f口', 'nikonf'],
    'nikon_z': ['z', 'z口', 'z卡口', '尼康z', '尼康z口', 'nikonz'],
    'canon_ef': ['ef', 'ef口', '佳能ef'],
    'canon_ef_m': ['efm', 'efm口', 'efm卡口', '佳能efm'],
    'canon_rf': ['rf', 'rf口', '佳能rf'],
    'sony_e': ['e', 'e口', 'e卡口', 'fe', '索尼e', 'sonye'],
    'sony_a': ['a', 'a口', 'a卡口', '索尼a'],
    'm43': ['m43', 'm43口', 'm4/3', 'm43卡口'],
    'fuji_x': ['x', 'x口', 'x卡口', '富士x'],
    'fuji_g': ['g', 'g口', 'g卡口', '富士g'],
    'l_mount': ['l', 'l口', 'l卡口'],
    'pentax_k': ['k', 'k口', 'k卡口', '宾得k'],
  };

  bool _matchesAll(List<String> tokens, String text, List<String> mountIds) {
    if (tokens.isEmpty) return true;
    final hay = normalize(text);
    for (final t in tokens) {
      for (final entry in _mountTokens.entries) {
        if (entry.value.contains(t)) {
          return mountIds.contains(entry.key);
        }
      }
      if (!hay.contains(t)) return false;
    }
    return true;
  }

  List<Camera> cameras({String query = '', String? brand}) {
    final tokens = searchTokens(query);
    final out = data.cameras.where((c) {
      if (brand != null && c.brand != brand) return false;
      return _matchesAll(tokens, _cameraText(c), [c.mount]);
    }).toList();
    out.sort((a, b) => a.model.compareTo(b.model));
    return out;
  }

  List<Lens> lenses({String query = '', String? brand}) {
    final tokens = searchTokens(query);
    final out = data.lenses.where((l) {
      if (brand != null && l.brand != brand) return false;
      return _matchesAll(tokens, _lensText(l), l.mountIds);
    }).toList();
    out.sort((a, b) => a.model.compareTo(b.model));
    return out;
  }

  List<String> cameraBrands() {
    final counts = <String, int>{};
    for (final c in data.cameras) {
      counts[c.brand] = (counts[c.brand] ?? 0) + 1;
    }
    final list = counts.keys.toList();
    list.sort((a, b) {
      final d = counts[b]!.compareTo(counts[a]!);
      return d != 0 ? d : a.compareTo(b);
    });
    return list;
  }

  List<String> lensBrands() {
    final counts = <String, int>{};
    for (final l in data.lenses) {
      counts[l.brand] = (counts[l.brand] ?? 0) + 1;
    }
    final list = counts.keys.toList();
    list.sort((a, b) {
      final d = counts[b]!.compareTo(counts[a]!);
      return d != 0 ? d : a.compareTo(b);
    });
    return list;
  }
}

/// 收藏 + 我的器材（对应原 App 的 FavoritesStore / MyGearStore）
class GearStore {
  static const _kFavorites = 'lensfit.favorites';
  static const _kCameras = 'lensfit.myg.gear.cameras';
  static const _kLenses = 'lensfit.myg.gear.lenses';
  static const _kAccessories = 'lensfit.myg.gear.accessories';

  final Set<String> favorites;
  final Set<String> myCameras;
  final Set<String> myLenses;
  final Set<String> myAccessories;

  GearStore._(this.favorites, this.myCameras, this.myLenses, this.myAccessories);

  static Future<GearStore> load() async {
    final sp = await SharedPreferences.getInstance();
    Set<String> read(String k) {
      final raw = sp.getString(k);
      if (raw == null || raw.isEmpty) return <String>{};
      try {
        return (jsonDecode(raw) as List).cast<String>().toSet();
      } catch (_) {
        return <String>{};
      }
    }

    return GearStore._(read(_kFavorites), read(_kCameras), read(_kLenses), read(_kAccessories));
  }

  Future<void> _write(String key, Set<String> v) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(key, jsonEncode(v.toList()));
  }

  Future<void> toggleFavorite(String id) async {
    favorites.contains(id) ? favorites.remove(id) : favorites.add(id);
    await _write(_kFavorites, favorites);
  }

  Future<void> toggleMyCamera(String id) async {
    myCameras.contains(id) ? myCameras.remove(id) : myCameras.add(id);
    await _write(_kCameras, myCameras);
  }

  Future<void> toggleMyLens(String id) async {
    myLenses.contains(id) ? myLenses.remove(id) : myLenses.add(id);
    await _write(_kLenses, myLenses);
  }

  Future<void> toggleMyAccessory(String id) async {
    myAccessories.contains(id) ? myAccessories.remove(id) : myAccessories.add(id);
    await _write(_kAccessories, myAccessories);
  }
}
