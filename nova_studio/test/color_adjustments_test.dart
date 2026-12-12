import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:nova_studio/timeline/color_adjustments.dart';

void main() {
  group('ColorGradeSettings', () {
    test('rejects values outside supported ranges', () {
      expect(() => applyColorGrade(img.Image(width: 2, height: 2),
        const ColorGradeSettings(exposure: 3)), throwsArgumentError);
    });

    test('neutral grade preserves pixels and does not mutate source', () {
      final source = img.Image(width: 2, height: 2);
      source.setPixelRgb(0, 0, 80, 120, 160);
      final before = source.getPixel(0, 0);
      final result = applyColorGrade(source, const ColorGradeSettings());
      expect(result.getPixel(0, 0).r, before.r);
      expect(result.getPixel(0, 0).g, before.g);
      expect(result.getPixel(0, 0).b, before.b);
      expect(source.getPixel(0, 0).r, before.r);
    });

    test('exposure and temperature produce a changed image', () {
      final source = img.Image(width: 3, height: 3);
      source.setPixelRgb(1, 1, 80, 100, 120);
      final exposed = applyColorGrade(
        source,
        const ColorGradeSettings(exposure: .5),
      ).getPixel(1, 1);
      final warm = applyColorGrade(
        source,
        const ColorGradeSettings(exposure: .5, temperature: .4, vignette: .2),
      ).getPixel(1, 1);
      expect(warm.r, greaterThan(exposed.r));
      expect(warm.b, lessThan(exposed.b));
    });

    test('settings survive JSON save and restore', () {
      const original = ColorGradeSettings(
        exposure: .7, highlights: -.2, shadows: .3,
        temperature: -.15, tint: .2, redCurve: 1.2,
      );
      final restored = ColorGradeSettings.fromJson(original.toJson());
      expect(restored.exposure, original.exposure);
      expect(restored.highlights, original.highlights);
      expect(restored.shadows, original.shadows);
      expect(restored.temperature, original.temperature);
      expect(restored.tint, original.tint);
      expect(restored.redCurve, original.redCurve);
    });

    test('built-in presets are available and valid', () {
      expect(colorGradePresets, isNotEmpty);
      for (final preset in colorGradePresets) {
        expect(() => preset.settings.validate(), returnsNormally);
      }
    });
  });
}
