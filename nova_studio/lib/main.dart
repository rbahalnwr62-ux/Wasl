import "dart:io";
import "dart:typed_data";

import "package:flutter/material.dart";
import "package:image/image.dart" as img;
import "package:image_picker/image_picker.dart";
import "package:path_provider/path_provider.dart";
import "package:share_plus/share_plus.dart";
import "package:video_player/video_player.dart";

void main() => runApp(const NovaApp());

class NovaApp extends StatelessWidget {
  const NovaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "NOVA Studio",
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xff090a0d),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xff9182ff),
          surface: const Color(0xff111318),
        ),
      ),
      home: const NovaEditor(),
    );
  }
}

class NovaEditor extends StatefulWidget {
  const NovaEditor({super.key});

  @override
  State<NovaEditor> createState() => _NovaEditorState();
}

class _NovaEditorState extends State<NovaEditor> {
  final picker = ImagePicker();
  XFile? selected;
  bool isVideo = false;
  img.Image? source;
  img.Image? result;
  VideoPlayerController? video;
  double brightness = 0;
  double contrast = 1;
  double saturation = 1;
  double hue = 0;
  double blur = 0;
  int rotation = 0;
  bool flipped = false;
  String filter = "طبيعي";
  String overlayText = "";
  Color textColor = Colors.white;
  int toolIndex = 0;

  @override
  void dispose() {
    video?.dispose();
    super.dispose();
  }

  Future<void> pickImage() async {
    final file = await picker.pickImage(source: ImageSource.gallery);
    if (file == null) return;
    await video?.dispose();
    video = null;
    final bytes = await file.readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return message("تعذر قراءة الصورة");
    setState(() {
      selected = file;
      isVideo = false;
      source = img.copyResize(decoded, width: decoded.width > 1800 ? 1800 : null);
      result = img.copyImage(source!);
    });
  }

  Future<void> pickVideo() async {
    final file = await picker.pickVideo(source: ImageSource.gallery);
    if (file == null) return;
    await video?.dispose();
    final controller = VideoPlayerController.file(File(file.path));
    await controller.initialize();
    setState(() {
      selected = file;
      isVideo = true;
      video = controller;
      source = null;
      result = null;
    });
  }

  void renderImage() {
    if (source == null) return;
    img.Image value = img.copyImage(source!);
    if (rotation != 0) value = img.copyRotate(value, angle: rotation);
    if (flipped) value = img.flipHorizontal(value);
    if (brightness != 0 || contrast != 1) {
      value = img.adjustColor(value, brightness: brightness, contrast: contrast);
    }
    if (saturation != 1) value = img.adjustColor(value, saturation: saturation);
    if (hue != 0) value = img.adjustColor(value, hue: hue);
    if (blur > 0) value = img.gaussianBlur(value, radius: blur.round());

    switch (filter) {
      case "سينمائي":
        value = img.adjustColor(value, contrast: 1.12, saturation: 0.78);
        break;
      case "ذهبي":
        value = img.sepia(value);
        break;
      case "أبيض وأسود":
        value = img.grayscale(value);
        break;
      case "حيوي":
        value = img.adjustColor(value, contrast: 1.08, saturation: 1.45);
        break;
      case "ناعم":
        value = img.adjustColor(value, brightness: 0.08, contrast: 0.82, saturation: 0.82);
        break;
    }

    if (overlayText.isNotEmpty) {
      img.drawString(
        value,
        overlayText,
        font: img.arial48,
        x: value.width ~/ 2,
        y: (value.height * 0.82).round(),
        color: img.ColorRgb8(textColor.red, textColor.green, textColor.blue),
        align: img.TextAlignment.center,
      );
    }
    setState(() => result = value);
  }

  Future<void> exportImage() async {
    if (result == null) return message("اختر صورة أولًا");
    final bytes = Uint8List.fromList(img.encodePng(result!));
    final directory = await getApplicationDocumentsDirectory();
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final file = File("${directory.path}/nova_$stamp.png");
    await file.writeAsBytes(bytes);
    await Share.shareXFiles([XFile(file.path)], text: "تم التصدير من NOVA Studio");
  }

