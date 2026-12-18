import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// 雷达图数据项
class RadarEntry {
  final String label;
  final double value; // 0-10

  const RadarEntry({required this.label, required this.value});
}

/// 手写雷达图（无第三方依赖）
class RadarChart extends StatelessWidget {
  final List<RadarEntry> entries;
  final double maxValue;
  final double size;

  const RadarChart({
    super.key,
    required this.entries,
    this.maxValue = 10,
    this.size = 260,
  });

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RadarPainter(entries: entries, maxValue: maxValue),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  final List<RadarEntry> entries;
  final double maxValue;

  _RadarPainter({required this.entries, required this.maxValue});

  @override
  void paint(Canvas canvas, Size size) {
    final n = entries.length;
    if (n < 3) return;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) / 2 - 26;

    final angleStep = 2 * pi / n;
    Offset pointAt(int i, double r) => Offset(
          center.dx + r * cos(-pi / 2 + angleStep * i),
          center.dy + r * sin(-pi / 2 + angleStep * i),
        );

    // 网格（3 层 + 外圈）
    final gridPaint = Paint()
      ..color = AppColors.divider
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var level = 1; level <= 3; level++) {
      final r = radius * level / 3;
      final path = Path();
      for (var i = 0; i < n; i++) {
        final p = pointAt(i, r);
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      path.close();
      canvas.drawPath(path, gridPaint);
    }

    // 对角连线
    final spokePaint = Paint()
      ..color = AppColors.divider
      ..strokeWidth = 1;
    for (var i = 0; i < n; i++) {
      final p = pointAt(i, radius);
      canvas.drawLine(center, p, spokePaint);
    }

    // 数据多边形
    final dataPath = Path();
    for (var i = 0; i < n; i++) {
      final value = entries[i].value.clamp(0, maxValue).toDouble();
      final r = radius * value / maxValue;
      final p = pointAt(i, r);
      if (i == 0) {
        dataPath.moveTo(p.dx, p.dy);
      } else {
        dataPath.lineTo(p.dx, p.dy);
      }
    }
    dataPath.close();
    canvas.drawPath(
      dataPath,
      Paint()
        ..color = AppColors.primary.withValues(alpha: 0.25)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      dataPath,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // 顶点圆点
    final dotPaint = Paint()..color = AppColors.primary;
    for (var i = 0; i < n; i++) {
      final value = entries[i].value.clamp(0, maxValue).toDouble();
      final r = radius * value / maxValue;
      final p = pointAt(i, r);
      canvas.drawCircle(p, 3, dotPaint);
    }

    // 标签
    final textPainter = TextPainter(
      textDirection: TextDirection.ltr,
    );
    for (var i = 0; i < n; i++) {
      final label = entries[i].label;
      textPainter.text = TextSpan(
        text: label,
        style: TextStyle(
          fontSize: AppTextStyle.sizeXs,
          color: AppColors.textMain,
          fontWeight: FontWeight.w500,
        ),
      );
      textPainter.layout();
      final p = pointAt(i, radius + 16);
      var dx = p.dx - textPainter.width / 2;
      var dy = p.dy - textPainter.height / 2;
      // 边缘裁剪保护
      dx = dx.clamp(0, size.width - textPainter.width);
      dy = dy.clamp(0, size.height - textPainter.height);
      textPainter.paint(canvas, Offset(dx, dy));
    }
  }

  @override
  bool shouldRepaint(covariant _RadarPainter oldDelegate) {
    return oldDelegate.entries != entries || oldDelegate.maxValue != maxValue;
  }
}
