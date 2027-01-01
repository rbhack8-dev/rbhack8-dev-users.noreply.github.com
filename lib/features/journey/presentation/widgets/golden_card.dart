import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// Luxury warm metallic gold color palette used on Home & Journey cards.
abstract final class NidraGold {
  static const Color primary = Color(0xFFD4AF37);
  static const Color light = Color(0xFFF3E2A2);
  static const Color deep = Color(0xFF9F7E24);

  static const LinearGradient borderGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [light, primary, deep, primary],
  );
}

/// Reusable luxury card with a sleek metallic gold gradient border (`#D4AF37`).
class GoldenBorderCard extends StatelessWidget {
  const GoldenBorderCard({
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(18),
    this.borderRadius = 20,
    this.strokeWidth = 1.6,
    this.height,
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final double strokeWidth;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final innerColor = isDark
        ? const Color(0xFF10162E)
        : scheme.surfaceContainerLowest;

    return Container(
      height: height,
      decoration: BoxDecoration(
        gradient: NidraGold.borderGradient,
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: NidraGold.primary.withValues(alpha: isDark ? 0.14 : 0.18),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: EdgeInsets.all(strokeWidth),
      child: Material(
        color: innerColor,
        borderRadius: BorderRadius.circular(borderRadius - strokeWidth),
        child: InkWell(
          borderRadius: BorderRadius.circular(borderRadius - strokeWidth),
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Reusable embedded video player that handles real network URLs and
/// gracefully shows an upload-ready calm placeholder when `videoUrl` is empty.
class EmbeddedWellnessVideoPlayer extends StatefulWidget {
  const EmbeddedWellnessVideoPlayer({
    required this.videoUrl,
    required this.title,
    this.subtitle,
    this.aspectRatio = 16 / 9,
    super.key,
  });

  final String videoUrl;
  final String title;
  final String? subtitle;
  final double aspectRatio;

  @override
  State<EmbeddedWellnessVideoPlayer> createState() =>
      _EmbeddedWellnessVideoPlayerState();
}

class _EmbeddedWellnessVideoPlayerState
    extends State<EmbeddedWellnessVideoPlayer> {
  VideoPlayerController? _controller;
  bool _initializing = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _initIfNeeded();
  }

  @override
  void didUpdateWidget(covariant EmbeddedWellnessVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoUrl != widget.videoUrl) {
      _disposeController();
      _initIfNeeded();
    }
  }

  void _disposeController() {
    _controller?.dispose();
    _controller = null;
  }

  Future<void> _initIfNeeded() async {
    final url = widget.videoUrl.trim();
    if (url.isEmpty) {
      setState(() {
        _initializing = false;
        _failed = false;
      });
      return;
    }
    setState(() {
      _initializing = true;
      _failed = false;
    });
    try {
      final ctrl = VideoPlayerController.networkUrl(Uri.parse(url));
      await ctrl.initialize();
      if (!mounted) {
        await ctrl.dispose();
        return;
      }
      ctrl.setLooping(false);
      setState(() {
        _controller = ctrl;
        _initializing = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _initializing = false;
          _failed = true;
        });
      }
    }
  }

  @override
  void dispose() {
    _disposeController();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final ctrl = _controller;

    if (widget.videoUrl.trim().isEmpty || _failed) {
      return AspectRatio(
        aspectRatio: widget.aspectRatio,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [scheme.surfaceContainerHigh, scheme.surfaceContainer],
            ),
            border: Border.all(
              color: NidraGold.primary.withValues(alpha: 0.35),
            ),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.play_circle_outline_rounded,
                size: 40,
                color: NidraGold.primary,
              ),
              const SizedBox(height: 8),
              Text(
                widget.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _failed
                    ? 'Video unavailable right now.'
                    : (widget.subtitle ?? 'Video ready to be uploaded'),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_initializing || ctrl == null || !ctrl.value.isInitialized) {
      return AspectRatio(
        aspectRatio: widget.aspectRatio,
        child: Container(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Center(
            child: CircularProgressIndicator(color: NidraGold.primary),
          ),
        ),
      );
    }

    return AspectRatio(
      aspectRatio: widget.aspectRatio,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          alignment: Alignment.center,
          children: [
            VideoPlayer(ctrl),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                setState(() {
                  if (ctrl.value.isPlaying) {
                    ctrl.pause();
                  } else {
                    ctrl.play();
                  }
                });
              },
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: ctrl.value.isPlaying ? 0.0 : 1.0,
                child: Container(
                  color: Colors.black.withValues(alpha: 0.35),
                  child: const Center(
                    child: Icon(
                      Icons.play_circle_fill_rounded,
                      size: 56,
                      color: NidraGold.light,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: VideoProgressIndicator(
                ctrl,
                allowScrubbing: true,
                colors: const VideoProgressColors(
                  playedColor: NidraGold.primary,
                  bufferedColor: Colors.white38,
                  backgroundColor: Colors.white24,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
