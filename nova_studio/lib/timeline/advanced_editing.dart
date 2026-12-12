import 'dart:math' as math;

/// Properties that can be animated independently on a clip.
enum AnimatedProperty { x, y, scaleX, scaleY, rotation, opacity }

/// Linear keyframe interpolation. Times are clip-local milliseconds.
class PropertyKeyframe {
  const PropertyKeyframe({required this.timeMs, required this.value});

  final int timeMs;
  final double value;
}

/// Immutable animation curve for one property.
class KeyframeCurve {
  KeyframeCurve(Iterable<PropertyKeyframe> keyframes)
      : keyframes = List.unmodifiable(_normalize(keyframes));

  final List<PropertyKeyframe> keyframes;

  static List<PropertyKeyframe> _normalize(Iterable<PropertyKeyframe> values) {
    final sorted = values.toList()
      ..sort((a, b) => a.timeMs.compareTo(b.timeMs));
    for (final frame in sorted) {
      if (frame.timeMs < 0 || !frame.value.isFinite) {
        throw ArgumentError('Keyframe time and value must be finite and non-negative in time');
      }
    }
    for (var i = 1; i < sorted.length; i++) {
      if (sorted[i - 1].timeMs == sorted[i].timeMs) {
        throw ArgumentError('A property cannot have two keyframes at the same time');
      }
    }
    return sorted;
  }

  double valueAt(int timeMs, {required double defaultValue}) {
    if (keyframes.isEmpty) return defaultValue;
    if (timeMs <= keyframes.first.timeMs) return keyframes.first.value;
    if (timeMs >= keyframes.last.timeMs) return keyframes.last.value;
    for (var i = 0; i < keyframes.length - 1; i++) {
      final left = keyframes[i];
      final right = keyframes[i + 1];
      if (timeMs >= left.timeMs && timeMs <= right.timeMs) {
        final progress = (timeMs - left.timeMs) /
            (right.timeMs - left.timeMs);
        return left.value + (right.value - left.value) * progress;
      }
    }
    return keyframes.last.value;
  }

  KeyframeCurve upsert(PropertyKeyframe frame) {
    final next = keyframes.where((item) => item.timeMs != frame.timeMs).toList()
      ..add(frame);
    return KeyframeCurve(next);
  }

  KeyframeCurve removeAt(int timeMs) =>
      KeyframeCurve(keyframes.where((item) => item.timeMs != timeMs));
}

class ClipAnimation {
  ClipAnimation(Map<AnimatedProperty, KeyframeCurve> curves)
      : curves = Map.unmodifiable(curves);

  final Map<AnimatedProperty, KeyframeCurve> curves;

  double valueAt(
    AnimatedProperty property,
    int timeMs, {
    required double defaultValue,
  }) =>
      curves[property]?.valueAt(timeMs, defaultValue: defaultValue) ??
      defaultValue;

  ClipAnimation setKeyframe(
    AnimatedProperty property,
    PropertyKeyframe frame,
  ) {
    final next = Map<AnimatedProperty, KeyframeCurve>.from(curves);
    next[property] = (next[property] ?? KeyframeCurve(const [])).upsert(frame);
    return ClipAnimation(next);
  }

  ClipAnimation removeKeyframe(AnimatedProperty property, int timeMs) {
    final curve = curves[property];
    if (curve == null) return this;
    final next = Map<AnimatedProperty, KeyframeCurve>.from(curves);
    next[property] = curve.removeAt(timeMs);
    return ClipAnimation(next);
  }
}

enum ClipBlendMode {
  normal,
  multiply,
  screen,
  overlay,
  darken,
  lighten,
  add,
}

enum MaskKind { rectangle, ellipse, linearGradient }

class ClipMask {
  const ClipMask({
    this.kind = MaskKind.rectangle,
    this.left = 0,
    this.top = 0,
    this.width = 1,
    this.height = 1,
    this.feather = 0,
    this.inverted = false,
  });

  final MaskKind kind;
  final double left;
  final double top;
  final double width;
  final double height;
  final double feather;
  final bool inverted;

  void validate() {
    final values = [left, top, width, height, feather];
    if (values.any((value) => !value.isFinite)) {
      throw ArgumentError('Mask values must be finite');
    }
    if (left < 0 || top < 0 || width <= 0 || height <= 0 ||
        left + width > 1 || top + height > 1 ||
        feather < 0 || feather > 1) {
      throw ArgumentError('Mask bounds or feather are outside the supported range');
    }
  }
}

class ChromaKeySettings {
  const ChromaKeySettings({
    required this.colorArgb,
    this.similarity = 0.25,
    this.smoothness = 0.1,
    this.spillSuppression = 0.1,
    this.enabled = false,
  });

  final int colorArgb;
  final double similarity;
  final double smoothness;
  final double spillSuppression;
  final bool enabled;

  void validate() {
    for (final value in [similarity, smoothness, spillSuppression]) {
      if (!value.isFinite || value < 0 || value > 1) {
        throw ArgumentError('Chroma key controls must be between 0 and 1');
      }
    }
    if (colorArgb < 0 || colorArgb > 0xffffffff) {
      throw ArgumentError.value(colorArgb, 'colorArgb');
    }
  }

  ChromaKeySettings copyWith({
    int? colorArgb,
    double? similarity,
    double? smoothness,
    double? spillSuppression,
    bool? enabled,
  }) =>
      ChromaKeySettings(
        colorArgb: colorArgb ?? this.colorArgb,
        similarity: similarity ?? this.similarity,
        smoothness: smoothness ?? this.smoothness,
        spillSuppression: spillSuppression ?? this.spillSuppression,
        enabled: enabled ?? this.enabled,
      );
}

/// Fully evaluated transform at a specific clip-local time.
class EvaluatedClipTransform {
  const EvaluatedClipTransform({
    required this.x,
    required this.y,
    required this.scaleX,
    required this.scaleY,
    required this.rotationRadians,
    required this.opacity,
  });

  final double x;
  final double y;
  final double scaleX;
  final double scaleY;
  final double rotationRadians;
  final double opacity;
}

EvaluatedClipTransform evaluateClipTransform(ClipAnimation animation, int timeMs) {
  final opacity = animation.valueAt(
    AnimatedProperty.opacity,
    timeMs,
    defaultValue: 1,
  ).clamp(0.0, 1.0);
  return EvaluatedClipTransform(
    x: animation.valueAt(AnimatedProperty.x, timeMs, defaultValue: 0),
    y: animation.valueAt(AnimatedProperty.y, timeMs, defaultValue: 0),
    scaleX: animation.valueAt(AnimatedProperty.scaleX, timeMs, defaultValue: 1),
    scaleY: animation.valueAt(AnimatedProperty.scaleY, timeMs, defaultValue: 1),
    rotationRadians: animation.valueAt(
      AnimatedProperty.rotation,
      timeMs,
      defaultValue: 0,
    ) * math.pi / 180,
    opacity: opacity,
  );
}
