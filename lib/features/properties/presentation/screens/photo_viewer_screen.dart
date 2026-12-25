import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import '../../../../core/ui/gruha_ui.dart';

/// Full-screen photos: swipe between them, pinch to zoom.
class PhotoViewerScreen extends StatefulWidget {
  final List<String> images;
  final int initialIndex;

  const PhotoViewerScreen({super.key, required this.images, this.initialIndex = 0});

  static Future<void> open(BuildContext context, List<String> images, int index) =>
      Navigator.of(context, rootNavigator: true).push(
        PageRouteBuilder<void>(
          pageBuilder: (_, __, ___) =>
              PhotoViewerScreen(images: images, initialIndex: index),
          transitionsBuilder: (_, a, __, child) =>
              FadeTransition(opacity: a, child: child),
        ),
      );

  @override
  State<PhotoViewerScreen> createState() => _PhotoViewerScreenState();
}

class _PhotoViewerScreenState extends State<PhotoViewerScreen> {
  late final _pages = PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;
  bool _zoomed = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const white = Color(0xFFFFFFFF);
    return ColoredBox(
      color: const Color(0xFF000000),
      child: SafeArea(
        child: Stack(
          children: [
            PageView.builder(
              controller: _pages,
              // Swiping pans the photo while it is zoomed in.
              physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
              onPageChanged: (i) => setState(() => _index = i),
              itemCount: widget.images.length,
              itemBuilder: (_, i) => _ZoomablePhoto(
                url: widget.images[i],
                onZoom: (z) {
                  if (z != _zoomed) setState(() => _zoomed = z);
                },
              ),
            ),
            Positioned(
              top: 8,
              left: 8,
              child: GruhaIconButton(
                icon: GruhaIcons.arrowLeft,
                circle: true,
                backgroundColor: const Color(0x66000000),
                color: white,
                semanticLabel: 'Close photos',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            Positioned(
              bottom: 16,
              left: 0,
              right: 0,
              child: Text(
                '${_index + 1} of ${widget.images.length}',
                textAlign: TextAlign.center,
                style: context.gType.label.copyWith(color: white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ZoomablePhoto extends StatefulWidget {
  final String url;
  final ValueChanged<bool> onZoom;

  const _ZoomablePhoto({required this.url, required this.onZoom});

  @override
  State<_ZoomablePhoto> createState() => _ZoomablePhotoState();
}

class _ZoomablePhotoState extends State<_ZoomablePhoto> {
  final _view = TransformationController();

  @override
  void dispose() {
    _view.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return InteractiveViewer(
      transformationController: _view,
      maxScale: 4,
      onInteractionEnd: (_) =>
          widget.onZoom(_view.value.getMaxScaleOnAxis() > 1.05),
      child: Center(
        child: CachedNetworkImage(
          imageUrl: widget.url,
          fit: BoxFit.contain,
          errorWidget: (_, __, ___) => const GruhaIcon(GruhaIcons.home,
              size: 40, color: Color(0xFF667085)),
        ),
      ),
    );
  }
}
