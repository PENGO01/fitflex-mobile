import 'package:flutter/material.dart';

import '../design_tokens.dart';
import 'ff_mark_shapes.dart';

/// "A pass is a row of cuts": one small F for every visit on the pass.
///
/// Used visits are solid, the ones still to use are faint. Read as one
/// sentence by the screen that shows it, so it is hidden from screen readers.
class FFVisitCuts extends StatelessWidget {
  const FFVisitCuts({
    super.key,
    required this.total,
    required this.used,
    this.size = 14,
    this.gap = 5,
    this.color = FFTokens.ink,
    this.faint = 0.22,
  });

  final int total;
  final int used;
  final double size;
  final double gap;
  final Color color;
  final double faint;

  /// More than this many marks stop being countable; show a number instead.
  static const int maxMarks = 31;

  @override
  Widget build(BuildContext context) {
    if (total <= 0 || total > maxMarks) return const SizedBox.shrink();
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, c) {
          final step = size + gap;
          final fit = c.maxWidth.isFinite
              ? ((c.maxWidth + gap) / step).floor().clamp(1, total)
              : total;
          // Even rows: 18 visits read as 9 + 9, not 16 + 2.
          final rows = (total / fit).ceil();
          final perRow = (total / rows).ceil();
          // Spread each row over the width, up to a step of twice the mark.
          final wide = c.maxWidth.isFinite && perRow > 1
              ? ((c.maxWidth - size) / (perRow - 1)).clamp(step, size * 1.75)
              : step;
          return CustomPaint(
            size: Size(
              (perRow - 1) * wide + size,
              rows * step - gap,
            ),
            painter: _CutsPainter(
              total: total,
              used: used.clamp(0, total),
              perRow: perRow,
              size: size,
              step: wide.toDouble(),
              rowStep: step,
              color: color,
              faint: faint,
            ),
          );
        },
      ),
    );
  }
}

class _CutsPainter extends CustomPainter {
  const _CutsPainter({
    required this.total,
    required this.used,
    required this.perRow,
    required this.size,
    required this.step,
    required this.rowStep,
    required this.color,
    required this.faint,
  });

  final int total;
  final int used;
  final int perRow;
  final double size;
  final double step;
  final double rowStep;
  final Color color;
  final double faint;

  @override
  void paint(Canvas canvas, Size _) {
    final shape = FFMarkShapes.symbolSmall;
    final k = size / shape.soloSize.height;
    for (var i = 0; i < total; i++) {
      canvas.save();
      canvas.translate((i % perRow) * step, (i ~/ perRow) * rowStep);
      canvas.scale(k);
      canvas.drawPath(
        shape.solo,
        Paint()
          ..isAntiAlias = true
          ..color = i < used ? color : color.withValues(alpha: faint),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_CutsPainter o) =>
      o.total != total ||
      o.used != used ||
      o.perRow != perRow ||
      o.size != size ||
      o.step != step ||
      o.color != color ||
      o.faint != faint;
}
