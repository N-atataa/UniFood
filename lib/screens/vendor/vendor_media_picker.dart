import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/media_service.dart';

class VendorMediaPicker extends StatefulWidget {
  const VendorMediaPicker({
    super.key,
    required this.title,
    required this.path,
    required this.upload,
    required this.enabled,
    this.isQr = false,
  });
  final String title;
  final String path;
  final Future<String> Function(Uint8List) upload;
  final bool enabled;
  final bool isQr;

  @override
  State<VendorMediaPicker> createState() => _VendorMediaPickerState();
}

class _VendorMediaPickerState extends State<VendorMediaPicker> {
  late String _path = widget.path;
  Stream<Uint8List?>? _image;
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
    if (_busy || !widget.enabled) return;
    setState(() => _busy = true);
    try {
      final file = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (file == null || !mounted) return;
      if (await file.length() > MediaService.maxImageSizeBytes) {
        throw ArgumentError('Choose a PNG or JPEG no larger than 200 KB.');
      }
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      final path = await widget.upload(bytes);
      if (!mounted) return;
      setState(() {
        _path = path;
        _watch();
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('${widget.title} uploaded.')));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Upload failed: $e')));
      }
    } finally {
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
          if (_image != null)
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
            const Text('No image uploaded.'),
          const SizedBox(height: 8),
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
                  ? 'Uploading...'
                  : _path.isEmpty
                  ? 'Choose image'
                  : 'Replace image',
            ),
          ),
        ],
      ),
    ),
  );
}
