import 'package:flutter_test/flutter_test.dart';
import 'package:nova_studio/timeline/timeline_models.dart';

void main() {
  TimelineClip clip({
    String id = 'clip-1',
    int start = 1000,
    int sourceIn = 0,
    int sourceOut = 10000,
    double speed = 1,
  }) =>
      TimelineClip(
        id: id,
        sourcePath: '/media/source.mp4',
        startMs: start,
        sourceInMs: sourceIn,
        sourceOutMs: sourceOut,
        speed: speed,
      );

  TimelineProject project({bool locked = false}) => TimelineProject(
        id: 'project-1',
        tracks: [
          TimelineTrack(
            id: 'video-1',
            kind: TrackKind.video,
            locked: locked,
            clips: [clip()],
          ),
        ],
      );

  test('computes clip duration and project duration', () {
    expect(clip().durationMs, 10000);
    expect(project().durationMs, 11000);
    expect(clip(speed: 2).durationMs, 5000);
  });

  test('rejects invalid clip ranges and playback speeds', () {
    expect(
      () => clip(sourceOut: 0).validate(),
      throwsArgumentError,
    );
    expect(
      () => clip(speed: 0).validate(),
      throwsArgumentError,
    );
  });

  test('splits a clip while preserving source continuity', () {
    final result = project().splitClip(
      trackId: 'video-1',
      clipId: 'clip-1',
      playheadMs: 6000,
      newClipId: 'clip-2',
    );
    final clips = result.tracks.single.clips;
    expect(clips, hasLength(2));
    expect(clips[0].endMs, 6000);
    expect(clips[1].startMs, 6000);
    expect(clips[0].sourceOutMs, clips[1].sourceInMs);
    expect(result.durationMs, 11000);
  });

  test('moves a clip without changing its source range', () {
    final result = project().moveClip(
      trackId: 'video-1',
      clipId: 'clip-1',
      newStartMs: 2500,
    );
    expect(result.tracks.single.clips.single.startMs, 2500);
    expect(result.tracks.single.clips.single.sourceOutMs, 10000);
  });

  test('does not allow edits on a locked track', () {
    expect(
      () => project(locked: true).moveClip(
        trackId: 'video-1',
        clipId: 'clip-1',
        newStartMs: 0,
      ),
      throwsStateError,
    );
  });
}
