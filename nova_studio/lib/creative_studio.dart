import "dart:io";
import "dart:math" as math;
import "dart:isolate";
import "dart:typed_data";
import "package:flutter/material.dart";
import "package:gal/gal.dart";
import "package:image/image.dart" as img;
import "package:image_picker/image_picker.dart";
import "package:path_provider/path_provider.dart";
import "package:share_plus/share_plus.dart";


Uint8List _autoEnhanceInBackground(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) throw const FormatException("تعذر قراءة الصورة");
  final output = decoded.width > 2400 || decoded.height > 2400
    ? img.copyResize(decoded,
        width: decoded.width >= decoded.height ? 2400 : null,
        height: decoded.height > decoded.width ? 2400 : null)
    : img.Image.from(decoded);
  var low = 255.0, high = 0.0, total = 0.0;
  final sampleStep = math.max(1, math.sqrt(output.width * output.height / 12000).round());
  var samples = 0;
  for (var y = 0; y < output.height; y += sampleStep) {
    for (var x = 0; x < output.width; x += sampleStep) {
      final p = output.getPixel(x, y);
      final luma = 0.2126 * p.r + 0.7152 * p.g + 0.0722 * p.b;
      low = math.min(low, luma); high = math.max(high, luma);
      total += luma; samples++;
    }
  }
  final average = samples == 0 ? 128.0 : total / samples;
  final contrast = (high - low) < 150 ? 1.12 : 1.04;
  final brightness = (128 - average) * 0.10;
  for (var y = 0; y < output.height; y++) {
    for (var x = 0; x < output.width; x++) {
      final p = output.getPixel(x, y);
      int tune(num value) => ((value - 128) * contrast + 128 + brightness).round().clamp(0, 255);
      output.setPixelRgba(x, y, tune(p.r), tune(p.g), tune(p.b), p.a.toInt());
    }
  }
  return Uint8List.fromList(img.encodePng(output));
}

Uint8List _collageInBackground(List<Uint8List> inputs, int layoutIndex) {
  final decoded = <img.Image>[];
  for (final bytes in inputs) {
    final image = img.decodeImage(bytes);
    if (image != null) decoded.add(image);
  }
  if (decoded.length < 2) throw const FormatException("لم يتم العثور على صورتين صالحتين");
  const canvasSize = 1200, gap = 12;
  final isGrid3 = layoutIndex == 1;
  final isPortrait = layoutIndex == 2;
  final columns = isGrid3 ? 3 : (isPortrait ? 1 : 2);
  final rows = isPortrait ? decoded.length : (decoded.length / columns).ceil();
  final cellWidth = (canvasSize - gap * (columns + 1)) ~/ columns;
  final cellHeight = isPortrait ? (canvasSize - gap * (rows + 1)) ~/ rows : cellWidth;
  final canvas = img.Image(width: canvasSize, height: canvasSize, numChannels: 4);
  img.fill(canvas, color: img.ColorRgba8(248, 247, 252, 255));
  for (var i = 0; i < decoded.length; i++) {
    final row = isPortrait ? i : i ~/ columns;
    final col = isPortrait ? 0 : i % columns;
    final x = gap + col * (cellWidth + gap);
    final y = gap + row * (cellHeight + gap);
    final scale = math.max(cellWidth / decoded[i].width, cellHeight / decoded[i].height);
    final resizedWidth = (decoded[i].width * scale).ceil();
    final resizedHeight = (decoded[i].height * scale).ceil();
    final resized = img.copyResize(decoded[i], width: resizedWidth, height: resizedHeight);
    final fitted = img.copyCrop(resized,
      x: (resizedWidth - cellWidth) ~/ 2,
      y: (resizedHeight - cellHeight) ~/ 2,
      width: cellWidth, height: cellHeight);
    img.compositeImage(canvas, fitted, dstX: x, dstY: y);
  }
  return Uint8List.fromList(img.encodePng(canvas));
}

enum CollageLayout { grid2, grid3, portrait }

class CreativeStudioScreen extends StatefulWidget {
  const CreativeStudioScreen({super.key});
  @override
  State<CreativeStudioScreen> createState() => _CreativeStudioScreenState();
}

