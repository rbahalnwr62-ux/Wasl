import "dart:async";
import "dart:convert";
import "dart:io";
import "dart:isolate";
import "dart:typed_data";
import "dart:ui" as ui;

import "package:flutter/material.dart";
import "package:gal/gal.dart";
import "package:image/image.dart" as img;
import "package:image_picker/image_picker.dart";
import "package:path_provider/path_provider.dart";
import "package:share_plus/share_plus.dart";
import "package:shared_preferences/shared_preferences.dart";
import "package:video_trimmer/video_trimmer.dart";
import "timeline/timeline_models.dart";
import "timeline/timeline_panel.dart";
import "timeline/video_export_service.dart";
import "timeline/image_effects.dart";
import "timeline/color_adjustments.dart";
import "creative_studio.dart";


img.Image _decodeAndResizeImage(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null || decoded.width < 1 || decoded.height < 1) {
    throw const FormatException("صيغة الصورة غير مدعومة أو أبعادها غير صالحة");
  }
  if (decoded.width > 2400 || decoded.height > 2400) {
    return img.copyResize(decoded,
      width: decoded.width >= decoded.height ? 2400 : null,
      height: decoded.height > decoded.width ? 2400 : null);
  }
  return decoded;
}

img.Image _renderImageInBackground(
  img.Image source, {
  required int rotation,
  required bool flipped,
  required bool flipVertical,
  required String cropRatio,
  required double brightness,
  required double contrast,
  required double saturation,
  required double hue,
  required double blur,
  required String filter,
  required Map<String, double> colorGrade,
}) {
  var value = source.clone();
  if (rotation != 0) value = img.copyRotate(value, angle: rotation);
  if (flipped) value = img.flipHorizontal(value);
  if (flipVertical) value = img.flipVertical(value);
  final ratio = switch (cropRatio) {
    "1:1" => 1.0,
    "9:16" => 9 / 16,
    "16:9" => 16 / 9,
    "4:5" => 4 / 5,
    _ => 0.0,
  };
  if (ratio > 0) {
    final currentRatio = value.width / value.height;
    if ((currentRatio - ratio).abs() >= 0.005) {
      if (currentRatio > ratio) {
        final width = (value.height * ratio).round();
        value = img.copyCrop(value, x: (value.width - width) ~/ 2, y: 0,
          width: width, height: value.height);
      } else {
        final height = (value.width / ratio).round();
        value = img.copyCrop(value, x: 0, y: (value.height - height) ~/ 2,
          width: value.width, height: height);
      }
    }
  }
  if (brightness != 0 || contrast != 1) {
    value = img.adjustColor(value, brightness: brightness, contrast: contrast);
  }
  if (saturation != 1) value = img.adjustColor(value, saturation: saturation);
  if (hue != 0) value = img.adjustColor(value, hue: hue);
  if (blur > 0) value = img.gaussianBlur(value, radius: blur.round());
  final look = switch (filter) {
    "سينمائي" => NovaLook.cinematic,
    "ذهبي" => NovaLook.sepia,
    "أبيض وأسود" => NovaLook.monochrome,
    "حيوي" => NovaLook.vivid,
    "ناعم" => NovaLook.soft,
    "درامي" => NovaLook.dramatic,
    "باهت" => NovaLook.faded,
    "دافئ" => NovaLook.warm,
    "بارد" => NovaLook.cool,
    "Vintage" => NovaLook.vintage,
    "Portrait" => NovaLook.portrait,
    "Landscape" => NovaLook.landscape,
    "Night" => NovaLook.night,
    "Film" => NovaLook.film,
    _ => NovaLook.natural,
  };
  value = applyNovaLook(value, look);
  value = applyColorGrade(value, ColorGradeSettings.fromJson(
    Map<String, dynamic>.from(colorGrade)));
  if (value.width < 1 || value.height < 1) {
    throw StateError("نتيجة التعديل لها أبعاد غير صالحة");
  }
  return value;
}


/// Keep Isolate.run closures at library scope so they capture only the
/// plain data arguments, never a State/BuildContext/Flutter binding.
Future<img.Image> _decodeImageOnIsolate(Uint8List bytes) =>
    Isolate.run(() => _decodeAndResizeImage(bytes));

Future<img.Image> _renderImageOnIsolate(
  img.Image source, {
  required int rotation,
  required bool flipped,
  required bool flipVertical,
  required String cropRatio,
  required double brightness,
  required double contrast,
  required double saturation,
  required double hue,
  required double blur,
  required String filter,
  required Map<String, double> colorGrade,
}) => Isolate.run(() => _renderImageInBackground(
  source,
  rotation: rotation,
  flipped: flipped,
  flipVertical: flipVertical,
  cropRatio: cropRatio,
  brightness: brightness,
  contrast: contrast,
  saturation: saturation,
  hue: hue,
  blur: blur,
  filter: filter,
  colorGrade: colorGrade,
));

void main() => runApp(const NovaApp());

class NovaApp extends StatefulWidget {
  const NovaApp({super.key});
  @override
  State<NovaApp> createState() => _NovaAppState();
}

class _NovaAppState extends State<NovaApp> {
  ThemeMode _themeMode = ThemeMode.dark;

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _themeMode = prefs.getString("nova.themeMode") == "light" ? ThemeMode.light : ThemeMode.dark);
  }

  Future<void> _setTheme(ThemeMode mode) async {
    setState(() => _themeMode = mode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("nova.themeMode", mode == ThemeMode.light ? "light" : "dark");
  }

  ThemeData _buildTheme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(seedColor: const Color(0xff8878fa), brightness: brightness,
      surface: dark ? const Color(0xff111318) : const Color(0xfff7f6fc));
    return ThemeData(
      useMaterial3: true, brightness: brightness, colorScheme: scheme,
      scaffoldBackgroundColor: dark ? const Color(0xff090a0d) : const Color(0xfff4f3f9),
      appBarTheme: AppBarTheme(backgroundColor: dark ? const Color(0xff090a0d) : const Color(0xfff4f3f9),
        foregroundColor: dark ? Colors.white : const Color(0xff171525)),
      navigationBarTheme: NavigationBarThemeData(backgroundColor: dark ? const Color(0xff101116) : Colors.white),
      inputDecorationTheme: InputDecorationTheme(filled: true,
        fillColor: dark ? const Color(0xff1b1d26) : const Color(0xffebe9f3),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)),
    );
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false, title: "NOVA Studio",
    theme: _buildTheme(Brightness.light), darkTheme: _buildTheme(Brightness.dark),
    themeMode: _themeMode,
    home: NovaHome(themeMode: _themeMode, onThemeModeChanged: _setTheme),
  );
}

class _ProjectRecord {
  const _ProjectRecord({
    required this.path,
    required this.name,
    required this.isVideo,
    required this.savedAt,
  });

  final String path;
  final String name;
  final bool isVideo;
  final int savedAt;

  Map<String, Object> toJson() => {
        "path": path,
        "name": name,
        "isVideo": isVideo,
        "savedAt": savedAt,
      };

  factory _ProjectRecord.fromJson(Map<String, dynamic> json) => _ProjectRecord(
        path: json["path"] as String,
        name: json["name"] as String,
        isVideo: json["isVideo"] as bool,
        savedAt: json["savedAt"] as int,
      );
}

class _ProjectStore {
  static const _recentKey = "nova.recent.v1";

