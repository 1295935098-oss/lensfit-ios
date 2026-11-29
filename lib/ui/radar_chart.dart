import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../radar.dart';
import 'theme.dart';

class RadarChart extends StatelessWidget {
  final List<List<RadarAxis>> series;
  final double size;
  final List<Color>? colors;

  const RadarChart({super.key, required this.series, this.size = 300, this.colors});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    final palette = colors ??
        [
          p.accent,
          p.good,
        ];
    final base = Theme.of(context).textTheme.bodySmall ?? const TextStyle();
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RadarPainter(
          series: series,
          colors: palette,
          grid: p.line,
          label: p.textMid,
          subLabel: p.textLo,
          ringFill: p.dark ? p.card2 : Colors.white,
          textDirection: Directionality.of(context),
          labelStyle: base.copyWith(fontSize: 11, color: p.textMid, fontWeight: FontWeight.w600),
          rawStyle: base.copyWith(fontSize: 9.5, color: p.textLo, height: 1.4),
        ),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  final List<List<RadarAxis>> series;
  final List<Color> colors;
  final Color grid;
  final Color label;
  final Color subLabel;
  final Color ringFill;
  final TextDirection textDirection;
  final TextStyle labelStyle;
  final TextStyle rawStyle;

  _RadarPainter({
    required this.series,
    required this.colors,
    required this.grid,
    required this.label,
    required this.subLabel,
    required this.ringFill,
    required this.textDirection,
    required this.labelStyle,
    required this.rawStyle,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (series.isEmpty) return;
    final axes = series.first;
    final n = axes.length;
    if (n < 3) return;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 54;
    final angleStep = 2 * math.pi / n;
    const startAngle = -math.pi / 2;

    Offset point(int i, double r) => Offset(
          center.dx + math.cos(startAngle + angleStep * i) * r,
          center.dy + math.sin(startAngle + angleStep * i) * r,
        );

    // 网格环
    final gridPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = grid;
    for (var ring = 1; ring <= 4; ring++) {
      final path = Path();
      for (var i = 0; i < n; i++) {
        final p = point(i, radius * ring / 4);
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      path.close();
      canvas.drawPath(path, gridPaint);
    }

    // 轴线
    for (var i = 0; i < n; i++) {
      canvas.drawLine(center, point(i, radius), gridPaint);
    }

    // 数据多边形
    for (var s = 0; s < series.length; s++) {
      final data = series[s];
      if (data.length != n) continue;
      final color = colors[s % colors.length];
      final path = Path();
      for (var i = 0; i < n; i++) {
        final v = data[i].value.clamp(0.0, 1.0);
        final p = point(i, radius * v);
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      path.close();
      canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.16));
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = color,
      );
      for (var i = 0; i < n; i++) {
        final v = data[i].value.clamp(0.0, 1.0);
        canvas.drawCircle(point(i, radius * v), 2.6, Paint()..color = color);
      }
    }

    // 标签
    for (var i = 0; i < n; i++) {
      final anchor = point(i, radius + 26);
      final tp = TextPainter(
        textAlign: TextAlign.center,
        textDirection: textDirection,
        text: TextSpan(children: [
          TextSpan(text: axes[i].label, style: labelStyle),
          TextSpan(text: rawText(i), style: rawStyle),
        ]),
      )..layout(maxWidth: 96);
      tp.paint(canvas, anchor - Offset(tp.width / 2, tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant _RadarPainter old) =>
      old.series != series || old.colors != colors;

  /// 多个系列时把同一轴的原始值并列显示，例如「33MP / 任何机身」
  String rawText(int i) {
    final values = series
        .where((s) => s.length == series.first.length)
        .map((s) => s[i].raw)
        .toSet()
        .toList();
    return '\n${values.join(' / ')}';
  }
}
