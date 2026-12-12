/// Pure-Dart timeline domain model for NOVA Studio.
///
/// Timeline operations are non-destructive: they update source ranges and
/// timeline positions without modifying the user's original media files.
enum TrackKind { video, image, audio, text, overlay, effect }

class TimelineClip {
  const TimelineClip({
    required this.id,
    required this.sourcePath,
    required this.startMs,
    required this.sourceInMs,
    required this.sourceOutMs,
    this.speed = 1,
    this.volume = 1,
    this.enabled = true,
  });

  final String id;
  final String sourcePath;
  final int startMs;
  final int sourceInMs;
  final int sourceOutMs;
  final double speed;
  final double volume;
  final bool enabled;

  int get durationMs => ((sourceOutMs - sourceInMs) / speed).round();
  int get endMs => startMs + durationMs;

  TimelineClip copyWith({
    String? id,
    String? sourcePath,
    int? startMs,
    int? sourceInMs,
    int? sourceOutMs,
    double? speed,
    double? volume,
    bool? enabled,
  }) => TimelineClip(
    id: id ?? this.id,
    sourcePath: sourcePath ?? this.sourcePath,
    startMs: startMs ?? this.startMs,
    sourceInMs: sourceInMs ?? this.sourceInMs,
    sourceOutMs: sourceOutMs ?? this.sourceOutMs,
    speed: speed ?? this.speed,
    volume: volume ?? this.volume,
    enabled: enabled ?? this.enabled,
  );

  void validate() {
    if (id.trim().isEmpty) throw ArgumentError('Clip id cannot be empty');
    if (sourcePath.trim().isEmpty) throw ArgumentError('Clip source path cannot be empty');
    if (startMs < 0 || sourceInMs < 0 || sourceOutMs <= sourceInMs) {
      throw ArgumentError('Clip time range is invalid');
    }
    if (!speed.isFinite || speed <= 0) {
      throw ArgumentError.value(speed, 'speed', 'Must be a positive finite value');
    }
    if (!volume.isFinite || volume < 0 || volume > 1) {
      throw ArgumentError.value(volume, 'volume', 'Must be between 0 and 1');
    }
  }

  ({TimelineClip left, TimelineClip right})? splitAt(
    int playheadMs, {
    required String rightClipId,
  }) {
    if (playheadMs <= startMs || playheadMs >= endMs) return null;
    final sourceSplit = sourceInMs + ((playheadMs - startMs) * speed).round();
    if (sourceSplit <= sourceInMs || sourceSplit >= sourceOutMs) return null;
    return (
      left: copyWith(sourceOutMs: sourceSplit),
      right: copyWith(id: rightClipId, startMs: playheadMs, sourceInMs: sourceSplit),
    );
  }

  /// Trims the clip in source-time units. The removed head also advances its
  /// timeline start, preserving the position of the remaining content.
  TimelineClip trim({
    int? newSourceInMs,
    int? newSourceOutMs,
  }) {
    final nextIn = newSourceInMs ?? sourceInMs;
    final nextOut = newSourceOutMs ?? sourceOutMs;
    if (nextIn < sourceInMs || nextOut > sourceOutMs || nextOut <= nextIn) {
      throw ArgumentError('Trim range must remain inside the original clip');
    }
    final removedHeadMs = ((nextIn - sourceInMs) / speed).round();
    return copyWith(
      startMs: startMs + removedHeadMs,
      sourceInMs: nextIn,
      sourceOutMs: nextOut,
    );
  }
}

class TimelineTrack {
  TimelineTrack({
    required this.id,
    required this.kind,
    required List<TimelineClip> clips,
    this.name = '',
    this.muted = false,
    this.locked = false,
    this.visible = true,
  }) : clips = List.unmodifiable(clips) {
    if (id.trim().isEmpty) throw ArgumentError('Track id cannot be empty');
    final ids = <String>{};
    for (final clip in this.clips) {
      clip.validate();
      if (!ids.add(clip.id)) throw ArgumentError('Duplicate clip id: ${clip.id}');
    }
  }

