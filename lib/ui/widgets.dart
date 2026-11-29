import 'package:flutter/material.dart';

import '../models.dart';
import 'theme.dart';

class LFCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final VoidCallback? onTap;
  final double radius;

  const LFCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.onTap,
    this.radius = 20,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? p.card,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: p.line),
      ),
      child: child,
    );
    if (onTap == null) return content;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: content,
    );
  }
}

class GradientButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool expand;

  const GradientButton({super.key, required this.label, this.icon, this.onTap, this.expand = true});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    final enabled = onTap != null;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: expand ? double.infinity : null,
          padding: EdgeInsets.symmetric(horizontal: expand ? 20 : 18, vertical: 15),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [p.buttonStart, p.buttonEnd]),
            borderRadius: BorderRadius.circular(999),
            boxShadow: [
              BoxShadow(
                color: p.accent.withValues(alpha: 0.28),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: p.buttonText),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: TextStyle(color: p.buttonText, fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? trailing;
  final VoidCallback? onTap;

  const SectionHeader({super.key, required this.title, this.trailing, this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 8, 2, 10),
      child: Row(
        children: [
          Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: p.textHi)),
          const Spacer(),
          if (trailing != null)
            GestureDetector(
              onTap: onTap,
              child: Text(trailing!, style: TextStyle(fontSize: 13, color: p.accent)),
            ),
        ],
      ),
    );
  }
}

class Pill extends StatelessWidget {
  final String text;
  final Color color;
  final Color? bg;
  final double size;

  const Pill(this.text, {super.key, required this.color, this.bg, this.size = 12});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg ?? color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(text, style: TextStyle(fontSize: size, color: color, fontWeight: FontWeight.w600)),
    );
  }
}

class ScoreBadge extends StatelessWidget {
  final int score;
  final String verdict;
  final double size;

  const ScoreBadge({super.key, required this.score, required this.verdict, this.size = 64});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    final color = switch (verdict) {
      'NATIVE' || 'GOOD' => p.good,
      'COMPROMISE' => p.warn,
      _ => p.bad,
    };
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: score / 100,
              strokeWidth: 6,
              backgroundColor: p.line,
              valueColor: AlwaysStoppedAnimation(color),
              strokeCap: StrokeCap.round,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('$score',
                  style: TextStyle(fontSize: size * 0.34, fontWeight: FontWeight.w800, color: p.textHi, height: 1)),
              Text('分', style: TextStyle(fontSize: size * 0.17, color: p.textMid)),
            ],
          ),
        ],
      ),
    );
  }
}

class DimRow extends StatelessWidget {
  final Dimension d;
  const DimRow(this.d, {super.key});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    final c = p.tone(d.tone);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 6),
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: c, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 64,
            child: Text(d.title, style: TextStyle(fontSize: 13, color: p.textMid)),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(d.value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c)),
                if (d.detail.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(d.detail, style: TextStyle(fontSize: 12.5, height: 1.45, color: p.textMid)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SpecLine extends StatelessWidget {
  final String label;
  final String value;
  const SpecLine({super.key, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    if (value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 76,
            child: Text(label, style: TextStyle(fontSize: 13, color: p.textLo)),
          ),
          Expanded(
            child: Text(value, style: TextStyle(fontSize: 13.5, height: 1.5, color: p.textHi)),
          ),
        ],
      ),
    );
  }
}

class BrandRow extends StatelessWidget {
  final List<String> brands;
  final String? selected;
  final ValueChanged<String?> onSelect;

  const BrandRow({super.key, required this.brands, required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    return SizedBox(
      height: 34,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _chip(context, p, '全部', selected == null, () => onSelect(null)),
          for (final b in brands) _chip(context, p, Meta.brandCn(b), selected == b, () => onSelect(b)),
        ],
      ),
    );
  }

  Widget _chip(BuildContext context, LF p, String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: active ? p.accentSoft : p.card,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? p.accent : p.line),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: active ? p.accentDeep : p.textMid,
            fontWeight: active ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

class EmptyHint extends StatelessWidget {
  final String text;
  const EmptyHint(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Center(
        child: Text(text, style: TextStyle(fontSize: 13, color: p.textLo)),
      ),
    );
  }
}
