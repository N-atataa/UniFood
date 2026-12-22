import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:image_picker/image_picker.dart';

import '../../services/media_service.dart';
import '../../widgets/top_notification.dart';

class VendorMediaPicker extends StatefulWidget {
  const VendorMediaPicker({
    super.key,
    required this.title,
    required this.path,
    this.upload,
    this.onSelected,
    this.draft,
    this.readOnly = false,
    required this.enabled,
    this.isQr = false,
  });
  final String title;
  final String path;
  final Future<String> Function(Uint8List)? upload;
  final ValueChanged<Uint8List?>? onSelected;
  final Uint8List? draft;
  final bool readOnly;
  final bool enabled;
  final bool isQr;

  @override
  State<VendorMediaPicker> createState() => _VendorMediaPickerState();
}

class _VendorMediaPickerState extends State<VendorMediaPicker> {
  late String _path = widget.path;
  Stream<Uint8List?>? _image;
  static bool _pickerActive = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _watch();
  }

  @override
  void didUpdateWidget(covariant VendorMediaPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path) {
      _path = widget.path;
      _watch();
    }
  }

  void _watch() {
    _image = _path.isEmpty ? null : MediaService().watchImageBytes(_path);
  }

  Future<void> _pick() async {
    if (_pickerActive || _busy || !widget.enabled) return;
    _pickerActive = true;
    setState(() => _busy = true);
    try {
      final source = await showModalBottomSheet<ImageSource>(
        context: context,
        builder: (sheet) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text('Take a photo'),
                onTap: () => Navigator.pop(sheet, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Choose from gallery'),
                onTap: () => Navigator.pop(sheet, ImageSource.gallery),
              ),
              ListTile(
                title: const Text('Cancel'),
                onTap: () => Navigator.pop(sheet),
              ),
            ],
          ),
        ),
      );
      if (source == null || !mounted) return;
      final file = await ImagePicker().pickImage(source: source);
      if (file == null || !mounted) return;
      if (await file.length() > MediaService.maxImageSizeBytes) {
        throw ArgumentError('Choose a PNG or JPEG no larger than 200 KB.');
      }
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      final png =
          bytes.length >= 8 &&
          bytes.take(8).join(',') == '137,80,78,71,13,10,26,10';
      final jpeg =
          bytes.length >= 3 &&
          bytes[0] == 255 &&
          bytes[1] == 216 &&
          bytes[2] == 255;
      if (!png && !jpeg) {
        throw const FormatException('Choose a PNG or JPEG image.');
      }
      final decoded = await decodeImageFromList(bytes);
      decoded.dispose();
      if (!mounted) return;
      if (widget.onSelected != null) {
        widget.onSelected!(bytes);
        return;
      }
      final path = await widget.upload!(bytes);
      if (!mounted) return;
      setState(() {
        _path = path;
        _watch();
      });
      showTopNotification(context, '${widget.title} uploaded.');
    } on PlatformException catch (e) {
      if (mounted) {
        showTopNotification(
          context,
          e.code.contains('denied')
              ? 'Photo access denied. Allow access in device settings or choose another source.'
              : e.message ?? 'Unable to select an image.',
          isError: true,
        );
      }
    } catch (e) {
      if (mounted) {
        showTopNotification(context, 'Upload failed: $e', isError: true);
      }
    } finally {
      _pickerActive = false;
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.title, style: Theme.of(context).textTheme.titleMedium),
          if (widget.draft != null)
            Image.memory(widget.draft!, height: 140, fit: BoxFit.contain)
          else if (_image != null)
            StreamBuilder<Uint8List?>(
              stream: _image,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final bytes = snapshot.data;
                if (snapshot.hasError || bytes == null) {
                  return const Text('Image unavailable.');
                }
                return Image.memory(
                  bytes,
                  height: widget.isQr ? 180 : 140,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) =>
                      const Text('Unable to display image.'),
                );
              },
            )
          else
            Text(
              widget.onSelected != null
                  ? 'No photo selected.'
                  : 'No image uploaded.',
            ),
          if (!widget.readOnly) ...[
            const SizedBox(height: 8),
            Text(
              widget.onSelected != null
                  ? 'Optional photo. Not uploaded until you submit.'
                  : 'Uploads save immediately. Cancel does not undo a saved upload.',
            ),
            const Text('PNG or JPEG, maximum 200 KB.'),
            if (widget.isQr)
              const Text(
                'Use the correct outlet payment QR. For testing, use a test-only QR.',
              ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _busy || !widget.enabled ? null : _pick,
              icon: Icon(
                widget.isQr ? Icons.qr_code : Icons.add_a_photo_outlined,
              ),
              label: Text(
                _busy
                    ? 'Please wait...'
                    : widget.isQr
                    ? 'Upload QR Code'
                    : _path.isEmpty && widget.draft == null
                    ? 'Upload Photo'
                    : 'Change Photo',
              ),
            ),
            if (widget.draft != null)
              TextButton(
                onPressed: widget.enabled && !_busy
                    ? () => widget.onSelected!(null)
                    : null,
                child: const Text("Remove selected photo"),
              ),
          ],
        ],
      ),
    ),
  );
}
