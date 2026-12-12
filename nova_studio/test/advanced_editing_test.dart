import 'package:flutter_test/flutter_test.dart';
import 'package:nova_studio/timeline/advanced_editing.dart';

void main() {
  test('keyframes interpolate values and clamp outside their range', () {
    final curve = KeyframeCurve(const [
      PropertyKeyframe(timeMs: 1000, value: 0),
      PropertyKeyframe(timeMs: 3000, value: 20),
    ]);
    expect(curve.valueAt(0, defaultValue: 7), 0);
    expect(curve.valueAt(2000, defaultValue: 7), 10);
    expect(curve.valueAt(4000, defaultValue: 7), 20);
  });

  test('keyframe upsert replaces same timestamp without duplicates', () {
    final curve = KeyframeCurve(const [
      PropertyKeyframe(timeMs: 0, value: 1),
    ]).upsert(const PropertyKeyframe(timeMs: 0, value: 3));
    expect(curve.keyframes, hasLength(1));
    expect(curve.valueAt(0, defaultValue: 0), 3);
  });

  test('evaluates a complete animated clip transform', () {
    var animation = ClipAnimation(const {});
    animation = animation.setKeyframe(
      AnimatedProperty.x,
      const PropertyKeyframe(timeMs: 0, value: 0),
    );
    animation = animation.setKeyframe(
      AnimatedProperty.x,
      const PropertyKeyframe(timeMs: 1000, value: 100),
    );
    animation = animation.setKeyframe(
      AnimatedProperty.opacity,
      const PropertyKeyframe(timeMs: 0, value: 2),
    );
    final transform = evaluateClipTransform(animation, 500);
    expect(transform.x, 50);
    expect(transform.scaleX, 1);
    expect(transform.opacity, 1);
  });

  test('rejects duplicate timestamps and invalid mask geometry', () {
    expect(
      () => KeyframeCurve(const [
        PropertyKeyframe(timeMs: 10, value: 1),
        PropertyKeyframe(timeMs: 10, value: 2),
      ]),
      throwsArgumentError,
    );
    expect(
      () => const ClipMask(left: 0.8, width: 0.4).validate(),
      throwsArgumentError,
    );
  });

  test('validates chroma key ranges', () {
    const settings = ChromaKeySettings(
      colorArgb: 0xff00ff00,
      similarity: 0.4,
      smoothness: 0.2,
      spillSuppression: 0.3,
      enabled: true,
    );
    expect(() => settings.validate(), returnsNormally);
    expect(
      () => settings.copyWith(similarity: 2).validate(),
      throwsArgumentError,
    );
  });
}