  final String id;
  final TrackKind kind;
  final List<TimelineClip> clips;
  final String name;
  final bool muted;
  final bool locked;
  final bool visible;

  int get durationMs => clips.fold<int>(
    0,
    (latest, clip) => clip.enabled && clip.endMs > latest ? clip.endMs : latest,
  );

  TimelineTrack copyWith({
    List<TimelineClip>? clips,
    String? name,
    bool? muted,
    bool? locked,
    bool? visible,
  }) => TimelineTrack(
    id: id,
    kind: kind,
    clips: clips ?? this.clips,
    name: name ?? this.name,
    muted: muted ?? this.muted,
    locked: locked ?? this.locked,
    visible: visible ?? this.visible,
  );
}

class TimelineProject {
  TimelineProject({
    required this.id,
    required List<TimelineTrack> tracks,
    this.width = 1080,
    this.height = 1920,
    this.frameRate = 30,
    this.playheadMs = 0,
  }) : tracks = List.unmodifiable(tracks) {
    if (id.trim().isEmpty) throw ArgumentError('Project id cannot be empty');
    if (width <= 0 || height <= 0) throw ArgumentError('Canvas dimensions must be positive');
    if (frameRate <= 0 || frameRate > 120) throw ArgumentError('Frame rate must be between 1 and 120');
    if (playheadMs < 0) throw ArgumentError('Playhead cannot be negative');
    final ids = <String>{};
    for (final track in this.tracks) {
      if (!ids.add(track.id)) throw ArgumentError('Duplicate track id: ${track.id}');
    }
  }

  final String id;
  final List<TimelineTrack> tracks;
  final int width;
  final int height;
  final int frameRate;
  final int playheadMs;

  int get durationMs => tracks.fold<int>(
    0,
    (latest, track) => track.durationMs > latest ? track.durationMs : latest,
  );

  TimelineProject addClip(String trackId, TimelineClip clip) {
    clip.validate();
    var found = false;
    final updated = tracks.map((track) {
      if (track.id != trackId) return track;
      found = true;
      if (track.locked) throw StateError('Track is locked');
      if (track.clips.any((item) => item.id == clip.id)) {
        throw ArgumentError('Duplicate clip id: ${clip.id}');
      }
      return track.copyWith(clips: [...track.clips, clip]..sort((a, b) => a.startMs.compareTo(b.startMs)));
    }).toList();
    if (!found) throw ArgumentError('Track not found: $trackId');
    return copyWith(tracks: updated);
  }

  TimelineProject splitClip({
    required String trackId,
    required String clipId,
    required int playheadMs,
    required String newClipId,
  }) {
    var foundTrack = false;
    var foundClip = false;
    final updated = tracks.map((track) {
      if (track.id != trackId) return track;
      foundTrack = true;
      if (track.locked) throw StateError('Track is locked');
      final clips = <TimelineClip>[];
      for (final clip in track.clips) {
        if (clip.id != clipId) {
          clips.add(clip);
          continue;
        }
        foundClip = true;
        if (track.clips.any((item) => item.id == newClipId)) {
          throw ArgumentError('Duplicate clip id: $newClipId');
        }
        final split = clip.splitAt(playheadMs, rightClipId: newClipId);
        if (split == null) throw ArgumentError('Playhead must be inside the clip');
        clips..add(split.left)..add(split.right);
      }
      return track.copyWith(clips: clips..sort((a, b) => a.startMs.compareTo(b.startMs)));
    }).toList();
    if (!foundTrack) throw ArgumentError('Track not found: $trackId');
    if (!foundClip) throw ArgumentError('Clip not found: $clipId');
    return copyWith(tracks: updated, playheadMs: playheadMs);
  }

