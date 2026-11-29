import 'package:flutter/material.dart';

import 'theme.dart';
import 'widgets.dart';

class _Section {
  final String title;
  final String lead;
  final List<String> items;
  final List<String>? mono;
  final String? conclusion;

  const _Section(this.title, this.lead, this.items,
      {this.mono, this.conclusion});
}

const List<_Section> _sections = [
  _Section(
    '卡口与法兰距',
    '转接环的长度由两边法兰距差决定，短法兰距机身最容易接长法兰距镜头。',
    [],
    mono: [
      '单反：佳能 EF 44.0mm、尼康 F 46.5mm、索尼 A 44.5mm、宾得 K 45.46mm。',
      '微单：索尼 E 18.0mm、尼康 Z 16.0mm、佳能 RF 20.0mm、富士 X 17.7mm。',
    ],
    conclusion: '同卡口直接装；跨卡口必须有对应转接环，不能只看镜头能不能拧上去。',
  ),
  _Section(
    '电子触点决定功能',
    '转接环不只是一段金属筒。有触点才能传光圈、EXIF 和防抖；没有触点就只能手动。',
    [
      '全功能：自动对焦、电子光圈、EXIF、镜头防抖基本保留，例如 EF-EOS R、FTZ II、MC-11 的部分组合。',
      '有限自动：通常只保证单次 AF，连续追焦和视频对焦会降速，例如 Techart TZE-02、LA-EA3。',
      '纯手动：不能自动对焦，G 型镜头还没有光圈环，例如 K&F F→E 手动环。',
    ],
  ),
  _Section(
    '单反镜头转微单的坑',
    '最容易忽略的是机身马达和螺丝刀镜头。镜头有 AF 标，不代表转接后一定能自动对焦。',
    [
      '尼康 AF / AF-D 靠机身螺丝刀驱动；FTZ / FTZ II 没有螺丝刀，Z 机身上只能手动对焦。',
      '索尼 A 口螺丝刀镜头要 LA-EA4 或 LA-EA5 才能自动对焦，LA-EA3 只支持 SSM / SAM。',
      '佳能 EF 镜头转 RF 用原厂 EF-EOS R 最稳；EF-S 镜头不要装全画幅机身。',
      '宾得 K 口螺丝刀镜头转微单目前没有自动对焦环，基本按手动镜头使用。',
    ],
  ),
  _Section(
    '画幅、增距镜与减焦环',
    '画幅不匹配时，要么成像圈不够，要么视角被裁切。增距镜和减焦环还各有兼容清单。',
    [
      'APS-C 镜头装全画幅机身：成像圈不足，通常只能开裁切模式，严重时会打反光板。',
      '全画幅镜头装 APS-C 机身：可以正常用，但视角等效变窄，等于全程裁切。',
      '增距镜只适配官方列出的镜头，不是任意镜头都能加；叠加使用更容易失去自动对焦。',
      '0.71× 减焦增光环主要给 APS-C / Super35 机身用，全画幅机身会自动切 APS-C。',
    ],
  ),
  _Section(
    '买前自查清单',
    '用这五步排除大多数翻车情况，再用「查适配」核对具体机身和镜头组合。',
    [
      '机身和镜头的物理卡口是否一致，或有没有对应转接环。',
      '镜头像场能不能盖住机身画幅，尤其是 EF-S、DX、DA 镜头。',
      '自动对焦依赖镜头马达还是机身马达，转接环有没有对应驱动。',
      '需不需要电子光圈、EXIF、镜头防抖和视频追焦。',
      '增距镜、减焦环和转接环是否允许多级串联。',
    ],
  ),
];

class GuidePage extends StatelessWidget {
  const GuidePage({super.key});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: const Text('适配避坑指南', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [p.accentSoft, p.card],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: p.line),
            ),
            child: Text(
              '先看卡口，再看画幅，最后看电子触点和马达。顺序错了，很容易买回来才发现不能自动对焦。',
              style: TextStyle(fontSize: 13.5, height: 1.7, color: p.textHi),
            ),
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < _sections.length; i++) ...[
            _SectionCard(index: i + 1, section: _sections[i]),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 6),
          Center(
            child: Text('内容来自 Android 版「镜配」的适配避坑指南',
                style: TextStyle(fontSize: 11, color: p.textLo)),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final int index;
  final _Section section;

  const _SectionCard({required this.index, required this.section});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    return LFCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: p.accentSoft, shape: BoxShape.circle),
                child: Text('$index',
                    style: TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w700, color: p.accentDeep)),
              ),
              const SizedBox(width: 8),
              Text(section.title,
                  style: TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700, color: p.textHi)),
            ],
          ),
          const SizedBox(height: 10),
          Text(section.lead,
              style: TextStyle(fontSize: 13, height: 1.7, color: p.textMid)),
          if (section.mono != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: p.card2,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final m in section.mono!)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text(m,
                          style: TextStyle(fontSize: 12, height: 1.6, color: p.textMid)),
                    ),
                ],
              ),
            ),
          ],
          if (section.items.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final item in section.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 7),
                      child: Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(item,
                          style: TextStyle(fontSize: 12.5, height: 1.65, color: p.textMid)),
                    ),
                  ],
                ),
              ),
          ],
          if (section.conclusion != null) ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: p.accentSoft.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(section.conclusion!,
                  style: TextStyle(fontSize: 12.5, height: 1.6, color: p.accentDeep)),
            ),
          ],
        ],
      ),
    );
  }
}
