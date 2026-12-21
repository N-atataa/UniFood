import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../services/media_service.dart';
import '../theme/unifood_theme.dart';

/// Reads stored Firestore image bytes through the existing protected service.
/// A missing or unreadable image gets an accessible neutral fallback.
class MediaThumbnail extends StatefulWidget {
  const MediaThumbnail({
    super.key,
    required this.path,
    this.width = 72,
    this.height = 72,
    this.fallbackIcon = Icons.restaurant_menu,
  });

  final String path;
  final double width;
  final double height;
  final IconData fallbackIcon;

  @override
  State<MediaThumbnail> createState() => _MediaThumbnailState();
}

class _MediaThumbnailState extends State<MediaThumbnail> {
  Stream<Uint8List?>? _stream;

  @override
  void initState() {
    super.initState();
    _bindImage();
  }

  @override
  void didUpdateWidget(covariant MediaThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path) {
      _bindImage();
    }
  }

  void _bindImage() {
    _stream = widget.path.isEmpty
        ? null
        : MediaService().watchImageBytes(widget.path);
  }

  Widget _fallback() => ColoredBox(
    color: UfColors.surface,
    child: Center(child: Icon(widget.fallbackIcon, color: UfColors.navy)),
  );

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: _stream == null
            ? _fallback()
            : StreamBuilder<Uint8List?>(
                key: ValueKey(widget.path),
                stream: _stream,
                builder: (context, snapshot) {
                  final bytes = snapshot.data;
                  if (snapshot.hasError || bytes == null || bytes.isEmpty) {
                    return _fallback();
                  }
                  return Image.memory(
                    bytes,
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                    errorBuilder: (context, error, stackTrace) => _fallback(),
                  );
                },
              ),
      ),
    );
  }
}
