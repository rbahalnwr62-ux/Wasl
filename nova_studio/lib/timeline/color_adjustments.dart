import 'dart:math' as math;
import 'package:image/image.dart' as img;

/// Image-only color grade. Values are normalized and immutable.
class ColorGradeSettings {
  const ColorGradeSettings({
    this.exposure = 0,
    this.highlights = 0,
    this.shadows = 0,
    this.temperature = 0,
    this.tint = 0,
    this.sharpness = 0,
    this.fade = 0,
    this.vignette = 0,
    this.hslHue = 0,
    this.hslSaturation = 0,
    this.hslLightness = 0,
    this.redCurve = 1,
    this.greenCurve = 1,
    this.blueCurve = 1,
  });

  final double exposure, highlights, shadows, temperature, tint;
  final double sharpness, fade, vignette;
  final double hslHue, hslSaturation, hslLightness;
  final double redCurve, greenCurve, blueCurve;

  ColorGradeSettings copyWith({
    double? exposure, double? highlights, double? shadows,
    double? temperature, double? tint, double? sharpness,
    double? fade, double? vignette, double? hslHue,
    double? hslSaturation, double? hslLightness,
    double? redCurve, double? greenCurve, double? blueCurve,
  }) => ColorGradeSettings(
    exposure: exposure ?? this.exposure,
    highlights: highlights ?? this.highlights,
    shadows: shadows ?? this.shadows,
    temperature: temperature ?? this.temperature,
    tint: tint ?? this.tint,
    sharpness: sharpness ?? this.sharpness,
    fade: fade ?? this.fade,
    vignette: vignette ?? this.vignette,
    hslHue: hslHue ?? this.hslHue,
    hslSaturation: hslSaturation ?? this.hslSaturation,
    hslLightness: hslLightness ?? this.hslLightness,
    redCurve: redCurve ?? this.redCurve,
    greenCurve: greenCurve ?? this.greenCurve,
    blueCurve: blueCurve ?? this.blueCurve,
  );

  Map<String, double> toJson() => {
    "exposure": exposure, "highlights": highlights, "shadows": shadows,
    "temperature": temperature, "tint": tint, "sharpness": sharpness,
    "fade": fade, "vignette": vignette, "hslHue": hslHue,
    "hslSaturation": hslSaturation, "hslLightness": hslLightness,
    "redCurve": redCurve, "greenCurve": greenCurve, "blueCurve": blueCurve,
  };

  factory ColorGradeSettings.fromJson(Map<String, dynamic> json) {
    double read(String key, double fallback) =>
      (json[key] as num?)?.toDouble() ?? fallback;
    final settings = ColorGradeSettings(
      exposure: read("exposure", 0), highlights: read("highlights", 0),
      shadows: read("shadows", 0), temperature: read("temperature", 0),
      tint: read("tint", 0), sharpness: read("sharpness", 0),
      fade: read("fade", 0), vignette: read("vignette", 0),
      hslHue: read("hslHue", 0), hslSaturation: read("hslSaturation", 0),
      hslLightness: read("hslLightness", 0),
      redCurve: read("redCurve", 1), greenCurve: read("greenCurve", 1),
      blueCurve: read("blueCurve", 1),
    );
    settings.validate();
    return settings;
  }

  void validate() {
    final values = [exposure, highlights, shadows, temperature, tint,
      sharpness, fade, vignette, hslHue, hslSaturation, hslLightness,
      redCurve, greenCurve, blueCurve];
    if (values.any((v) => !v.isFinite)) throw ArgumentError('Color values must be finite');
    if (exposure < -2 || exposure > 2 ||
        highlights < -1 || highlights > 1 ||
        shadows < -1 || shadows > 1 ||
        temperature < -1 || temperature > 1 ||
        tint < -1 || tint > 1 ||
        sharpness < 0 || sharpness > 1 ||
        fade < 0 || fade > 1 ||
        vignette < 0 || vignette > 1 ||
        hslHue < -180 || hslHue > 180 ||
        hslSaturation < -1 || hslSaturation > 1 ||
        hslLightness < -1 || hslLightness > 1 ||
        [redCurve, greenCurve, blueCurve].any((v) => v < 0.25 || v > 4)) {
      throw ArgumentError('Color grade value is outside its supported range');
    }
  }
}

class ColorGradePreset {
  const ColorGradePreset(this.name, this.settings);
  final String name;
  final ColorGradeSettings settings;
}

const colorGradePresets = <ColorGradePreset>[
  ColorGradePreset('محايد', ColorGradeSettings()),
  ColorGradePreset('ذهبي دافئ', ColorGradeSettings(temperature: .35, tint: .04, highlights: -.08, shadows: .12)),
  ColorGradePreset('بارد سينمائي', ColorGradeSettings(temperature: -.28, tint: -.06, highlights: -.12, shadows: .08, hslSaturation: -.12, vignette: .18)),
  ColorGradePreset('تفاصيل الظلال', ColorGradeSettings(shadows: .32, highlights: -.16, exposure: .08)),
  ColorGradePreset('فيلم باهت', ColorGradeSettings(fade: .28, hslSaturation: -.22, redCurve: 1.08, greenCurve: 1.03, blueCurve: .96)),
];