  Future<List<_ProjectRecord>> readRecent() async {
    final preferences = await SharedPreferences.getInstance();
    final encoded = preferences.getString(_recentKey);
    if (encoded == null) return [];
    try {
      final values = jsonDecode(encoded) as List<dynamic>;
      return values
          .map((value) =>
              _ProjectRecord.fromJson(value as Map<String, dynamic>))
          .where((project) => File(project.path).existsSync())
          .toList();
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  Future<_ProjectRecord> importFile(XFile file, bool isVideo) async {
    final directory = await getApplicationDocumentsDirectory();
    final projectDirectory =
        Directory("${directory.path}${Platform.pathSeparator}nova_projects");
    await projectDirectory.create(recursive: true);
    final originalName = file.name;
    final suffix = originalName.contains(".")
        ? originalName.substring(originalName.lastIndexOf("."))
        : (isVideo ? ".mp4" : ".jpg");
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final safeName = originalName
        .replaceAll(RegExp(r"[^\p{L}\p{N}._-]", unicode: true), "_");
    final destination = File(
      "${projectDirectory.path}${Platform.pathSeparator}$stamp-$safeName",
    );
    if (await File(file.path).exists()) {
      await File(file.path).copy(destination.path);
    } else {
      await destination.writeAsBytes(await file.readAsBytes());
    }
    return _ProjectRecord(
      path: destination.path,
      name: safeName.isEmpty ? "nova_$stamp$suffix" : safeName,
      isVideo: isVideo,
      savedAt: stamp,
    );
  }

  Future<void> remember(_ProjectRecord record) async {
    final preferences = await SharedPreferences.getInstance();
    final entries = await readRecent();
    entries.removeWhere((item) => item.path == record.path);
    entries.insert(0, record);
    final json = jsonEncode(entries.take(12).map((item) => item.toJson()).toList());
    await preferences.setString(_recentKey, json);
  }

  Future<_ProjectRecord> rename(_ProjectRecord record, String name) async {
    final updated = _ProjectRecord(
      path: record.path,
      name: name.trim(),
      isVideo: record.isVideo,
      savedAt: record.savedAt,
    );
    final preferences = await SharedPreferences.getInstance();
    final entries = await readRecent();
    final next = entries.map((item) => item.path == record.path ? updated : item).toList();
    await preferences.setString(
      _recentKey,
      jsonEncode(next.map((item) => item.toJson()).toList()),
    );
    return updated;
  }

  Future<void> remove(_ProjectRecord record) async {
    final preferences = await SharedPreferences.getInstance();
    final entries = await readRecent();
    entries.removeWhere((item) => item.path == record.path);
    await preferences.setString(
      _recentKey,
      jsonEncode(entries.map((item) => item.toJson()).toList()),
    );
    final file = File(record.path);
    if (await file.exists()) await file.delete();
  }
}

class NovaHome extends StatefulWidget {
  const NovaHome({super.key, required this.themeMode, required this.onThemeModeChanged});
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  State<NovaHome> createState() => _NovaHomeState();
}

class _NovaHomeState extends State<NovaHome> {
  final _picker = ImagePicker();
  final _store = _ProjectStore();
  List<_ProjectRecord> _recent = [];
  int _tab = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadRecent();
  }

  Future<void> _loadRecent() async {
    final projects = await _store.readRecent();
    if (!mounted) return;
    setState(() {
      _recent = projects;
      _loading = false;
    });
  }

  Future<void> _createProject(bool isVideo) async {
    try {
      final file = isVideo
          ? await _picker.pickVideo(source: ImageSource.gallery)
          : await _picker.pickImage(source: ImageSource.gallery);
      if (file == null || !mounted) return;
      final record = await _store.importFile(file, isVideo);
      await _store.remember(record);
      if (!mounted) return;
      setState(() => _recent = [record, ..._recent.where((item) => item.path != record.path)]);
      await _openProject(record);
    } on Exception catch (error) {
      _showMessage("تعذر استيراد الملف: $error");
    }
  }

  Future<void> _openProject(_ProjectRecord project) async {
    if (!File(project.path).existsSync()) {
      _showMessage("الملف الأصلي لم يعد موجودًا على الجهاز");
      await _loadRecent();
      return;
    }
    await Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 320),
        pageBuilder: (context, animation, secondaryAnimation) => NovaEditor(
          project: project,
          onProjectImported: (entry) {
            _store.remember(entry);
            if (mounted) setState(() => _recent = [entry, ..._recent.where((item) => item.path != entry.path)]);
          },
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curve = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: curve,
            child: SlideTransition(
              position: Tween<Offset>(begin: const Offset(0.04, 0), end: Offset.zero)
                  .animate(curve),
              child: child,
            ),
          );
        },
      ),
    );
    if (mounted) _loadRecent();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: _tab == 0 ? _homePage() : _projectsPage(),
          ),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (index) => setState(() => _tab = index),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: "الرئيسية"),
            NavigationDestination(icon: Icon(Icons.folder_open_outlined), selectedIcon: Icon(Icons.folder_rounded), label: "مشاريعي"),
          ],
        ),
      ),
    );
  }

  Widget _homePage() => CustomScrollView(
        key: const ValueKey("home"),
        slivers: [
          SliverToBoxAdapter(child: _homeHeader()),
          SliverToBoxAdapter(child: _heroCard()),
          SliverToBoxAdapter(child: _sectionHeader("ابدأ مشروعًا جديدًا", "اختر نوع الوسائط")),
          SliverToBoxAdapter(child: _createCards()),
          SliverToBoxAdapter(child: _sectionHeader("استوديو الإبداع", "الذكاء الاصطناعي • القوالب • الكولاج")),
          SliverToBoxAdapter(child: _creativeStudioCard()),
          SliverToBoxAdapter(child: _sectionHeader("تابع من حيث توقفت", "المشاريع الأخيرة")),
          SliverToBoxAdapter(child: _recentStrip()),
          SliverToBoxAdapter(child: _featureGrid()),
          const SliverToBoxAdapter(child: SizedBox(height: 22)),
        ],
      );

  Widget _homeHeader() => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
        child: Row(
          children: [
            const _NovaLogo(size: 42),
            const SizedBox(width: 11),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("NOVA", style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2)),
                  Text("استوديو الإبداع", style: TextStyle(color: Color(0xff9397a5), fontSize: 10)),
                ],
              ),
            ),
            IconButton(
              tooltip: "الإعدادات",
              onPressed: _openSettings,
              icon: const Icon(Icons.settings_outlined),
            ),
          ],
        ),
      );

  Widget _heroCard() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Container(
          height: 204,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: const LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [Color(0xff38345c), Color(0xff171822), Color(0xff111318)],
            ),
            border: Border.all(color: const Color(0xff8172ef).withValues(alpha: 0.24)),
          ),
          child: Stack(
            children: [
              Positioned(left: -30, top: -60, child: Container(width: 200, height: 200, decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xff927fff).withValues(alpha: 0.08)))),
              Padding(
                padding: const EdgeInsets.all(21),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.auto_awesome, color: Color(0xffc2b9ff), size: 16),
                        SizedBox(width: 6),
                        Text("مساحتك الإبداعية", style: TextStyle(color: Color(0xffc7c1f3), fontSize: 11)),
                      ],
                    ),
                    const Spacer(),
                    const Text("حوّل لحظاتك\nإلى حكاية.", style: TextStyle(color: Colors.white, fontSize: 27, height: 1.24, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    const Text("صور أجمل. فيديوهات تحكي.", style: TextStyle(color: Color(0xffb3b0c4), fontSize: 11)),
                    const Spacer(),
                    FilledButton(
                      onPressed: () => _createProject(false),
                      child: const Row(mainAxisSize: MainAxisSize.min, children: [Text("ابدأ التحرير"), SizedBox(width: 9), Icon(Icons.arrow_back_rounded, size: 16)]),
                    ),
                  ],
                ),
              ),
              Positioned(left: 23, top: 24, child: Icon(Icons.auto_fix_high_rounded, size: 48, color: const Color(0xffc4baff).withValues(alpha: 0.72))),
            ],
          ),
        ),
      );

  Widget _sectionHeader(String title, String subtitle) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
            Text(subtitle, style: const TextStyle(fontSize: 11, color: Color(0xff858a97))),
          ],
        ),
      );

  Widget _createCards() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Row(
          children: [
            Expanded(child: _CreateCard(icon: Icons.image_outlined, title: "تحرير صورة", detail: "فلاتر • نص • تحسين", tint: const Color(0xff8878fa), onTap: () => _createProject(false))),
            const SizedBox(width: 10),
            Expanded(child: _CreateCard(icon: Icons.movie_creation_outlined, title: "تحرير فيديو", detail: "قص • معاينة • حفظ", tint: const Color(0xff51cdbf), onTap: () => _createProject(true))),
          ],
        ),
      );


  Widget _creativeStudioCard() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Row(children: [
                Icon(Icons.auto_awesome, color: Color(0xffa99cff)),
                SizedBox(width: 8),
                Expanded(child: Text("AI Studio", style: TextStyle(fontWeight: FontWeight.w800))),
                Text("جديد", style: TextStyle(fontSize: 10, color: Color(0xff61cdbd))),
              ]),
              const SizedBox(height: 5),
              const Text("تحسين صور بمساعدة تلقائية، قوالب جاهزة، وتصميم كولاج متعدد الصور.",
                style: TextStyle(fontSize: 10, color: Color(0xff9297a4))),
              const SizedBox(height: 12),
              SizedBox(width: double.infinity, child: FilledButton.icon(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const CreativeStudioScreen())),
                icon: const Icon(Icons.open_in_new, size: 17),
                label: const Text("فتح استوديو الإبداع"),
              )),
            ]),
          ),
        ),
      );

  Widget _recentStrip() {
    if (_loading) return const SizedBox(height: 82, child: Center(child: CircularProgressIndicator()));
    if (_recent.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Container(
          height: 84,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: const Color(0xff111318), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xff252833))),
          child: const Text("ستظهر أعمالك هنا بعد أول مشروع", style: TextStyle(color: Color(0xff858a97), fontSize: 11)),
        ),
      );
    }
    return SizedBox(
      height: 112,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        scrollDirection: Axis.horizontal,
        itemCount: _recent.length,
        separatorBuilder: (_, __) => const SizedBox(width: 9),
        itemBuilder: (context, index) {
          final project = _recent[index];
          return InkWell(
            onTap: () => _openProject(project),
            borderRadius: BorderRadius.circular(15),
            child: Container(
              width: 178,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(color: const Color(0xff15171e), borderRadius: BorderRadius.circular(15), border: Border.all(color: const Color(0xff292c36))),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(project.isVideo ? Icons.movie_outlined : Icons.image_outlined, color: project.isVideo ? const Color(0xff61d4c7) : const Color(0xffa497ff)),
                  Text(project.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600)),
                  Text(_relativeDate(project.savedAt), style: const TextStyle(fontSize: 9, color: Color(0xff858a97))),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _featureGrid() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Column(
          children: [
            _FeatureRow(icon: Icons.offline_bolt_outlined, title: "خصوصية أولًا", detail: "ملفاتك تبقى على جهازك"),
            _FeatureRow(icon: Icons.high_quality_outlined, title: "تصدير واضح", detail: "احفظ وشارك بجودة عالية"),
            _FeatureRow(icon: Icons.touch_app_outlined, title: "مصمم للموبايل", detail: "تحكم سهل بيد واحدة"),
          ],
        ),
      );

  Widget _projectsPage() => CustomScrollView(
        key: const ValueKey("projects"),
        slivers: [
          SliverToBoxAdapter(child: _homeHeader()),
          const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.fromLTRB(20, 8, 20, 16), child: Text("مشاريعي", style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800)))),
          if (_recent.isEmpty)
            const SliverFillRemaining(child: Center(child: Text("ابدأ مشروعًا جديدًا لتجده هنا", style: TextStyle(color: Color(0xff969ba8)))))
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              sliver: SliverList.separated(
                itemCount: _recent.length,
                separatorBuilder: (_, __) => const SizedBox(height: 9),
                itemBuilder: (context, index) {
                  final project = _recent[index];
                  return ListTile(
                    tileColor: const Color(0xff14161c),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    leading: Icon(project.isVideo ? Icons.movie_outlined : Icons.image_outlined, color: const Color(0xff9a8cff)),
                    title: Text(project.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(_relativeDate(project.savedAt)),
                    trailing: PopupMenuButton<String>(
                      tooltip: "إدارة المشروع",
                      onSelected: (action) async {
                        if (action == "rename") {
                          final controller = TextEditingController(text: project.name);
                          final name = await showDialog<String>(
                            context: context,
                            builder: (dialogContext) => AlertDialog(
                              title: const Text("إعادة تسمية المشروع"),
                              content: TextField(
                                controller: controller,
                                autofocus: true,
                                maxLength: 60,
                                decoration: const InputDecoration(hintText: "اسم المشروع"),
                              ),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text("إلغاء")),
                                FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text), child: const Text("حفظ")),
                              ],
                            ),
                          );
                          controller.dispose();
                          if (name == null || name.trim().isEmpty || !mounted) return;
                          final updated = await _store.rename(project, name);
                          if (mounted) setState(() {
                            _recent = _recent.map((item) => item.path == project.path ? updated : item).toList();
                          });
                        } else if (action == "delete") {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (dialogContext) => AlertDialog(
                              title: const Text("حذف المشروع؟"),
                              content: const Text("سيُحذف الملف المحفوظ من مساحة NOVA على هذا الجهاز."),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text("إلغاء")),
                                FilledButton(
                                  style: FilledButton.styleFrom(backgroundColor: const Color(0xffa83e4b)),
                                  onPressed: () => Navigator.pop(dialogContext, true),
                                  child: const Text("حذف"),
                                ),
                              ],
                            ),
                          );
                          if (confirmed != true) return;
                          await _store.remove(project);
                          if (mounted) setState(() => _recent.removeWhere((item) => item.path == project.path));
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(value: "rename", child: Text("إعادة تسمية")),
                        PopupMenuItem(value: "delete", child: Text("حذف المشروع")),
                      ],
                    ),
                    onTap: () => _openProject(project),
                  );
                },
              ),
            ),
        ],
      );

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            appBar: AppBar(title: const Text("الإعدادات")),
            body: _settingsPage(),
          ),
        ),
      ),
    );
  }

  Widget _settingsPage() => ListView(
        key: const ValueKey("settings"),
        padding: const EdgeInsets.all(20),
        children: [
          const Text("خصص تجربة NOVA Studio كما تحب",
              style: TextStyle(color: Color(0xff858a97), fontSize: 14)),
          const SizedBox(height: 22),
          Card(child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Row(children: [Icon(Icons.palette_outlined), SizedBox(width: 10), Text("المظهر", style: TextStyle(fontWeight: FontWeight.w700))]),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(child: _ThemeChoice(icon: Icons.dark_mode_outlined, label: "ليلي",
                  selected: widget.themeMode == ThemeMode.dark, onTap: () => widget.onThemeModeChanged(ThemeMode.dark))),
                const SizedBox(width: 10),
                Expanded(child: _ThemeChoice(icon: Icons.light_mode_outlined, label: "نهاري",
                  selected: widget.themeMode == ThemeMode.light, onTap: () => widget.onThemeModeChanged(ThemeMode.light))),
              ]),
            ]),
          )),
          const SizedBox(height: 22),
          const Text("مزايا NOVA", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          const _FeatureRow(icon: Icons.auto_awesome, title: "تحرير إبداعي",
              detail: "فلاتر وتأثيرات وتعديلات قابلة للتراجع والإعادة"),
          const _FeatureRow(icon: Icons.text_fields, title: "أدوات النص",
              detail: "تنسيق النص والألوان والخلفيات والخطوط"),
          const _FeatureRow(icon: Icons.compare, title: "مقارنة قبل وبعد",
              detail: "اضغط مطولاً على المعاينة لمقارنة الأصل بالتعديل"),
          const _FeatureRow(icon: Icons.folder_copy_outlined, title: "إدارة المشاريع",
              detail: "استيراد المشاريع وإعادة تسميتها وحذفها"),
          const _FeatureRow(icon: Icons.high_quality_outlined, title: "تصدير الصور",
              detail: "حفظ بصيغ PNG وJPEG ومشاركة النتيجة"),
          const _FeatureRow(icon: Icons.shield_outlined, title: "خصوصية الملفات",
              detail: "تُحفظ المشاريع محلياً داخل مساحة التطبيق على جهازك"),
          const SizedBox(height: 18),
          const Text("حول NOVA Studio",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          const Card(
            child: ListTile(
              leading: Icon(Icons.info_outline_rounded),
              title: Text("NOVA Studio"),
              subtitle: Text("استوديو لتحرير الصور والفيديو مع أدوات إبداعية محلية."),
            ),
          ),
          const Card(
            child: ListTile(
              leading: Icon(Icons.tag_rounded),
              title: Text("رقم الإصدار"),
              subtitle: Text("الإصدار 1.1.0 • Build 2"),
            ),
          ),
          const SizedBox(height: 18),
          const Center(child: Text("NOVA STUDIO  •  CREATE WITHOUT LIMITS",
            style: TextStyle(fontSize: 10, letterSpacing: 1.2, color: Color(0xff858a97)))),
        ],
      );

  String _relativeDate(int timestamp) {
    final age = DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(timestamp));
    if (age.inMinutes < 1) return "الآن";
    if (age.inHours < 1) return "قبل ${age.inMinutes} د";
    if (age.inDays < 1) return "قبل ${age.inHours} س";
    return "قبل ${age.inDays} ي";
  }
}