class _CreativeStudioScreenState extends State<CreativeStudioScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _busy = false;
  String? _lastOutput;
  CollageLayout _layout = CollageLayout.grid2;

  Future<void> _runBusy(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try { await action(); }
    catch (error) { if (mounted) _message("تعذر إكمال العملية: $error"); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  void _message(String value) {
    ScaffoldMessenger.of(context)..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(value)));
  }

  Future<void> _autoEnhance() => _runBusy(() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    final input = await File(picked.path).readAsBytes();
    final output = await Isolate.run(() => _autoEnhanceInBackground(input));
    final file = await _writePngBytes(output, "nova_auto");
    if (!mounted) return;
    setState(() => _lastOutput = file.path);
    _message("اكتمل ضبط الإضاءة والتباين محلياً. هذه معالجة تلقائية وليست نموذج ذكاء اصطناعي سحابياً.");
  });

  Future<void> _createCollage() => _runBusy(() async {
    final selected = await _picker.pickMultiImage(imageQuality: 95);
    if (selected.length < 2) {
      if (selected.isNotEmpty) _message("اختر صورتين على الأقل لإنشاء الكولاج.");
      return;
    }
    final limit = _layout == CollageLayout.grid3 ? 9 : 4;
    final inputs = await Future.wait(selected.take(limit).map((file) => File(file.path).readAsBytes()));
    final layoutIndex = _layout.index;
    final output = await Isolate.run(() => _collageInBackground(inputs, layoutIndex));
    final file = await _writePngBytes(output, "nova_collage");
    if (!mounted) return;
    setState(() => _lastOutput = file.path);
    _message("تم إنشاء الكولاج من " + inputs.length.toString() + " صور.");
  });

  Future<File> _writePngBytes(Uint8List bytes, String prefix) async {
    final directory = await getApplicationDocumentsDirectory();
    final outputDirectory = Directory(directory.path + "/NOVA_Exports");
    await outputDirectory.create(recursive: true);
    final file = File(outputDirectory.path + "/" + prefix + "_" +
      DateTime.now().millisecondsSinceEpoch.toString() + ".png");
    await file.writeAsBytes(bytes, flush: true);
    await Gal.putImage(file.path, album: "NOVA Studio");
    return file;
  }

  Future<File> _writePng(img.Image image, String prefix) async {
    final directory = await getApplicationDocumentsDirectory();
    final outputDirectory = Directory(directory.path + "/NOVA_Exports");
    await outputDirectory.create(recursive: true);
    final file = File(outputDirectory.path + "/" + prefix + "_" +
      DateTime.now().millisecondsSinceEpoch.toString() + ".png");
    await file.writeAsBytes(img.encodePng(image), flush: true);
    await Gal.putImage(file.path, album: "NOVA Studio");
    return file;
  }

  Future<void> _shareOutput() async {
    final path = _lastOutput;
    if (path == null || !await File(path).exists()) return;
    await Share.shareXFiles([XFile(path)], text: "تم الإنشاء باستخدام NOVA Studio");
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(title: const Text("استوديو الإبداع")),
      body: ListView(padding: const EdgeInsets.all(18), children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(colors: [Color(0xff39345f), Color(0xff171822)],
              begin: Alignment.topRight, end: Alignment.bottomLeft)),
          child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.auto_awesome, color: Color(0xffc7bdff), size: 30),
            SizedBox(height: 12),
            Text("أفكارك تبدأ من هنا", style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            SizedBox(height: 6),
            Text("أدوات محلية وقوالب بسيطة لتجهيز صورك بسرعة.",
              style: TextStyle(color: Color(0xffc2bfd0), fontSize: 12)),
          ]),
        ),
        const SizedBox(height: 18),
        _sectionTitle("مساعد تحسين الصور", "ضبط تلقائي أولي للإضاءة والتباين على الجهاز"),
        Card(child: ListTile(
          leading: const CircleAvatar(child: Icon(Icons.auto_fix_high)),
          title: const Text("تحسين تلقائي"),
          subtitle: const Text("اختر صورة لإنشاء نسخة محسّنة محلياً"),
          trailing: const Icon(Icons.chevron_left),
          onTap: _busy ? null : _autoEnhance,
        )),
        const SizedBox(height: 18),
        _sectionTitle("قوالب الكولاج", "اختر تخطيطاً ثم حدد صورك"),
        _layoutTile(CollageLayout.grid2, "شبكة 2 × 2", "حتى 4 صور", Icons.grid_view_rounded),
        _layoutTile(CollageLayout.grid3, "شبكة 3 × 3", "حتى 9 صور", Icons.apps_rounded),
        _layoutTile(CollageLayout.portrait, "شريط عمودي", "حتى 4 صور", Icons.view_agenda_outlined),
        const SizedBox(height: 10),
        FilledButton.icon(onPressed: _busy ? null : _createCollage,
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: const Text("اختيار الصور وإنشاء الكولاج")),
        if (_busy) const Padding(padding: EdgeInsets.all(18),
          child: Center(child: CircularProgressIndicator())),
        if (_lastOutput != null) ...[
          const SizedBox(height: 18),
          _sectionTitle("آخر نتيجة", "محفوظة داخل مساحة NOVA"),
          ClipRRect(borderRadius: BorderRadius.circular(16),
            child: Image.file(File(_lastOutput!), height: 240, fit: BoxFit.contain)),
          const SizedBox(height: 10),
          OutlinedButton.icon(onPressed: _shareOutput,
            icon: const Icon(Icons.share_outlined), label: const Text("مشاركة النتيجة")),
        ],
        const SizedBox(height: 20),
        const Text("ملاحظة: أدوات هذه الدفعة تعمل محلياً. لا تتضمن إزالة خلفية أو توليد صور أو نموذج AI متصلاً بخدمة خارجية.",
          style: TextStyle(fontSize: 11, color: Color(0xff9297a4))),
      ]),
    ),
  );

  Widget _sectionTitle(String title, String subtitle) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
      const SizedBox(height: 3),
      Text(subtitle, style: const TextStyle(fontSize: 10, color: Color(0xff9297a4))),
    ]),
  );

  Widget _layoutTile(CollageLayout value, String title, String subtitle, IconData icon) =>
    Card(child: RadioListTile<CollageLayout>(
      value: value, groupValue: _layout,
      onChanged: _busy ? null : (next) { if (next != null) setState(() => _layout = next); },
      secondary: Icon(icon, color: const Color(0xff9a8cff)),
      title: Text(title), subtitle: Text(subtitle),
    ));
}
