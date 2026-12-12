import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:nova_studio/timeline/image_effects.dart';

void main() {
  test('all advertised looks produce valid image dimensions', () {
    final source = img.Image(width: 8, height: 8);
    img.fill(source, color: img.ColorRgb8(120, 80, 40));
    for (final preset in novaLookPresets) {
      final output = applyNovaLook(source, preset.look);
      expect(output.width, 8, reason: preset.label);
      expect(output.height, 8, reason: preset.label);
    }
  });

  test('natural look preserves source pixels', () {
    final source = img.Image(width: 2, height: 2);
    img.fill(source, color: img.ColorRgb8(20, 40, 60));
    final output = applyNovaLook(source, NovaLook.natural);
    expect(output.getPixel(0, 0).r, source.getPixel(0, 0).r);
    expect(output.getPixel(0, 0).g, source.getPixel(0, 0).g);
    expect(output.getPixel(0, 0).b, source.getPixel(0, 0).b);
  });

  test('intensity outside supported range is rejected', () {
    final source = img.Image(width: 2, height: 2);
    expect(() => applyNovaLook(source, NovaLook.film, intensity: 1.5),
        throwsArgumentError);
    expect(() => applyVisualEffect(source, VisualEffect.blur, intensity: -0.1),
        throwsArgumentError);
  });

  test('visual effects return valid output', () {
    final source = img.Image(width: 12, height: 12);
    img.fill(source, color: img.ColorRgb8(100, 120, 140));
    for (final effect in VisualEffect.values) {
      final output = applyVisualEffect(source, effect, intensity: 0.5);
      expect(output.width, 12);
      expect(output.height, 12);
    }
  });
}