class _ThemeChoice extends StatelessWidget {
  const _ThemeChoice({required this.icon, required this.label, required this.selected, required this.onTap});
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onTap,
    style: OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(vertical: 15),
      backgroundColor: selected ? Theme.of(context).colorScheme.primaryContainer : null,
      side: BorderSide(color: selected ? Theme.of(context).colorScheme.primary : Theme.of(context).dividerColor),
    ),
    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(icon, size: 18), const SizedBox(width: 8), Text(label),
    ]),
  );
}

class _CreateCard extends StatelessWidget {
  const _CreateCard({required this.icon, required this.title, required this.detail, required this.tint, required this.onTap});
  final IconData icon;
  final String title;
  final String detail;
  final Color tint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 102,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: const Color(0xff14161d), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xff292c36))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: tint),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)), const SizedBox(height: 4), Text(detail, style: const TextStyle(fontSize: 11, color: Color(0xffc0c3cf)))]),
            ],
          ),
        ),
      );
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({required this.icon, required this.title, required this.detail});
  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Row(children: [Icon(icon, color: const Color(0xff9a8cff), size: 19), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)), const SizedBox(height: 3), Text(detail, style: const TextStyle(fontSize: 12, color: Color(0xff858a97)))]))]),
      );
}

class _NovaLogo extends StatelessWidget {
  const _NovaLogo({this.size = 40});
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(size * 0.28), gradient: const LinearGradient(colors: [Color(0xffa18fff), Color(0xff6554d9)])),
        alignment: Alignment.center,
        child: Text("N", style: TextStyle(fontSize: size * 0.52, fontWeight: FontWeight.w900)),
      );
}

