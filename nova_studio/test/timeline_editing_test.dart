import 'package:flutter_test/flutter_test.dart';
import 'package:nova_studio/timeline/timeline_models.dart';

void main() {
  TimelineProject makeProject() => TimelineProject(
    id: 'project',
    tracks: [
      TimelineTrack(
        id: 'video',
        kind: TrackKind.video,
        name: 'Video',
        clips: const [
          TimelineClip(
            id: 'clip-a',
            sourcePath: '/tmp/a.mp4',
            startMs: 0,
            sourceInMs: 1000,
            sourceOutMs: 11000,
          ),
        ],
      ),
    ],
  );

  test('trim preserves source range and advances timeline start', () {
    final result = makeProject().trimClip(
      trackId: 'video',
      clipId: 'clip-a',
      newSourceInMs: 3000,
      newSourceOutMs: 9000,
    );
    final clip = result.tracks.single.clips.single;
    expect(clip.sourceInMs, 3000);
    expect(clip.sourceOutMs, 9000);
    expect(clip.startMs, 2000);
    expect(clip.durationMs, 6000);
  });

  test('duplicate creates a separate clip after the source clip', () {
    final result = makeProject().duplicateClip(
      trackId: 'video',
      clipId: 'clip-a',
      newClipId: 'clip-b',
    );
    expect(result.tracks.single.clips, hasLength(2));
    expect(result.tracks.single.clips[1].id, 'clip-b');
    expect(result.tracks.single.clips[1].startMs, 10000);
    expect(result.durationMs, 20000);
  });

  test('remove deletes only the selected clip', () {
    final duplicated = makeProject().duplicateClip(
      trackId: 'video',
      clipId: 'clip-a',
      newClipId: 'clip-b',
    );
    final result = duplicated.removeClip(trackId: 'video', clipId: 'clip-a');
    expect(result.tracks.single.clips, hasLength(1));
    expect(result.tracks.single.clips.single.id, 'clip-b');
  });

  test('split retains contiguous source and timeline ranges', () {
    final result = makeProject().splitClip(
      trackId: 'video',
      clipId: 'clip-a',
      playheadMs: 5000,
      newClipId: 'clip-b',
    );
    final clips = result.tracks.single.clips;
    expect(clips, hasLength(2));
    expect(clips[0].sourceOutMs, clips[1].sourceInMs);
    expect(clips[0].endMs, clips[1].startMs);
    expect(clips[1].id, 'clip-b');
  });

  test('locked tracks reject destructive edits', () {
    final locked = TimelineProject(id: 'locked', tracks: [
      TimelineTrack(
        id: 'video',
        kind: TrackKind.video,
        name: 'Video',
        locked: true,
        clips: const [
          TimelineClip(
            id: 'clip-a',
            sourcePath: '/tmp/a.mp4',
            startMs: 0,
            sourceInMs: 0,
            sourceOutMs: 5000,
          ),
        ],
      ),
    ]);
    expect(
      () => locked.removeClip(trackId: 'video', clipId: 'clip-a'),
      throwsStateError,
    );
  });
}
