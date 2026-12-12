import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:nova_studio/timeline/color_adjustments.dart';
import 'package:nova_studio/timeline/image_effects.dart';

void main() {
  test('representative image processing completes without corrupting source', () {
    final source = img.Image(width: 320, height: 240);
    for (var y = 0; y < source.height; y++) {
      for (var x = 0; x < source.width; x++) {
        source.setPixelRgb(x, y, (x % 256), (y % 256), ((x + y) % 256));
      }
    }
    final original = source.getPixel(160, 120);

    final stopwatch = Stopwatch()..start();
    final look = applyNovaLook(source, NovaLook.cinematic, intensity: 0.8);
    final graded = applyColorGrade(
      look,
      const ColorGradeSettings(
        exposure: 0.25,
        shadows: 0.12,
        temperature: 0.08,
        vignette: 0.1,
      ),
    );
    stopwatch.stop();

    expect(graded.width, 320);
    expect(graded.height, 240);
    expect(source.getPixel(160, 120).r, original.r);
    expect(source.getPixel(160, 120).g, original.g);
    expect(source.getPixel(160, 120).b, original.b);
    // A generous ceiling catches hangs or accidental pathological work,
    // without pretending to be a device-specific frame-time benchmark.
    expect(stopwatch.elapsed, lessThan(const Duration(seconds: 20)));
  });

  test('effect intensity zero is a fast identity copy', () {
    final source = img.Image(width: 64, height: 64);
    img.fill(source, color: img.ColorRgb8(40, 80, 120));

    final stopwatch = Stopwatch()..start();
    final output = applyVisualEffect(source, VisualEffect.blur, intensity: 0);
    stopwatch.stop();

    expect(output.getPixel(0, 0).b, 120);
    expect(identical(output, source), isFalse);
    expect(stopwatch.elapsed, lessThan(const Duration(seconds: 2)));
  });
}