class _EditSnapshot {
      const _EditSnapshot({
        required this.brightness,
        required this.contrast,
        required this.saturation,
        required this.hue,
        required this.blur,
        required this.rotation,
        required this.flipped,
        required this.flipVertical,
        required this.cropRatio,
        required this.filter,
        required this.overlayText,
        required this.textColor,
        required this.textSize,
        required this.textBold,
        required this.textItalic,
        required this.textBackground,
        required this.textFont,
        required this.colorGrade,
      });

      final double brightness;
      final double contrast;
      final double saturation;
      final double hue;
      final double blur;
      final int rotation;
      final bool flipped;
      final bool flipVertical;
      final String cropRatio;
      final String filter;
      final String overlayText;
      final Color textColor;
      final double textSize;
      final bool textBold;
      final bool textItalic;
      final bool textBackground;
      final String textFont;
      final ColorGradeSettings colorGrade;
}

class NovaEditor extends StatefulWidget {
  const NovaEditor({super.key, required this.project, required this.onProjectImported});
  final _ProjectRecord project;
  final ValueChanged<_ProjectRecord> onProjectImported;

  @override
  State<NovaEditor> createState() => _NovaEditorState();
}

class _NovaEditorState extends State<NovaEditor> {
  final picker = ImagePicker();
  final trimmer = Trimmer();
  XFile? selected;
  bool isVideo = false;
  img.Image? source;
  img.Image? result;
  String? renderError;
  bool loadingMedia = true;
  bool exporting = false;
  bool comparingOriginal = false;
  bool playingTrim = false;
  double trimStart = 0;
  double trimEnd = 0;
  double playbackSpeed = 1;
  double volume = 1;
  double brightness = 0;
  double contrast = 1;
  double saturation = 1;
  double hue = 0;
  double blur = 0;
  int rotation = 0;
  bool flipped = false;
  bool flipVertical = false;
  String cropRatio = "حر";
  String filter = "طبيعي";
  ColorGradeSettings colorGrade = const ColorGradeSettings();
  String overlayText = "";
  Color textColor = Colors.white;
  double textSize = 48;
  bool textBold = true;
  bool textItalic = false;
  bool textBackground = false;
  String textFont = "افتراضي";
  int toolIndex = 0;
  final List<_EditSnapshot> undoStack = [];
  final List<_EditSnapshot> redoStack = [];
  Timer? _renderDebounce;
  int _renderGeneration = 0;
  TimelineProject? timelineProject;
  String? selectedTimelineClipId;
  int timelinePlayheadMs = 0;

  @override
  void initState() {
    super.initState();
    _loadProject(widget.project);
  }

  @override
  void dispose() {
    _renderDebounce?.cancel();
    _renderGeneration++;
    trimmer.dispose();
    super.dispose();
  }

  Future<void> _loadProject(_ProjectRecord project) async {
    _renderDebounce?.cancel();
    _renderGeneration++;
    setState(() {
      loadingMedia = true;
      comparingOriginal = false;
      renderError = null;
      source = null;
      result = null;
      brightness = 0;
      contrast = 1;
      saturation = 1;
      hue = 0;
      blur = 0;
      rotation = 0;
      flipped = false;
      flipVertical = false;
      cropRatio = "حر";
      filter = "طبيعي";
      colorGrade = const ColorGradeSettings();
      overlayText = "";
      textColor = Colors.white;
      textSize = 48;
      textBold = true;
      textItalic = false;
      textBackground = false;
      textFont = "افتراضي";
      trimStart = 0;
      trimEnd = 0;
      playingTrim = false;
    });
    try {
      selected = XFile(project.path, name: project.name);
      isVideo = project.isVideo;
      if (project.isVideo) {
        await trimmer.loadVideo(videoPath: project.path);
        final duration =
            trimmer.videoPlayerController?.value.duration.inMilliseconds ?? 0;
        if (mounted) {
          setState(() {
            trimStart = 0;
            trimEnd = duration.toDouble();
            timelineProject = _createTimelineProject(project, duration);
            timelinePlayheadMs = 0;
            selectedTimelineClipId = 'clip-primary';
          });
        }
      } else {
        final bytes = await File(project.path).readAsBytes();
        if (bytes.isEmpty) throw const FormatException("ملف الصورة فارغ");
        source = await _decodeImageOnIsolate(bytes);
        renderImage();
        if (mounted) {
          setState(() {
            timelineProject = _createTimelineProject(project, 5000);
            timelinePlayheadMs = 0;
            selectedTimelineClipId = 'clip-primary';
          });
        }
      }
    } catch (error) {
      if (mounted) setState(() => renderError = error.toString());
    } finally {
      if (mounted) setState(() => loadingMedia = false);
    }
  }


  TimelineProject _createTimelineProject(_ProjectRecord record, int durationMs) {
    final mediaKind = record.isVideo ? TrackKind.video : TrackKind.image;
    final mediaTrack = TimelineTrack(
      id: 'track-primary',
      kind: mediaKind,
      name: record.isVideo ? 'الفيديو الرئيسي' : 'الصورة',
      clips: [
        TimelineClip(
          id: 'clip-primary',
          sourcePath: record.path,
          startMs: 0,
          sourceInMs: 0,
          sourceOutMs: durationMs > 0 ? durationMs : 5000,
        ),
      ],
    );
    return TimelineProject(id: 'nova-timeline', tracks: [
      mediaTrack,
      TimelineTrack(id: 'track-overlay', kind: TrackKind.overlay, name: 'طبقات إضافية', clips: const []),
      TimelineTrack(id: 'track-text', kind: TrackKind.text, name: 'النصوص', clips: const []),
      TimelineTrack(id: 'track-audio', kind: TrackKind.audio, name: 'الصوت والموسيقى', clips: const []),
      TimelineTrack(id: 'track-effects', kind: TrackKind.effect, name: 'المؤثرات', clips: const []),
    ]);
  }

