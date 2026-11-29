import 'package:flutter/material.dart';

import '../app.dart';
import '../models.dart';
import 'theme.dart';
import 'widgets.dart';

class AdapterDirectoryPage extends StatefulWidget {
  const AdapterDirectoryPage({super.key});

  @override
  State<AdapterDirectoryPage> createState() => _AdapterDirectoryPageState();
}

class _AdapterDirectoryPageState extends State<AdapterDirectoryPage> {
  String? _from;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    final app = AppScope.of(context);
    final all = app.data.adapters;

    final mounts = all.map((a) => a.from).toSet().toList()
      ..sort((a, b) => (Meta.mounts[a]?.cn ?? a).compareTo(Meta.mounts[b]?.cn ?? b));

    final list = (_from == null ? all : all.where((a) => a.from == _from).toList())
      ..sort((a, b) {
        final r = a.from.compareTo(b.from);
        return r != 0 ? r : a.to.compareTo(b.to);
      });

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: const Text('转接环目录', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 34,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
              children: [
                _chip(p, '全部', _from == null, () => setState(() => _from = null)),
                for (final m in mounts)
                  _chip(p, '${Meta.mounts[m]?.cn ?? m} 口', _from == m,
                      () => setState(() => _from = m)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('${list.length} 个转接方案',
                  style: TextStyle(fontSize: 12.5, color: p.textLo)),
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final a = list[i];
                return LFCard(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(a.model,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: p.textHi)),
                          ),
                          Pill(
                            Meta.cn('AfLevel', a.af),
                            color: a.af == 'FULL' ? p.good : (a.af == 'LIMITED' ? p.warn : p.bad),
                            size: 11,
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(a.route, style: TextStyle(fontSize: 12, color: p.textMid)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (a.aperture) _tag(p, '光圈联动') else _tag(p, '无光圈联动', bad: true),
                          if (a.exif) _tag(p, 'EXIF') else _tag(p, '无 EXIF', bad: true),
                          if (a.stabilizer) _tag(p, '防抖联动'),
                          if (a.screwDrive) _tag(p, '螺丝刀马达'),
                          if (a.focalReducer) _tag(p, '0.71x 减焦'),
                        ],
                      ),
                      if (a.note.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(a.note,
                            style: TextStyle(fontSize: 12, height: 1.5, color: p.textMid)),
                      ],
                      const SizedBox(height: 6),
                      Text('参考价 ¥${a.priceRef}', style: TextStyle(fontSize: 12, color: p.accent)),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(LF p, String label, bool active, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: active ? p.accentSoft : p.card,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: active ? p.accent : p.line),
          ),
          child: Text(label,
              style: TextStyle(
                  fontSize: 13,
                  color: active ? p.accentDeep : p.textMid,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400)),
        ),
      );

  Widget _tag(LF p, String text, {bool bad = false}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: bad ? p.bad.withValues(alpha: 0.1) : p.card2,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(text,
            style: TextStyle(fontSize: 11, color: bad ? p.bad : p.textMid)),
      );
}
