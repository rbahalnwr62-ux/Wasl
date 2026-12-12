import 'package:image/image.dart' as img;

/// Deterministic image looks processed locally; no network or API required.
enum NovaLook {
  natural,
  cinematic,
  warm,
  cool,
  monochrome,
  vintage,
  portrait,
  landscape,
  night,
  soft,
  film,
  dramatic,
  faded,
  vivid,
  sepia,
}

class LookPreset {
  const LookPreset(this.look, this.label, this.description);
  final NovaLook look;
  final String label;
  final String description;
}

const novaLookPresets = <LookPreset>[
  LookPreset(NovaLook.natural, 'طبيعي', 'ألوان متوازنة دون معالجة إضافية'),
  LookPreset(NovaLook.cinematic, 'سينمائي', 'تباين سينمائي وألوان هادئة'),
  LookPreset(NovaLook.warm, 'دافئ', 'دفء لوني خفيف'),
  LookPreset(NovaLook.cool, 'بارد', 'درجة لونية باردة'),
  LookPreset(NovaLook.monochrome, 'أبيض وأسود', 'تحويل إلى تدرجات الرمادي'),
  LookPreset(NovaLook.vintage, 'Vintage', 'مظهر قديم بألوان باهتة'),
  LookPreset(NovaLook.portrait, 'Portrait', 'نعومة وتباين منخفض للبورتريه'),
  LookPreset(NovaLook.landscape, 'Landscape', 'ألوان أوضح للطبيعة والمناظر'),
  LookPreset(NovaLook.night, 'Night', 'رفع الإضاءة مع الحفاظ على هدوء الألوان'),
  LookPreset(NovaLook.soft, 'Soft', 'نعومة وتباين لطيف'),
  LookPreset(NovaLook.film, 'Film', 'مظهر فيلمي مع تشبع معتدل'),
  LookPreset(NovaLook.dramatic, 'درامي', 'تباين أقوى وعمق لوني'),
  LookPreset(NovaLook.faded, 'باهت', 'ألوان منخفضة التشبع'),
  LookPreset(NovaLook.vivid, 'حيوي', 'ألوان أكثر حيوية'),
  LookPreset(NovaLook.sepia, 'ذهبي', 'تأثير سيبيا كلاسيكي'),
];

/// Applies a real CPU-side image look. The source image is cloned so callers
/// can keep the original intact for undo and before/after comparison.
img.Image applyNovaLook(img.Image source, NovaLook look, {double intensity = 1}) {
  if (!intensity.isFinite || intensity < 0 || intensity > 1) {
    throw ArgumentError.value(intensity, 'intensity', 'Must be between 0 and 1');
  }
  var image = source.clone();
  if (look == NovaLook.natural || intensity == 0) return image;

  final strength = intensity;
  switch (look) {
    case NovaLook.natural:
      break;
    case NovaLook.cinematic:
      image = img.adjustColor(image,
        contrast: 1 + 0.16 * strength,
        saturation: 1 - 0.22 * strength,
      );
      break;
    case NovaLook.warm:
      image = img.adjustColor(image, hue: 12 * strength,
        saturation: 1 + 0.08 * strength, brightness: 0.02 * strength);
      break;
    case NovaLook.cool:
      image = img.adjustColor(image, hue: -12 * strength,
        saturation: 1 + 0.04 * strength);
      break;
    case NovaLook.monochrome:
      image = img.grayscale(image);
      break;
    case NovaLook.vintage:
    case NovaLook.sepia:
      image = img.sepia(image);
      if (look == NovaLook.vintage) {
        image = img.adjustColor(image, contrast: 1 - 0.12 * strength,
          saturation: 1 - 0.12 * strength);
      }
      break;
    case NovaLook.portrait:
    case NovaLook.soft:
      image = img.adjustColor(image, brightness: 0.05 * strength,
        contrast: 1 - 0.16 * strength, saturation: 1 - 0.12 * strength);
      break;
    case NovaLook.landscape:
      image = img.adjustColor(image, contrast: 1 + 0.12 * strength,
        saturation: 1 + 0.24 * strength);
      break;
    case NovaLook.night:
      image = img.adjustColor(image, brightness: 0.12 * strength,
        contrast: 1 + 0.04 * strength, saturation: 1 - 0.08 * strength);
      break;
    case NovaLook.film:
      image = img.adjustColor(image, contrast: 1 + 0.08 * strength,
        saturation: 1 - 0.1 * strength, brightness: 0.015 * strength);
      break;
    case NovaLook.dramatic:
      image = img.adjustColor(image, contrast: 1 + 0.32 * strength,
        saturation: 1 + 0.18 * strength);
      break;
    case NovaLook.faded:
      image = img.adjustColor(image, brightness: 0.04 * strength,
        contrast: 1 - 0.22 * strength, saturation: 1 - 0.38 * strength);
      break;
    case NovaLook.vivid:
      image = img.adjustColor(image, contrast: 1 + 0.08 * strength,
        saturation: 1 + 0.45 * strength);
      break;
  }
  return image;
}

enum VisualEffect {
  blur,
  monochrome,
  sepia,
  invert,
  sharpen,
}

img.Image applyVisualEffect(img.Image source, VisualEffect effect, {double intensity = 0.5}) {
  if (!intensity.isFinite || intensity < 0 || intensity > 1) {
    throw ArgumentError.value(intensity, 'intensity', 'Must be between 0 and 1');
  }
  final image = source.clone();
  if (intensity == 0) return image;
  switch (effect) {
    case VisualEffect.blur:
      return img.gaussianBlur(image, radius: (intensity * 8).round().clamp(1, 8));
    case VisualEffect.monochrome:
      return img.grayscale(image);
    case VisualEffect.sepia:
      return img.sepia(image);
    case VisualEffect.invert:
      return img.invert(image);
    case VisualEffect.sharpen:
      return img.convolution(image, filter: [
        0, -intensity, 0,
        -intensity, 1 + 4 * intensity, -intensity,
        0, -intensity, 0,
      ], div: 1);
  }
}