  TimelineProject moveClip({
    required String trackId,
    required String clipId,
    required int newStartMs,
  }) {
    if (newStartMs < 0) throw ArgumentError('Clip start cannot be negative');
    var foundTrack = false;
    var foundClip = false;
    final updated = tracks.map((track) {
      if (track.id != trackId) return track;
      foundTrack = true;
      if (track.locked) throw StateError('Track is locked');
      final clips = track.clips.map((clip) {
        if (clip.id != clipId) return clip;
        foundClip = true;
        return clip.copyWith(startMs: newStartMs);
      }).toList()..sort((a, b) => a.startMs.compareTo(b.startMs));
      return track.copyWith(clips: clips);
    }).toList();
    if (!foundTrack) throw ArgumentError('Track not found: $trackId');
    if (!foundClip) throw ArgumentError('Clip not found: $clipId');
    return copyWith(tracks: updated);
  }

  TimelineProject removeClip({required String trackId, required String clipId}) {
    var foundTrack = false;
    var foundClip = false;
    final updated = tracks.map((track) {
      if (track.id != trackId) return track;
      foundTrack = true;
      if (track.locked) throw StateError('Track is locked');
      final clips = track.clips.where((clip) {
        if (clip.id == clipId) {
          foundClip = true;
          return false;
        }
        return true;
      }).toList();
      return track.copyWith(clips: clips);
    }).toList();
    if (!foundTrack) throw ArgumentError('Track not found: $trackId');
    if (!foundClip) throw ArgumentError('Clip not found: $clipId');
    return copyWith(tracks: updated);
  }

  TimelineProject duplicateClip({
    required String trackId,
    required String clipId,
    required String newClipId,
    int offsetMs = 0,
  }) {
    if (offsetMs < 0) throw ArgumentError('Duplicate offset cannot be negative');
    var foundTrack = false;
    var foundClip = false;
    final updated = tracks.map((track) {
      if (track.id != trackId) return track;
      foundTrack = true;
      if (track.locked) throw StateError('Track is locked');
      if (track.clips.any((clip) => clip.id == newClipId)) {
        throw ArgumentError('Duplicate clip id: $newClipId');
      }
      final source = track.clips.where((clip) => clip.id == clipId);
      if (source.isEmpty) return track;
      foundClip = true;
      final copy = source.first.copyWith(
        id: newClipId,
        startMs: source.first.endMs + offsetMs,
      );
      return track.copyWith(clips: [...track.clips, copy]..sort((a, b) => a.startMs.compareTo(b.startMs)));
    }).toList();
    if (!foundTrack) throw ArgumentError('Track not found: $trackId');
    if (!foundClip) throw ArgumentError('Clip not found: $clipId');
    return copyWith(tracks: updated);
  }

  TimelineProject trimClip({
    required String trackId,
    required String clipId,
    int? newSourceInMs,
    int? newSourceOutMs,
  }) {
    var foundTrack = false;
    var foundClip = false;
    final updated = tracks.map((track) {
      if (track.id != trackId) return track;
      foundTrack = true;
      if (track.locked) throw StateError('Track is locked');
      final clips = track.clips.map((clip) {
        if (clip.id != clipId) return clip;
        foundClip = true;
        return clip.trim(newSourceInMs: newSourceInMs, newSourceOutMs: newSourceOutMs);
      }).toList();
      return track.copyWith(clips: clips..sort((a, b) => a.startMs.compareTo(b.startMs)));
    }).toList();
    if (!foundTrack) throw ArgumentError('Track not found: $trackId');
    if (!foundClip) throw ArgumentError('Clip not found: $clipId');
    return copyWith(tracks: updated);
  }

  TimelineProject copyWith({
    List<TimelineTrack>? tracks,
    int? width,
    int? height,
    int? frameRate,
    int? playheadMs,
  }) => TimelineProject(
    id: id,
    tracks: tracks ?? this.tracks,
    width: width ?? this.width,
    height: height ?? this.height,
    frameRate: frameRate ?? this.frameRate,
    playheadMs: playheadMs ?? this.playheadMs,
  );
}
