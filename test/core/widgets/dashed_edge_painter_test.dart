import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisaab/core/design/hisaab_colors.dart';
import 'package:hisaab/core/design/hisaab_dimensions.dart';
import 'package:hisaab/core/widgets/dashed_edge_painter.dart';

void main() {
  group('DashedEdgePainter', () {
    final Color ink2 = HisaabColors.light.ink2;
    final DashedEdgePainter chip = DashedEdgePainter(color: ink2, radius: HisaabRadii.chip);

    test('repaints only when the colour or the radius changes', () {
      expect(chip.shouldRepaint(DashedEdgePainter(color: ink2, radius: HisaabRadii.chip)), isFalse);
      expect(chip.shouldRepaint(DashedEdgePainter(color: HisaabColors.light.ink, radius: HisaabRadii.chip)), isTrue);
      expect(chip.shouldRepaint(DashedEdgePainter(color: ink2, radius: HisaabRadii.tile)), isTrue);
    });
  });
}