  void _seekTimeline(int milliseconds) {
    final project = timelineProject;
    if (project == null) return;
    final bounded = milliseconds.clamp(0, project.durationMs).toInt();
    setState(() {
      timelinePlayheadMs = bounded;
      timelineProject = project.copyWith(playheadMs: bounded);
    });
    if (isVideo) {
      trimmer.videoPlayerController?.seekTo(Duration(milliseconds: bounded));
    }
  }

  void _moveTimelineClip(String trackId, String clipId, int newStartMs) {
    final project = timelineProject;
    if (project == null) return;
    try {
      setState(() {
        timelineProject = project.moveClip(
          trackId: trackId,
          clipId: clipId,
          newStartMs: newStartMs,
        );
        selectedTimelineClipId = clipId;
      });
    } catch (error) {
      message('تعذر تحريك المقطع: $error');
    }
  }

  void _duplicateTimelineClip() {
    final project = timelineProject;
    final clipId = selectedTimelineClipId;
    if (project == null || clipId == null) return;
    TimelineTrack? track;
    for (final item in project.tracks) {
      if (item.clips.any((clip) => clip.id == clipId)) {
        track = item;
        break;
      }
    }
    if (track == null || track.locked) return;
    final newId = 'clip-' + DateTime.now().microsecondsSinceEpoch.toString();
    try {
      setState(() {
        timelineProject = project.duplicateClip(
          trackId: track!.id,
          clipId: clipId,
          newClipId: newId,
        );
        selectedTimelineClipId = newId;
      });
      message('تم تكرار المقطع في الخط الزمني');
    } catch (error) {
      message('تعذر تكرار المقطع: $error');
    }
  }

  void _removeTimelineClip() {
    final project = timelineProject;
    final clipId = selectedTimelineClipId;
    if (project == null || clipId == null) return;
    TimelineTrack? track;
    for (final item in project.tracks) {
      if (item.clips.any((clip) => clip.id == clipId)) {
        track = item;
        break;
      }
    }
    if (track == null || track.locked) return;
    try {
      setState(() {
        timelineProject = project.removeClip(trackId: track!.id, clipId: clipId);
        final remaining = track.clips.where((clip) => clip.id != clipId).toList();
        selectedTimelineClipId = remaining.isEmpty ? null : remaining.first.id;
      });
      message('تم حذف المقطع من المشروع دون حذف الملف الأصلي');
    } catch (error) {
      message('تعذر حذف المقطع: $error');
    }
  }

  void _splitTimelineClip() {
    final project = timelineProject;
    final clipId = selectedTimelineClipId;
    if (project == null || clipId == null) return;
    TimelineTrack? targetTrack;
    for (final track in project.tracks) {
      if (track.clips.any((clip) => clip.id == clipId)) {
        targetTrack = track;
        break;
      }
    }
    if (targetTrack == null) return;
    try {
      final newId = 'clip-' + DateTime.now().microsecondsSinceEpoch.toString();
      setState(() {
        timelineProject = project.splitClip(
          trackId: targetTrack!.id,
          clipId: clipId,
          playheadMs: timelinePlayheadMs,
          newClipId: newId,
        );
        selectedTimelineClipId = newId;
      });
      message('تم تقسيم المقطع في الخط الزمني');
    } catch (error) {
      message('لا يمكن تقسيم المقطع هنا: $error');
    }
  }

