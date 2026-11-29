import 'package:flutter/material.dart';

import '../app.dart';
import '../models.dart';
import 'library.dart';
import 'theme.dart';
import 'widgets.dart';

class BrandDirectoryPage extends StatefulWidget {
  const BrandDirectoryPage({super.key});

  @override
  State<BrandDirectoryPage> createState() => _BrandDirectoryPageState();
}

class _BrandDirectoryPageState extends State<BrandDirectoryPage> {
  bool _cameraMode = true;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    final repo = AppScope.of(context).repo;
    final brands = _cameraMode ? repo.cameraBrands() : repo.lensBrands();

    final counts = <String, int>{};
    for (final c in repo.data.cameras) {
      counts[c.brand] = (counts[c.brand] ?? 0) + 1;
    }
    final lensCounts = <String, int>{};
    for (final l in repo.data.lenses) {
      lensCounts[l.brand] = (lensCounts[l.brand] ?? 0) + 1;
    }
    final active = _cameraMode ? counts : lensCounts;

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: const Text('品牌', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      ),
      body: Column(
        children: [
          Row(
            children: [
              const SizedBox(width: 16),
              _modeChip(p, '机身品牌', _cameraMode, () => setState(() => _cameraMode = true)),
              const SizedBox(width: 8),
              _modeChip(p, '镜头品牌', !_cameraMode, () => setState(() => _cameraMode = false)),
            ],
          ),
          const SizedBox(height: 6),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
              itemCount: brands.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final b = brands[i];
                return LFCard(
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => LibraryPage(initialTab: _cameraMode ? 0 : 1, initialBrand: b),
                  )),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: p.accentSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          Meta.brandCn(b).characters.first,
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700, color: p.accentDeep),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(Meta.brandCn(b),
                                style: TextStyle(
                                    fontSize: 14.5, fontWeight: FontWeight.w600, color: p.textHi)),
                            const SizedBox(height: 2),
                            Text(b,
                                style: TextStyle(fontSize: 11, color: p.textLo)),
                          ],
                        ),
                      ),
                      Text('${active[b] ?? 0}',
                          style: TextStyle(fontSize: 13, color: p.textMid)),
                      const SizedBox(width: 6),
                      Icon(Icons.chevron_right, size: 18, color: p.textLo),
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

  Widget _modeChip(LF p, String label, bool active, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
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
}
