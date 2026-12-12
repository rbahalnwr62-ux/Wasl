import 'package:flutter/material.dart';
import 'timeline_models.dart';

/// Interactive multi-track timeline surface. Decoding and final compositing
/// are handled by the media engine, not by this presentation widget.
class TimelinePanel extends StatelessWidget {
  const TimelinePanel({
    super.key,
    required this.project,
    required this.playheadMs,
    required this.selectedClipId,
    required this.onSeek,
    required this.onSelectClip,
    required this.onMoveClip,
    required this.onSplit,
    required this.onDuplicateClip,
    required this.onRemoveClip,
  });

  final TimelineProject project;
  final int playheadMs;
  final String? selectedClipId;
  final ValueChanged<int> onSeek;
  final ValueChanged<String> onSelectClip;
  final void Function(String trackId, String clipId, int newStartMs) onMoveClip;
  final VoidCallback onSplit;
  final VoidCallback onDuplicateClip;
  final VoidCallback onRemoveClip;

  static const double _pixelsPerSecond = 42;

  String _time(int milliseconds) {
    final totalSeconds = (milliseconds / 1000).floor();
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    final frames = ((milliseconds % 1000) / 1000 * project.frameRate)
        .floor().toString().padLeft(2, '0');
    return '$minutes:$seconds:$frames';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final duration = project.durationMs.clamp(1000, 24 * 60 * 60 * 1000);
    final contentWidth = (duration / 1000 * _pixelsPerSecond)
        .clamp(320.0, 12000.0).toDouble() + 84;
    TimelineTrack? selectedTrack;
    for (final track in project.tracks) {
      if (track.clips.any((clip) => clip.id == selectedClipId)) {
        selectedTrack = track;
        break;
      }
    }
    final canEditSelected = selectedTrack != null && !selectedTrack.locked;
    final canSplit = canEditSelected && selectedTrack!.clips.any(
      (clip) => clip.id == selectedClipId &&
          playheadMs > clip.startMs && playheadMs < clip.endMs,
    );

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(top: BorderSide(color: theme.dividerColor.withValues(alpha: .5))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 5, 8, 2),
            child: Row(children: [
              const Expanded(child: Text('الخط الزمني', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800))),
              Text(_time(playheadMs), style: const TextStyle(fontSize: 10, fontFeatures: [FontFeature.tabularFigures()])),
              const SizedBox(width: 8),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'تقسيم المقطع عند مؤشر التشغيل',
                onPressed: canSplit ? onSplit : null,
                icon: const Icon(Icons.content_cut_rounded, size: 18),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'تكرار المقطع',
                onPressed: canEditSelected ? onDuplicateClip : null,
                icon: const Icon(Icons.copy_rounded, size: 17),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'حذف المقطع من المشروع',
                onPressed: canEditSelected ? onRemoveClip : null,
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
              ),
            ]),
          ),
          Slider(
            min: 0,
            max: duration.toDouble(),
            value: playheadMs.clamp(0, duration).toDouble(),
            onChanged: (value) => onSeek(value.round()),
          ),
          Expanded(
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: contentWidth,
                  child: Stack(children: [
                    Column(children: [
                      SizedBox(
                        height: 22,
                        child: CustomPaint(
                          painter: _TimelineRulerPainter(
                            durationMs: duration,
                            pixelsPerSecond: _pixelsPerSecond,
                            color: theme.colorScheme.onSurface.withValues(alpha: .42),
                          ),
                          child: const SizedBox.expand(),
                        ),
                      ),
                      Expanded(
                        child: ListView.builder(
                          physics: const NeverScrollableScrollPhysics(),
                          padding: EdgeInsets.zero,
                          itemCount: project.tracks.length,
                          itemBuilder: (context, index) {
                            final track = project.tracks[index];
                            return SizedBox(
                              height: 48,
                              child: Stack(children: [
                                Positioned(
                                  left: 3, top: 0, bottom: 0, width: 76,
                                  child: Center(child: Text(
                                    track.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontSize: 8, color: theme.colorScheme.onSurface.withValues(alpha: .72)),
                                  )),
                                ),
                                Positioned.fill(
                                  child: Container(
                                    margin: const EdgeInsets.symmetric(vertical: 3),
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.onSurface.withValues(alpha: .035),
                                      borderRadius: BorderRadius.circular(7),
                                    ),
                                  ),
                                ),
                                for (final clip in track.clips)
                                  Positioned(
                                    left: 84 + clip.startMs / 1000 * _pixelsPerSecond,
                                    top: 5,
                                    bottom: 5,
                                    width: (clip.durationMs / 1000 * _pixelsPerSecond)
                                        .clamp(48.0, contentWidth).toDouble(),
                                    child: GestureDetector(
                                      onTap: () => onSelectClip(clip.id),
                                      onHorizontalDragUpdate: track.locked ? null : (details) {
                                        final deltaMs = (details.delta.dx / _pixelsPerSecond * 1000).round();
                                        onMoveClip(track.id, clip.id, (clip.startMs + deltaMs).clamp(0, duration).toInt());
                                      },
                                      child: AnimatedContainer(
                                        duration: const Duration(milliseconds: 120),
                                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: _trackColor(track.kind).withValues(alpha: selectedClipId == clip.id ? .95 : .65),
                                          borderRadius: BorderRadius.circular(7),
                                          border: Border.all(
                                            color: selectedClipId == clip.id ? Colors.white : Colors.white.withValues(alpha: .18),
                                            width: selectedClipId == clip.id ? 1.5 : .7,
                                          ),
                                        ),
                                        child: Row(children: [
                                          Icon(_trackIcon(track.kind), size: 13, color: Colors.white),
                                          const SizedBox(width: 5),
                                          Expanded(child: Text(
                                            clip.sourcePath.split('/').last,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700),
                                          )),
                                        ]),
                                      ),
                                    ),
                                  ),
                              ]),
                            );
                          },
                        ),
                      ),
                    ]),
                    Positioned(
                      left: 84 + playheadMs / 1000 * _pixelsPerSecond,
                      top: 0,
                      bottom: 0,
                      child: IgnorePointer(child: Container(width: 1.5, color: theme.colorScheme.secondary)),
                    ),
                  ]),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 3, 12, 7),
            child: Wrap(spacing: 12, children: [
              _Legend(color: _trackColor(TrackKind.video), label: 'فيديو'),
              _Legend(color: _trackColor(TrackKind.image), label: 'صور'),
              _Legend(color: _trackColor(TrackKind.audio), label: 'صوت'),
              _Legend(color: _trackColor(TrackKind.text), label: 'نص'),
            ]),
          ),
        ],
      ),
    );
  }

  Color _trackColor(TrackKind kind) {
    switch (kind) {
      case TrackKind.video: return const Color(0xff6655d9);
      case TrackKind.image: return const Color(0xff258f83);
      case TrackKind.audio: return const Color(0xffb87932);
      case TrackKind.text: return const Color(0xffbd5b91);
      case TrackKind.overlay: return const Color(0xff477eae);
      case TrackKind.effect: return const Color(0xff687b8b);
    }
  }

  IconData _trackIcon(TrackKind kind) {
    switch (kind) {
      case TrackKind.video: return Icons.movie_outlined;
      case TrackKind.image: return Icons.image_outlined;
      case TrackKind.audio: return Icons.graphic_eq_rounded;
      case TrackKind.text: return Icons.text_fields_rounded;
      case TrackKind.overlay: return Icons.layers_outlined;
      case TrackKind.effect: return Icons.auto_awesome_outlined;
    }
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
    const SizedBox(width: 4),
    Text(label, style: const TextStyle(fontSize: 9)),
  ]);
}

class _TimelineRulerPainter extends CustomPainter {
  const _TimelineRulerPainter({required this.durationMs, required this.pixelsPerSecond, required this.color});
  final int durationMs;
  final double pixelsPerSecond;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color..strokeWidth = .7;
    final seconds = (durationMs / 1000).ceil();
    for (var second = 0; second <= seconds; second++) {
      final x = 84 + second * pixelsPerSecond;
      canvas.drawLine(Offset(x, second % 5 == 0 ? 7 : 12), Offset(x, size.height), paint);
      if (second % 5 == 0) {
        final label = (second ~/ 60).toString().padLeft(2, '0') + ':' +
            (second % 60).toString().padLeft(2, '0');
        final text = TextPainter(
          text: TextSpan(text: label, style: TextStyle(color: color, fontSize: 8)),
          textDirection: TextDirection.ltr,
        )..layout();
        text.paint(canvas, Offset(x + 3, 0));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TimelineRulerPainter oldDelegate) =>
      oldDelegate.durationMs != durationMs ||
      oldDelegate.pixelsPerSecond != pixelsPerSecond ||
      oldDelegate.color != color;
}