  Widget _timelineEditor() {
    final project = timelineProject;
    if (project == null) {
      return const Center(child: Text('يتم تجهيز الخط الزمني...'));
    }
    return Column(children: [
      if (isVideo && trimmer.isVideoInitialized)
        SizedBox(
          height: 34,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => _seekTimeline(0),
                icon: const Icon(Icons.skip_previous_rounded, size: 18),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: _togglePlayback,
                icon: Icon(playingTrim ? Icons.pause_rounded : Icons.play_arrow_rounded),
              ),
              Text(
                _timecode(Duration(milliseconds: timelinePlayheadMs)) +
                    ' / ' + _timecode(Duration(milliseconds: project.durationMs)),
                style: const TextStyle(fontSize: 9),
              ),
            ],
          ),
        ),
      Expanded(
        child: TimelinePanel(
          project: project,
          playheadMs: timelinePlayheadMs,
          selectedClipId: selectedTimelineClipId,
          onSeek: _seekTimeline,
          onSelectClip: (id) => setState(() => selectedTimelineClipId = id),
          onMoveClip: _moveTimelineClip,
          onSplit: _splitTimelineClip,
          onDuplicateClip: _duplicateTimelineClip,
          onRemoveClip: _removeTimelineClip,
        ),
      ),
    ]);
  }

  Future<void> _importImage() async {
    try {
      final file = await picker.pickImage(source: ImageSource.gallery);
      if (file == null) return;
      final project = await _ProjectStore().importFile(file, false);
      await _ProjectStore().remember(project);
      widget.onProjectImported(project);
      undoStack.clear();
      redoStack.clear();
      await _loadProject(project);
    } on Exception catch (error) {
      message("تعذر استيراد الصورة: $error");
    }
  }

  Future<void> _importVideo() async {
    try {
      final file = await picker.pickVideo(source: ImageSource.gallery);
      if (file == null) return;
      final project = await _ProjectStore().importFile(file, true);
      await _ProjectStore().remember(project);
      widget.onProjectImported(project);
      undoStack.clear();
      redoStack.clear();
      await _loadProject(project);
    } on Exception catch (error) {
      message("تعذر استيراد الفيديو: $error");
    }
  }

  Future<void> pickImage() async {
    await _importImage();
  }

  Future<void> pickVideo() async {
    await _importVideo();
  }

  void renderImage() {
    if (source == null) return;
    _renderDebounce?.cancel();
    _renderDebounce = Timer(const Duration(milliseconds: 90), _renderImageAsync);
  }

  Future<void> _renderImageAsync() async {
    final input = source;
    if (input == null) return;
    final generation = ++_renderGeneration;
    final rotationValue = rotation;
    final flippedValue = flipped;
    final flipVerticalValue = flipVertical;
    final cropRatioValue = cropRatio;
    final brightnessValue = brightness;
    final contrastValue = contrast;
    final saturationValue = saturation;
    final hueValue = hue;
    final blurValue = blur;
    final filterValue = filter;
    final gradeValue = Map<String, double>.from(colorGrade.toJson());
    try {
      final value = await _renderImageOnIsolate(
        input,
        rotation: rotationValue,
        flipped: flippedValue,
        flipVertical: flipVerticalValue,
        cropRatio: cropRatioValue,
        brightness: brightnessValue,
        contrast: contrastValue,
        saturation: saturationValue,
        hue: hueValue,
        blur: blurValue,
        filter: filterValue,
        colorGrade: gradeValue,
      );
      if (!mounted || generation != _renderGeneration) return;
      setState(() {
        result = value;
        renderError = null;
      });
    } catch (error) {
      if (!mounted || generation != _renderGeneration) return;
      setState(() => renderError = error.toString());
      message("تعذر تطبيق التعديلات: $error");
    }
  }

  void _resetEdits() {
    if (source == null || isVideo) return;
    _saveUndoPoint();
    setState(() {
      brightness = 0;
      contrast = 1;
      saturation = 1;
      hue = 0;
      blur = 0;
      rotation = 0;
      flipped = false;
      flipVertical = false;
      cropRatio = "حر";
      filter = "طبيعي";
      overlayText = "";
      textColor = Colors.white;
      textSize = 48;
      textBold = true;
      textItalic = false;
      textBackground = false;
      textFont = "افتراضي";
    });
    renderImage();
    message("تمت إعادة ضبط تعديلات الصورة");
  }

  _EditSnapshot _snapshot() => _EditSnapshot(
        brightness: brightness,
        contrast: contrast,
        saturation: saturation,
        hue: hue,
        blur: blur,
        rotation: rotation,
        flipped: flipped,
        flipVertical: flipVertical,
        cropRatio: cropRatio,
        filter: filter,
        overlayText: overlayText,
        textColor: textColor,
        textSize: textSize,
        textBold: textBold,
        textItalic: textItalic,
        textBackground: textBackground,
        textFont: textFont,
        colorGrade: colorGrade,
      );

  void _saveUndoPoint() {
    undoStack.add(_snapshot());
    if (undoStack.length > 40) undoStack.removeAt(0);
    redoStack.clear();
  }

  void _restore(_EditSnapshot snapshot) {
    setState(() {
      brightness = snapshot.brightness;
      contrast = snapshot.contrast;
      saturation = snapshot.saturation;
      hue = snapshot.hue;
      blur = snapshot.blur;
      rotation = snapshot.rotation;
      flipped = snapshot.flipped;
      flipVertical = snapshot.flipVertical;
      cropRatio = snapshot.cropRatio;
      filter = snapshot.filter;
      overlayText = snapshot.overlayText;
      textColor = snapshot.textColor;
      textSize = snapshot.textSize;
      textBold = snapshot.textBold;
      textItalic = snapshot.textItalic;
      textBackground = snapshot.textBackground;
      textFont = snapshot.textFont;
      colorGrade = snapshot.colorGrade;
    });
    renderImage();
  }

  void _undo() {
    if (undoStack.isEmpty) return message("لا توجد تعديلات للتراجع عنها");
    redoStack.add(_snapshot());
    _restore(undoStack.removeLast());
  }

  void _redo() {
    if (redoStack.isEmpty) return message("لا توجد تعديلات لإعادتها");
    undoStack.add(_snapshot());
    _restore(redoStack.removeLast());
  }

  Future<void> exportImage() async {
    if (result == null) return message("اختر صورة أولًا");
    if (exporting) return;
    setState(() => exporting = true);
    ui.Image? overlay;
    try {
      var export = result!.clone();
      if (overlayText.trim().isNotEmpty) {
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        final textPainter = TextPainter(
          text: TextSpan(
            text: overlayText,
            style: TextStyle(
              fontSize: textSize * export.width / 360,
              color: textColor,
              fontWeight: textBold ? FontWeight.w800 : FontWeight.w400,
              fontStyle: textItalic ? FontStyle.italic : FontStyle.normal,
              fontFamily: textFont == "Serif" ? "serif" : textFont == "Monospace" ? "monospace" : null,
              backgroundColor: textBackground ? const Color(0x99000000) : null,
              shadows: const [
                Shadow(color: Color(0x99000000), blurRadius: 8, offset: Offset(0, 3)),
              ],
            ),
          ),
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.center,
          maxLines: 3,
        )..layout(maxWidth: export.width * 0.88);
        textPainter.paint(
          canvas,
          Offset(
            (export.width - textPainter.width) / 2,
            export.height * 0.82 - textPainter.height / 2,
          ),
        );
        overlay = await recorder.endRecording().toImage(export.width, export.height);
        final png = await overlay.toByteData(format: ui.ImageByteFormat.png);
        if (png != null) {
          final layer = img.decodePng(png.buffer.asUint8List());
          if (layer != null) export = img.compositeImage(export, layer);
        }
      }
      final asJpeg = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text("صيغة تصدير الصورة"),
          content: const Text("اختر الصيغة المناسبة للحفظ والمشاركة."),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text("PNG بجودة كاملة")),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text("JPEG بحجم أصغر")),
          ],
        ),
      );
      if (asJpeg == null) return;
      final bytes = Uint8List.fromList(
        asJpeg ? img.encodeJpg(export, quality: 92) : img.encodePng(export),
      );
      final directory = await getApplicationDocumentsDirectory();
      final stamp = DateTime.now().millisecondsSinceEpoch;
      final file = File("${directory.path}/nova_$stamp.${asJpeg ? "jpg" : "png"}");
      await file.writeAsBytes(bytes, flush: true);
      await Gal.putImage(file.path, album: "NOVA Studio");
      if (!mounted) return;
      message("تم حفظ الصورة في معرض الهاتف داخل ألبوم NOVA Studio");
      await Share.shareXFiles([XFile(file.path)], text: "تم التصدير من NOVA Studio");
    } catch (error) {
      if (mounted) message("تعذر تصدير الصورة: $error");
    } finally {
      overlay?.dispose();
      if (mounted) setState(() => exporting = false);
    }
  }

  Future<void> exportVideo() async {
    if (selected == null || !isVideo) return message("اختر فيديو أولًا");
    if (exporting) return;
    if (trimEnd <= trimStart) return message("حدد نقطة نهاية بعد نقطة البداية");

    final project = timelineProject;
    final videoTracks = project?.tracks.where((track) => track.kind == TrackKind.video).toList() ?? [];
    if (videoTracks.isEmpty || videoTracks.first.clips.length != 1 ||
        videoTracks.first.clips.first.startMs != 0) {
      return message("التصدير الحالي يدعم مقطع فيديو واحدًا فقط. دمج المقاطع المتعددة قيد التنفيذ.");
    }

    final originalClip = videoTracks.first.clips.first;
    final exportClip = originalClip.copyWith(
      sourceInMs: trimStart.round(),
      sourceOutMs: trimEnd.round(),
    );
    setState(() => exporting = true);
    try {
      final result = await const VideoExportService().exportSingleClip(
        trimmer: trimmer,
        clip: exportClip,
      );
      await Gal.putVideo(result.file.path, album: "NOVA Studio");
      if (!mounted) return;
      message("تم حفظ الفيديو في معرض الهاتف داخل ألبوم NOVA Studio");
      await Share.shareXFiles(
        [XFile(result.file.path)],
        text: "تم تصدير الفيديو من NOVA Studio",
      );
    } catch (error) {
      if (mounted) message("تعذر تصدير الفيديو: $error");
    } finally {
      if (mounted) setState(() => exporting = false);
    }
  }

  void message(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 760;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            selected?.name ?? "NOVA Studio",
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          actions: [
            IconButton(
              onPressed: undoStack.isEmpty ? null : _undo,
              tooltip: "تراجع",
              icon: const Icon(Icons.undo_rounded),
            ),
            IconButton(
              onPressed: redoStack.isEmpty ? null : _redo,
              tooltip: "إعادة",
              icon: const Icon(Icons.redo_rounded),
            ),
            IconButton(
              onPressed: source == null || isVideo ? null : _resetEdits,
              tooltip: "إعادة ضبط التعديلات",
              icon: const Icon(Icons.restart_alt_rounded),
            ),
            PopupMenuButton<String>(
              tooltip: "إضافة وسائط",
              icon: const Icon(Icons.add_photo_alternate_outlined),
              onSelected: (value) => value == "video" ? pickVideo() : pickImage(),
              itemBuilder: (context) => const [
                PopupMenuItem(value: "image", child: Text("استيراد صورة")),
                PopupMenuItem(value: "video", child: Text("استيراد فيديو")),
              ],
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: exporting
                  ? const Padding(
                      padding: EdgeInsets.all(14),
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : FilledButton.icon(
                      onPressed: selected == null
                          ? () => message("استورد صورة أو فيديو")
                          : (isVideo ? exportVideo : exportImage),
                      icon: const Icon(Icons.ios_share_rounded, size: 17),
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
                  SizedBox(height: 230, child: _timelineEditor()),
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
    if (loadingMedia) {
      return const Center(child: CircularProgressIndicator());
    }
    if (renderError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: Color(0xffff8c8c), size: 34),
              const SizedBox(height: 12),
              const Text("تعذر فتح الوسائط"),
              const SizedBox(height: 8),
              Text(renderError!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, color: Color(0xff9a9daa))),
              const SizedBox(height: 10),
              FilledButton.icon(onPressed: _importImage, icon: const Icon(Icons.refresh), label: const Text("اختيار صورة أخرى")),
              TextButton(onPressed: () => Navigator.pop(context), child: const Text("العودة للرئيسية")),
            ],
          ),
        ),
      );
    }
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
    if (isVideo && trimmer.videoPlayerController?.value.isInitialized == true) {
      return Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            VideoViewer(trimmer: trimmer),
            IconButton.filledTonal(
              onPressed: _togglePlayback,
              iconSize: 32,
              icon: Icon(playingTrim ? Icons.pause_rounded : Icons.play_arrow_rounded),
            ),
          ],
        ),
      );
    }
    if (result == null) return const SizedBox();
    final previewImage = comparingOriginal ? source! : result!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: GestureDetector(
          onLongPressStart: (_) => setState(() => comparingOriginal = true),
          onLongPressEnd: (_) => setState(() => comparingOriginal = false),
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              Image.memory(
                Uint8List.fromList(img.encodePng(previewImage)),
                fit: BoxFit.contain,
              ),
              if (comparingOriginal)
                const Positioned(
                  top: 10,
                  left: 10,
                  child: Chip(
                    avatar: Icon(Icons.compare, size: 16),
                    label: Text("الصورة الأصلية"),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
            if (!comparingOriginal && overlayText.trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 26),
                child: Text(
                  overlayText,
                  maxLines: 3,
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontSize: textSize.clamp(16, 48).toDouble(),
                    color: textColor,
                    fontWeight: textBold ? FontWeight.w800 : FontWeight.w400,
                    fontStyle: textItalic ? FontStyle.italic : FontStyle.normal,
                    fontFamily: textFont == "Serif" ? "serif" : textFont == "Monospace" ? "monospace" : null,
                    backgroundColor: textBackground ? const Color(0x99000000) : null,
                    shadows: const [
                      Shadow(
                        color: Colors.black87,
                        blurRadius: 9,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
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
      (Icons.volume_up_outlined, "صوت المعاينة"),
    ];
    final buttons = List.generate(tools.length, (index) {
      final active = index == toolIndex;
      return InkWell(
        onTap: () {
          setState(() => toolIndex = index);
          if (horizontal) {
            showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              backgroundColor: const Color(0xff111318),
              builder: (context) => SafeArea(
                child: SizedBox(
                  height: MediaQuery.sizeOf(context).height * 0.48,
                  child: inspector(),
                ),
              ),
            );
          }
        },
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
      child: SingleChildScrollView(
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
            }, onChangeStart: (_) => _saveUndoPoint()),
            slider("التباين", contrast, 0.5, 1.8, (value) {
              setState(() => contrast = value);
              renderImage();
            }, onChangeStart: (_) => _saveUndoPoint()),
            slider("تشبع الألوان", saturation, 0, 2, (value) {
              setState(() => saturation = value);
              renderImage();
            }, onChangeStart: (_) => _saveUndoPoint()),
            slider("درجة اللون", hue, -180, 180, (value) {
              setState(() => hue = value);
              renderImage();
            }, onChangeStart: (_) => _saveUndoPoint()),
            slider("الضبابية", blur, 0, 12, (value) {
              setState(() => blur = value);
              renderImage();
            }, onChangeStart: (_) => _saveUndoPoint()),
            const Divider(height: 24),
            const Text("تصحيح الألوان الاحترافي", style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, children: colorGradePresets.map((preset) =>
              ChoiceChip(label: Text(preset.name), selected: colorGrade.exposure == preset.settings.exposure &&
                colorGrade.temperature == preset.settings.temperature && colorGrade.vignette == preset.settings.vignette &&
                colorGrade.fade == preset.settings.fade && colorGrade.hslSaturation == preset.settings.hslSaturation,
                onSelected: (_) { _saveUndoPoint(); setState(() => colorGrade = preset.settings); renderImage(); },
              )).toList()),
            OutlinedButton.icon(
              onPressed: _saveCurrentGradePreset,
              icon: const Icon(Icons.save_alt, size: 16), label: const Text("حفظ إعداداتي"),
            ),
            FutureBuilder<List<ColorGradePreset>>(
              future: _readSavedGradePresets(),
              builder: (context, snapshot) {
                final saved = snapshot.data ?? const <ColorGradePreset>[];
                if (saved.isEmpty) return const SizedBox.shrink();
                return Wrap(spacing: 6, runSpacing: 6, children: saved.map((preset) =>
                  ActionChip(label: Text(preset.name),
                    onPressed: () => _applySavedGradePreset(preset),
                  )).toList());
              },
            ),
            _gradeSlider("Exposure", colorGrade.exposure, -2, 2, (v) => colorGrade.copyWith(exposure: v)),
            _gradeSlider("Highlights", colorGrade.highlights, -1, 1, (v) => colorGrade.copyWith(highlights: v)),
            _gradeSlider("Shadows", colorGrade.shadows, -1, 1, (v) => colorGrade.copyWith(shadows: v)),
            _gradeSlider("Temperature", colorGrade.temperature, -1, 1, (v) => colorGrade.copyWith(temperature: v)),
            _gradeSlider("Tint", colorGrade.tint, -1, 1, (v) => colorGrade.copyWith(tint: v)),
            _gradeSlider("Sharpness", colorGrade.sharpness, 0, 1, (v) => colorGrade.copyWith(sharpness: v)),
            _gradeSlider("Fade", colorGrade.fade, 0, 1, (v) => colorGrade.copyWith(fade: v)),
            _gradeSlider("Vignette", colorGrade.vignette, 0, 1, (v) => colorGrade.copyWith(vignette: v)),
            _gradeSlider("HSL Hue", colorGrade.hslHue, -180, 180, (v) => colorGrade.copyWith(hslHue: v)),
            _gradeSlider("HSL Saturation", colorGrade.hslSaturation, -1, 1, (v) => colorGrade.copyWith(hslSaturation: v)),
            _gradeSlider("HSL Lightness", colorGrade.hslLightness, -1, 1, (v) => colorGrade.copyWith(hslLightness: v)),
            _gradeSlider("Red Curve", colorGrade.redCurve, .25, 4, (v) => colorGrade.copyWith(redCurve: v)),
            _gradeSlider("Green Curve", colorGrade.greenCurve, .25, 4, (v) => colorGrade.copyWith(greenCurve: v)),
            _gradeSlider("Blue Curve", colorGrade.blueCurve, .25, 4, (v) => colorGrade.copyWith(blueCurve: v)),
            Align(alignment: Alignment.centerLeft, child: TextButton.icon(
              onPressed: () { _saveUndoPoint(); setState(() => colorGrade = const ColorGradeSettings()); renderImage(); },
              icon: const Icon(Icons.restart_alt), label: const Text("إعادة ضبط الألوان"),
            )),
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
                "درامي",
                "باهت",
                "دافئ",
                "بارد",
                "Vintage",
                "Portrait",
                "Landscape",
                "Night",
                "Film",
              ].map((name) => ChoiceChip(
                    label: Text(name),
                    selected: filter == name,
                    onSelected: (_) {
                      _saveUndoPoint();
                      setState(() => filter = name);
                      renderImage();
                    },
                  )).toList(),
            )
          else if (toolIndex == 3) ...[
            TextField(
              onTap: _saveUndoPoint,
              onChanged: (value) => setState(() => overlayText = value),
              maxLines: 3,
              decoration: const InputDecoration(hintText: "اكتب نصًا عربيًا أو أضف عنوانًا"),
            ),
            const SizedBox(height: 10),
            const Text("نوع الخط", style: TextStyle(fontSize: 10)),
            const SizedBox(height: 5),
            Wrap(spacing: 6, children: ["افتراضي", "Serif", "Monospace"].map((font) =>
              ChoiceChip(label: Text(font), selected: textFont == font, onSelected: (_) {
                _saveUndoPoint(); setState(() => textFont = font);
              })).toList()),
            slider("حجم النص", textSize, 18, 110, (value) => setState(() => textSize = value), onChangeStart: (_) => _saveUndoPoint()),
            Wrap(spacing: 6, children: [
              FilterChip(label: const Text("عريض"), selected: textBold, onSelected: (v) { _saveUndoPoint(); setState(() => textBold = v); }),
              FilterChip(label: const Text("مائل"), selected: textItalic, onSelected: (v) { _saveUndoPoint(); setState(() => textItalic = v); }),
              FilterChip(label: const Text("خلفية"), selected: textBackground, onSelected: (v) { _saveUndoPoint(); setState(() => textBackground = v); }),
            ]),
            const SizedBox(height: 10),
            const Text("لون النص", style: TextStyle(fontSize: 10)),
            const SizedBox(height: 7),
            Wrap(spacing: 8, children: [
              Colors.white, Colors.black, const Color(0xff9182ff), const Color(0xfff3c969),
              const Color(0xff65d6c5), const Color(0xffff8b9a),
            ].map((color) => GestureDetector(
              onTap: () { _saveUndoPoint(); setState(() => textColor = color); },
              child: CircleAvatar(radius: 16, backgroundColor: color,
                child: textColor == color ? const Icon(Icons.check, size: 15, color: Colors.black) : null),
            )).toList()),
          ] else if (toolIndex == 4) ...[
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: ["حر", "1:1", "9:16", "16:9", "4:5"].map((ratio) {
                return ChoiceChip(
                  label: Text(ratio),
                  selected: cropRatio == ratio,
                  onSelected: (_) {
                    _saveUndoPoint();
                    setState(() => cropRatio = ratio);
                    renderImage();
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () {
                _saveUndoPoint();
                setState(() => rotation = (rotation + 90) % 360);
                renderImage();
              },
              icon: const Icon(Icons.rotate_90_degrees_ccw),
              label: const Text("تدوير"),
            ),
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
              onPressed: () {
                _saveUndoPoint();
                setState(() => flipped = !flipped);
                renderImage();
              },
              icon: const Icon(Icons.flip),
              label: const Text("قلب أفقي"),
            ),
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
              onPressed: () {
                _saveUndoPoint();
                setState(() => flipVertical = !flipVertical);
                renderImage();
              },
              icon: const Icon(Icons.flip_camera_android_outlined),
              label: const Text("قلب رأسي"),
            ),
          ] else if (toolIndex == 5 && isVideo) ...[
            FilledButton.tonalIcon(
              onPressed: _togglePlayback,
              icon: Icon(playingTrim ? Icons.pause : Icons.play_arrow),
              label: Text(playingTrim ? "إيقاف" : "تشغيل المقطع"),
            ),
            slider("سرعة المعاينة", playbackSpeed, 0.5, 2, (value) {
              playbackSpeed = value;
              trimmer.videoPlayerController?.setPlaybackSpeed(value);
              setState(() {});
            }),
            slider("مستوى صوت المعاينة", volume, 0, 1, (value) {
              volume = value;
              trimmer.videoPlayerController?.setVolume(value);
              setState(() {});
            }),
            const Text("هذه الأدوات تتحكم في سرعة ومستوى صوت المعاينة فقط. إضافة موسيقى أو مزج مسارات صوتية غير متاح بعد.", style: TextStyle(fontSize: 10, color: Color(0xff9a9daa))),
          ] else if (toolIndex == 5)
            const Text("استورد فيديو للوصول إلى أدوات القص والصوت."),
          ],
        ),
      ),
    );
  }

  static const _savedGradePresetsKey = "nova.colorGradePresets.v1";

  Future<List<ColorGradePreset>> _readSavedGradePresets() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_savedGradePresetsKey);
    if (raw == null) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.map((item) {
        final map = item as Map<String, dynamic>;
        return ColorGradePreset(map["name"] as String,
          ColorGradeSettings.fromJson(map["settings"] as Map<String, dynamic>));
      }).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveCurrentGradePreset() async {
    if (isVideo || source == null) return message("اختر صورة أولاً لحفظ إعداد الألوان");
    final nameController = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("حفظ إعداد الألوان"),
        content: TextField(controller: nameController, autofocus: true,
          decoration: const InputDecoration(labelText: "اسم الإعداد")),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text("إلغاء")),
          FilledButton(onPressed: () {
            final value = nameController.text.trim();
            if (value.isNotEmpty) Navigator.pop(dialogContext, value);
          }, child: const Text("حفظ")),
        ],
      ),
    );
    nameController.dispose();
    if (name == null || name.trim().isEmpty) return;
    final presets = await _readSavedGradePresets();
    presets.removeWhere((preset) => preset.name == name.trim());
    presets.add(ColorGradePreset(name.trim(), colorGrade));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_savedGradePresetsKey, jsonEncode(presets.map((preset) =>
      {"name": preset.name, "settings": preset.settings.toJson()}).toList()));
    if (mounted) message("تم حفظ إعداد الألوان: $name");
  }

  void _applySavedGradePreset(ColorGradePreset preset) {
    _saveUndoPoint();
    setState(() => colorGrade = preset.settings);
    renderImage();
  }

  Widget _gradeSlider(String label, double value, double min, double max,
      ColorGradeSettings Function(double) update) {
    return slider(label, value, min, max, (next) {
      setState(() => colorGrade = update(next));
      renderImage();
    }, onChangeStart: (_) => _saveUndoPoint());
  }

  Widget slider(
    String label,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged, {
    ValueChanged<double>? onChangeStart,
  }) {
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
          value: value.clamp(min, max).toDouble(),
          min: min,
          max: max,
          onChangeStart: onChangeStart,
          onChanged: onChanged,
          onChangeEnd: (_) => renderImage(),
        ),
      ],
    );
  }

  Widget timeline() {
    final controller = trimmer.videoPlayerController;
    final position = controller?.value.position ?? Duration.zero;
    final duration = controller?.value.duration ?? Duration.zero;
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xff101116),
        border: Border(top: BorderSide(color: Color(0xff262933))),
      ),
      child: Column(
        children: [
          if (isVideo && trimmer.isVideoInitialized)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  onPressed: () => controller?.seekTo(Duration.zero),
                  icon: const Icon(Icons.skip_previous, size: 18),
                ),
                IconButton(
                  onPressed: _togglePlayback,
                  icon: Icon(playingTrim ? Icons.pause : Icons.play_arrow),
                ),
                IconButton(
                  onPressed: () => controller?.seekTo(duration),
                  icon: const Icon(Icons.skip_next, size: 18),
                ),
                Text(
                  "${_timecode(position)} / ${_timecode(duration)}",
                  style: const TextStyle(fontSize: 10),
                ),
              ],
            )
          else
            const SizedBox(height: 44, child: Center(child: Text("تحديد المقطع", style: TextStyle(fontSize: 10, color: Color(0xffa7aab4))))),
          Expanded(
            child: isVideo && trimmer.isVideoInitialized
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(14, 2, 14, 8),
                    child: LayoutBuilder(
                      builder: (context, constraints) => TrimViewer(
                        trimmer: trimmer,
                        viewerWidth: (constraints.maxWidth - 4)
                            .clamp(1, double.infinity)
                            .toDouble(),
                        viewerHeight: 52,
                        onChangeStart: (value) => setState(() => trimStart = value),
                        onChangeEnd: (value) => setState(() => trimEnd = value),
                        onChangePlaybackState: (playing) => setState(() => playingTrim = playing),
                        initialStartValue: trimStart,
                        initialEndValue: trimEnd,
                      ),
                    ),
                  )
                : Container(
                    margin: const EdgeInsets.fromLTRB(62, 5, 62, 16),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xff24213a),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xff403a70)),
                    ),
                    child: Text(selected?.name ?? "لا توجد وسائط", overflow: TextOverflow.ellipsis),
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _togglePlayback() async {
    if (!isVideo || !trimmer.isVideoInitialized) return;
    final isPlaying = await trimmer.videoPlaybackControl(
      startValue: trimStart,
      endValue: trimEnd,
    );
    if (mounted) setState(() => playingTrim = isPlaying);
  }

  String _timecode(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, "0");
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, "0");
    return "$minutes:$seconds";
  }
}