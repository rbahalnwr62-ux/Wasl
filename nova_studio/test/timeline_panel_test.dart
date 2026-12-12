import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nova_studio/timeline/timeline_models.dart';
import 'package:nova_studio/timeline/timeline_panel.dart';

void main() {
  testWidgets('timeline renders named media, text and audio tracks and splits selected clip', (tester) async {
    var splitCount = 0;
    final project = TimelineProject(id: 'test-project', tracks: [
      TimelineTrack(
        id: 'video-track',
        kind: TrackKind.video,
        name: 'الفيديو الرئيسي',
        clips: const [
          TimelineClip(
            id: 'video-clip',
            sourcePath: '/media/clip.mp4',
            startMs: 0,
            sourceInMs: 0,
            sourceOutMs: 10000,
          ),
        ],
      ),
      TimelineTrack(id: 'text-track', kind: TrackKind.text, name: 'النصوص', clips: const []),
      TimelineTrack(id: 'audio-track', kind: TrackKind.audio, name: 'الصوت والموسيقى', clips: const []),
    ]);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          height: 260,
          child: TimelinePanel(
            project: project,
            playheadMs: 5000,
            selectedClipId: 'video-clip',
            onSeek: (_) {},
            onSelectClip: (_) {},
            onMoveClip: (_, __, ___) {},
            onSplit: () => splitCount++,
            onDuplicateClip: () {},
            onRemoveClip: () {},
          ),
        ),
      ),
    ));

    expect(find.text('الخط الزمني'), findsOneWidget);
    expect(find.text('الفيديو الرئيسي'), findsOneWidget);
    expect(find.text('النصوص'), findsOneWidget);
    expect(find.text('الصوت والموسيقى'), findsOneWidget);
    expect(find.text('clip.mp4'), findsOneWidget);

    await tester.tap(find.byTooltip('تقسيم المقطع عند مؤشر التشغيل'));
    await tester.pump();
    expect(splitCount, 1);
  });
}