double _clamp(double v) => v.clamp(0.0, 255.0).toDouble();
double _curve(double v, double gamma) => 255 * math.pow(v / 255, 1 / gamma).toDouble();

/// Applies the grade to a clone; intended for still images, not live video.
img.Image applyColorGrade(img.Image source, ColorGradeSettings settings) {
  settings.validate();
  var out = source.clone();
  final exposure = math.pow(2, settings.exposure).toDouble();
  if (settings.sharpness > 0) {
    final amount = settings.sharpness * .8;
    out = img.convolution(out, filter: [
      0, -amount, 0, -amount, 1 + 4 * amount, -amount, 0, -amount, 0,
    ], div: 1);
  }

  final cx = (out.width - 1) / 2, cy = (out.height - 1) / 2;
  final maxDistance = math.sqrt(cx * cx + cy * cy);
  for (var y = 0; y < out.height; y++) {
    for (var x = 0; x < out.width; x++) {
      final p = out.getPixel(x, y);
      var r = p.r.toDouble(), g = p.g.toDouble(), b = p.b.toDouble();
      final luminance = (r * .2126 + g * .7152 + b * .0722) / 255;
      final shadowWeight = (1 - luminance).clamp(0.0, 1.0);
      final highlightWeight = luminance.clamp(0.0, 1.0);
      final lift = settings.shadows * shadowWeight * 72;
      final roll = settings.highlights * highlightWeight * 64;
      r = (r * exposure) + lift - roll;
      g = (g * exposure) + lift - roll;
      b = (b * exposure) + lift - roll;

      r += settings.temperature * 28 + settings.tint * 8;
      g += settings.tint * -18;
      b -= settings.temperature * 28;
      r = _curve(_clamp(r), settings.redCurve);
      g = _curve(_clamp(g), settings.greenCurve);
      b = _curve(_clamp(b), settings.blueCurve);

      final avg = (r + g + b) / 3;
      final saturation = 1 + settings.hslSaturation;
      r = avg + (r - avg) * saturation;
      g = avg + (g - avg) * saturation;
      b = avg + (b - avg) * saturation;
      final lightOffset = settings.hslLightness * 64;
      r += lightOffset; g += lightOffset; b += lightOffset;

      if (settings.hslHue != 0) {
        final hsv = _rgbToHsv(r, g, b);
        hsv[0] = (hsv[0] + settings.hslHue) % 360;
        final rgb = _hsvToRgb(hsv[0], hsv[1], hsv[2]);
        r = rgb[0]; g = rgb[1]; b = rgb[2];
      }
      final fade = settings.fade;
      r = r * (1 - fade) + 32 * fade;
      g = g * (1 - fade) + 32 * fade;
      b = b * (1 - fade) + 32 * fade;
      if (settings.vignette > 0 && maxDistance > 0) {
        final distance = math.sqrt(math.pow(x - cx, 2) + math.pow(y - cy, 2)) / maxDistance;
        final factor = 1 - settings.vignette * distance * distance * .72;
        r *= factor; g *= factor; b *= factor;
      }
      out.setPixelRgb(x, y, _clamp(r).round(), _clamp(g).round(), _clamp(b).round());
    }
  }
  return out;
}

List<double> _rgbToHsv(double r, double g, double b) {
  r /= 255; g /= 255; b /= 255;
  final maxV = math.max(r, math.max(g, b)), minV = math.min(r, math.min(g, b));
  final d = maxV - minV;
  var h = 0.0;
  if (d != 0) {
    if (maxV == r) h = 60 * (((g - b) / d) % 6);
    else if (maxV == g) h = 60 * ((b - r) / d + 2);
    else h = 60 * ((r - g) / d + 4);
  }
  return [h < 0 ? h + 360 : h, maxV == 0 ? 0 : d / maxV, maxV];
}

List<double> _hsvToRgb(double h, double s, double v) {
  final c = v * s, x = c * (1 - (((h / 60) % 2) - 1).abs()), m = v - c;
  late double r, g, b;
  if (h < 60) { r = c; g = x; b = 0; }
  else if (h < 120) { r = x; g = c; b = 0; }
  else if (h < 180) { r = 0; g = c; b = x; }
  else if (h < 240) { r = 0; g = x; b = c; }
  else if (h < 300) { r = x; g = 0; b = c; }
  else { r = c; g = 0; b = x; }
  return [(r + m) * 255, (g + m) * 255, (b + m) * 255];
}
