import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support.dart';


double _contrast(Color a, Color b) {
  final double x = a.computeLuminance() + 0.05, y = b.computeLuminance() + 0.05;
  return x > y ? x / y : y / x;
}

/// Every piece of text whose colour is too close to what is behind it. What is
/// behind it is the colour most of its box is painted in.
Future<List<String>> weakText(WidgetTester t) async {
  final List<String> weak = [];
  final view = t.binding.renderViews.first;
  final layer = view.debugLayer! as OffsetLayer;
  final Size size = view.size;
  await t.runAsync(() async {
    final image = await layer.toImage(Offset.zero & size);
    final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    void visit(RenderObject o) {
      if (o is RenderParagraph && o.hasSize && o.text.toPlainText().trim().isNotEmpty) {
        final Rect box = MatrixUtils.transformRect(o.getTransformTo(null), Offset.zero & o.size).intersect(Offset.zero & size);
        final Map<int, int> seen = {};
        for (int y = box.top.ceil(); y < box.bottom.floor(); y++) {
          for (int x = box.left.ceil(); x < box.right.floor(); x++) {
            final int rgba = data.getUint32((y * image.width + x) * 4);
            seen[rgba] = (seen[rgba] ?? 0) + 1;
          }
        }
        // The letters' own colour is not what is behind them.
        final int all = seen.values.fold(0, (a, b) => a + b);
        o.text.visitChildren((span) {
          final int? own = span.style?.color?.toARGB32();
          if (own != null) seen.removeWhere((rgba, n) => rgba >> 8 == own & 0xFFFFFF && n < all * 0.6);
          return true;
        });
        if (seen.isNotEmpty) {
          final int most = seen.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
          final behind = Color(0xFF000000 | (most >> 8));
          o.text.visitChildren((span) {
            final color = span.style?.color;
            if (span is TextSpan && color != null && (span.text ?? '').trim().isNotEmpty) {
              final double r = _contrast(Color.alphaBlend(color, behind), behind);
              final double size = span.style?.fontSize ?? 14;
              if (r < (size >= 24 ? 3 : 4.5)) weak.add('"${span.text}" ${r.toStringAsFixed(2)}');
            }
            return true;
          });
        }
      }
      o.visitChildren(visit);
    }

    visit(view);
    image.dispose();
  });
  return weak;
}

/// How much darker or lighter a switch that is off is than its card.
void _switches(WidgetTester t, String name) {
  for (final e in find.byType(Switch).evaluate()) {
    if ((e.widget as Switch).value) continue;
    final theme = Theme.of(e);
    for (final color in [theme.switchTheme.thumbColor, theme.switchTheme.trackOutlineColor]) {
      expect(_contrast(color!.resolve({})!, theme.colorScheme.surface), greaterThan(3), reason: '$name: a switch that is off');
    }
  }
}

/// Opens every page on many phones. Any part that doesn't fit makes a test fail.
void main() {
  for (final name in pages.keys) {
    testWidgets('$name fits on every phone', (t) async {
      for (final double width in [320, 360, 412, 800]) {
        for (final double text in [1, 1.3, 2]) {
          // Very tall, so that the whole page is drawn and not only the top.
          await setUpPhone(t, width: width, height: 9000, text: text, premium: width == 412);
          await openPage(t, name);
          expect(t.takeException(), isNull, reason: '$name at $width wide with text at $text');
          for (final p in t.renderObjectList<RenderParagraph>(
              find.descendant(of: find.byType(AppBar), matching: find.byType(RichText)))) {
            expect(p.didExceedMaxLines, isFalse, reason: 'the title of $name at $width wide with text at $text');
          }
          await t.pumpWidget(const SizedBox());
        }
      }
      for (final (double w, double h, double text) in [(320, 480, 2), (740, 360, 1), (740, 360, 1.3), (360, 640, 1)]) {
        await setUpPhone(t, width: w, height: h, text: text, dark: true);
        await openPage(t, name);
        expect(t.takeException(), isNull, reason: '$name at $w x $h with text at $text');
        await t.pumpWidget(const SizedBox());
      }
    });

    testWidgets('$name can be read and tapped by everyone', (t) async {
      final handle = t.ensureSemantics();
      for (final dark in [false, true]) {
        await setUpPhone(t, height: 5200, dark: dark);
        await openPage(t, name);
        await expectLater(t, meetsGuideline(androidTapTargetGuideline), reason: '$name tap sizes');
        await expectLater(t, meetsGuideline(labeledTapTargetGuideline), reason: '$name names of buttons');
        final small = [
          for (final p in t.renderObjectList<RenderParagraph>(find.byType(RichText)))
            // The PRO tag is a label, not something to read.
            if ((p.text.style?.fontSize ?? 14) < 12 && p.text.toPlainText() != 'PRO') p.text.toPlainText(),
        ];
        expect(small, isEmpty, reason: '$name: text below 12');
        _switches(t, name);
        expect(await weakText(t), isEmpty, reason: '$name, dark: $dark');
        await t.pumpWidget(const SizedBox());
      }
      handle.dispose();
    });
  }
}