  Future<void> exportVideo() async {
    if (selected == null || !isVideo) return message("اختر فيديو أولًا");
    final directory = await getApplicationDocumentsDirectory();
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final file = File("${directory.path}/nova_$stamp.mp4");
    await File(selected!.path).copy(file.path);
    await Share.shareXFiles([XFile(file.path)], text: "تم التصدير من NOVA Studio");
  }

  void message(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  void resetProject() {
    video?.pause();
    setState(() {
      selected = null;
      isVideo = false;
      source = null;
      result = null;
      brightness = 0;
      contrast = 1;
      saturation = 1;
      hue = 0;
      blur = 0;
      filter = "طبيعي";
      overlayText = "";
      rotation = 0;
      flipped = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 760;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("NOVA Studio", style: TextStyle(fontWeight: FontWeight.w800)),
          actions: [
            IconButton(onPressed: resetProject, tooltip: "مشروع جديد", icon: const Icon(Icons.add)),
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: FilledButton.icon(
                onPressed: selected == null
                    ? () => message("استورد صورة أو فيديو")
                    : (isVideo ? exportVideo : exportImage),
                icon: const Icon(Icons.download),
                label: const Text("تصدير"),
              ),
            ),
          ],
        ),
        body: Row(
          children: [
            if (wide) SizedBox(width: 76, child: toolRail(false)),
            Expanded(
              child: Column(
                children: [
                  Expanded(child: preview()),
                  SizedBox(height: 128, child: timeline()),
                ],
              ),
            ),
            if (wide) SizedBox(width: 280, child: inspector()),
          ],
        ),
        bottomNavigationBar:
            wide ? null : SizedBox(height: 72, child: toolRail(true)),
      ),
    );
  }

  Widget preview() {
    if (selected == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(
              radius: 38,
              backgroundColor: Color(0xff6654d9),
              child: Icon(Icons.auto_awesome, size: 34),
            ),
            const SizedBox(height: 16),
            const Text(
              "أنشئ شيئًا مذهلاً",
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: pickImage,
              icon: const Icon(Icons.image),
              label: const Text("استيراد صورة"),
            ),
            TextButton.icon(
              onPressed: pickVideo,
              icon: const Icon(Icons.movie),
              label: const Text("استيراد فيديو"),
            ),
          ],
        ),
      );
    }
    if (isVideo && video != null && video!.value.isInitialized) {
      return Center(
        child: AspectRatio(
          aspectRatio: video!.value.aspectRatio,
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              VideoPlayer(video!),
              VideoProgressIndicator(video!, allowScrubbing: true),
            ],
          ),
        ),
      );
    }
    if (result == null) return const SizedBox();
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Image.memory(
          Uint8List.fromList(img.encodePng(result!)),
          fit: BoxFit.contain,
        ),
      ),
    );
  }

  Widget toolRail(bool horizontal) {
    final tools = [
      (Icons.photo_library, "الوسائط"),
      (Icons.tune, "التعديل"),
      (Icons.auto_awesome, "الفلاتر"),
      (Icons.text_fields, "النص"),
      (Icons.crop, "القص"),
      (Icons.graphic_eq, "الصوت"),
    ];
    final buttons = List.generate(tools.length, (index) {
      final active = index == toolIndex;
      return InkWell(
        onTap: () => setState(() => toolIndex = index),
        child: SizedBox(
          width: horizontal ? 52 : 64,
          height: horizontal ? 58 : 64,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                tools[index].$1,
                color: active
                    ? const Color(0xff9a8cff)
                    : const Color(0xff8b8f9b),
              ),
              const SizedBox(height: 4),
              Text(tools[index].$2, style: const TextStyle(fontSize: 9)),
            ],
          ),
        ),
      );
    });
    return Container(
      color: const Color(0xff0d0e12),
      child: horizontal
          ? Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: buttons,
            )
          : ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: buttons,
            ),
    );
  }

  Widget inspector() {
    final titles = ["الوسائط", "التعديل", "الفلاتر", "النص", "القص", "الصوت"];
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xff111318),
        border: Border(left: BorderSide(color: Color(0xff262933))),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            titles[toolIndex],
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          if (toolIndex == 0) ...[
            FilledButton.icon(
              onPressed: pickImage,
              icon: const Icon(Icons.image),
              label: const Text("صورة"),
            ),
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
              onPressed: pickVideo,
              icon: const Icon(Icons.movie),
              label: const Text("فيديو"),
            ),
          ] else if (toolIndex == 1) ...[
            slider("السطوع", brightness, -0.5, 0.5, (value) {
              setState(() => brightness = value);
              renderImage();
            }),
            slider("التباين", contrast, 0.5, 1.8, (value) {
              setState(() => contrast = value);
              renderImage();
            }),
            slider("تشبع الألوان", saturation, 0, 2, (value) {
              setState(() => saturation = value);
              renderImage();
            }),
            slider("درجة اللون", hue, -180, 180, (value) {
              setState(() => hue = value);
              renderImage();
            }),
            slider("الضبابية", blur, 0, 12, (value) {
              setState(() => blur = value);
              renderImage();
            }),
          ] else if (toolIndex == 2)
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                "طبيعي",
                "سينمائي",
                "ذهبي",
                "أبيض وأسود",
                "حيوي",
                "ناعم",
              ].map((name) => ChoiceChip(
                    label: Text(name),
                    selected: filter == name,
                    onSelected: (_) {
                      setState(() => filter = name);
                      renderImage();
                    },
                  )).toList(),
            )
          else if (toolIndex == 3) ...[
            TextField(
              onChanged: (value) {
                setState(() => overlayText = value);
                renderImage();
              },
              decoration: const InputDecoration(hintText: "اكتب نصًا عربيًا"),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                Colors.white,
                Colors.black,
                const Color(0xff9182ff),
                const Color(0xfff3c969),
              ].map((color) => GestureDetector(
                    onTap: () {
                      setState(() => textColor = color);
                      renderImage();
                    },
                    child: CircleAvatar(radius: 16, backgroundColor: color),
                  )).toList(),
            ),
          ] else if (toolIndex == 4) ...[
            FilledButton.icon(
              onPressed: () {
                setState(() => rotation = (rotation + 90) % 360);
                renderImage();
              },
              icon: const Icon(Icons.rotate_90_degrees_ccw),
              label: const Text("تدوير"),
            ),
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
              onPressed: () {
                setState(() => flipped = !flipped);
                renderImage();
              },
              icon: const Icon(Icons.flip),
              label: const Text("انعكاس"),
            ),
          ] else
            const Text("استورد فيديو للوصول إلى تحكم التشغيل."),
        ],
      ),
    );
  }

  Widget slider(
    String label,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 10)),
            Text(
              value.toStringAsFixed(2),
              style: const TextStyle(fontSize: 9),
            ),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget timeline() {
    final position = video?.value.position ?? Duration.zero;
    final duration = video?.value.duration ?? Duration.zero;
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xff101116),
        border: Border(top: BorderSide(color: Color(0xff262933))),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                onPressed: video == null
                    ? null
                    : () => video!.seekTo(Duration.zero),
                icon: const Icon(Icons.skip_previous),
              ),
              IconButton(
                onPressed: video == null
                    ? null
                    : () => setState(
                          () => video!.value.isPlaying
                              ? video!.pause()
                              : video!.play(),
                        ),
                icon: Icon(
                  video?.value.isPlaying == true
                      ? Icons.pause
                      : Icons.play_arrow,
                ),
              ),
              IconButton(
                onPressed: video == null
                    ? null
                    : () => video!.seekTo(duration),
                icon: const Icon(Icons.skip_next),
              ),
              const SizedBox(width: 8),
              Text("${position.inSeconds}s / ${duration.inSeconds}s"),
            ],
          ),
          Expanded(
            child: Container(
              margin: const EdgeInsets.fromLTRB(62, 5, 62, 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xff24213a),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xff403a70)),
              ),
              child: Text(
                selected?.name ?? "لا توجد وسائط",
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
