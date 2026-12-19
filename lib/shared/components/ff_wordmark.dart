import 'package:flutter/material.dart';

import '../design_tokens.dart';
import 'ff_mark_shapes.dart';

/// The three marks of the FitFlex Africa brand kit. Use one at a time: the
/// symbol and the word never share a setting.
enum FFMark {
  /// The sliced F. Worn, held or tapped: app icon, splash, loading, avatars.
  symbol,

  /// FITFLEX, the X struck in lime. Things that are built, and tight bars.
  word,

  /// FITFLEX AFRICA. Where we introduce ourselves: sign in, pass, documents.
  wordAfrica,
}

/// A FitFlex mark drawn as vectors, sharp at every size.
///
/// On dark grounds the body is white and the cut is lime. On light grounds
/// the whole mark is black: lime on white is 1.3:1 and would break the X.
class FFBrandMark extends StatelessWidget {
  const FFBrandMark(
    this.mark, {
    super.key,
    required this.height,
    this.onDark,
    this.color,
  });

  final FFMark mark;
  final double height;

  /// The ground the mark sits on. Null: follows the theme.
  final bool? onDark;

  /// One flat colour (ink on a lime card, white on a photo).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final dark = onDark ?? Theme.of(context).brightness == Brightness.dark;
    final shape = switch (mark) {
      // Below 32px the cuts widen so the F still reads.
      FFMark.symbol when height < 32 => FFMarkShapes.symbolSmall,
      FFMark.symbol => FFMarkShapes.symbol,
      FFMark.word => FFMarkShapes.word,
      FFMark.wordAfrica => FFMarkShapes.wordAfrica,
    };
    final solo = color != null || !dark;
    final box = solo ? shape.soloSize : shape.size;
    return Semantics(
      label: mark == FFMark.wordAfrica ? 'FitFlex Africa' : 'FitFlex',
      image: true,
      child: CustomPaint(
        size: Size(height * box.width / box.height, height),
        painter: _MarkPainter(shape, solo, color ?? FFTokens.ink),
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.shape, this.solo, this.color);

  final FFMarkShape shape;
  final bool solo;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final box = solo ? shape.soloSize : shape.size;
    canvas.scale(size.width / box.width, size.height / box.height);
    final p = Paint()..isAntiAlias = true;
    if (solo) {
      canvas.drawPath(shape.solo, p..color = color);
    } else {
      canvas.drawPath(shape.body, p..color = Colors.white);
      canvas.drawPath(shape.strike, p..color = FFTokens.volt);
    }
  }

  @override
  bool shouldRepaint(_MarkPainter old) =>
      old.shape != shape || old.solo != solo || old.color != color;
}

/// The app bar mark: FITFLEX, alone. Kept under its old name so the shells
/// that use it did not have to change.
class FFLimeWordmark extends StatelessWidget {
  const FFLimeWordmark({super.key, this.size = 18});

  /// Height of the letters.
  final double size;

  @override
  Widget build(BuildContext context) =>
      FFBrandMark(FFMark.word, height: size);
}
