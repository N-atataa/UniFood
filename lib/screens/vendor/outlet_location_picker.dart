import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/outlet_service.dart';
import '../../utils/device_location.dart';
import '../../widgets/top_notification.dart';

bool isOutletMapPoint(LatLng p) =>
    p.latitude.isFinite &&
    p.longitude.isFinite &&
    p.latitude.abs() <= 85.0511 &&
    p.longitude.abs() <= 180 &&
    (p.latitude != 0 || p.longitude != 0);

class OutletLocationPicker extends StatefulWidget {
  const OutletLocationPicker({super.key, this.initial});
  final LatLng? initial;
  @override
  State<OutletLocationPicker> createState() => _OutletLocationPickerState();
}

class _OutletLocationPickerState extends State<OutletLocationPicker> {
  final _controller = MapController();
  late LatLng? _pin = widget.initial;
  bool _locating = false;
  bool _interacted = false;
  bool _tileErrorShown = false;
  int _selectionRevision = 0;

  Future<void> _frameCampus() async {
    if (_pin != null) return;
    try {
      final outlets = await OutletService().getVisibleOutlets();
      if (!mounted || _interacted) return;
      final points = outlets
          .map((o) => LatLng(o.latitude, o.longitude))
          .where(isOutletMapPoint)
          .toSet()
          .toList();
      if (points.length == 1) {
        _controller.move(points.first, 17);
      } else if (points.length > 1) {
        _controller.fitCamera(
          CameraFit.coordinates(
            coordinates: points,
            padding: const EdgeInsets.all(48),
            maxZoom: 17,
          ),
        );
      }
    } catch (_) {
      // The campus camera is usable even when there are no accessible outlets.
    }
  }

  void _select(LatLng point) {
    if (!isOutletMapPoint(point)) {
      showTopNotification(
        context,
        'Choose a location that can be shown on the outlet map.',
        isError: true,
      );
      return;
    }
    setState(() {
      _interacted = true;
      _selectionRevision++;
      _pin = point;
    });
  }

  Future<void> _locate() async {
    if (_locating) return;
    final revision = _selectionRevision;
    _interacted = true;
    setState(() => _locating = true);
    try {
      final point = await getDeviceLocation();
      if (!mounted || revision != _selectionRevision) return;
      _select(point);
      if (isOutletMapPoint(point)) _controller.move(point, 17);
    } catch (e) {
      if (mounted && revision == _selectionRevision) {
        showTopNotification(
          context,
          '${e.toString().replaceFirst("Exception: ", "")} Tap the map to select manually.',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Outlet location')),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: FlutterMap(
              mapController: _controller,
              options: MapOptions(
                initialCenter: widget.initial ?? const LatLng(1.464, 110.427),
                initialZoom: widget.initial == null ? 15 : 17,
                maxZoom: 19,
                onMapReady: _frameCampus,
                onTap: (_, point) => _select(point),
                onPositionChanged: (_, gesture) {
                  if (gesture) _interacted = true;
                },
              ),
              children: _layers(
                context,
                _pin,
                onTileError: () {
                  if (_tileErrorShown || !mounted) return;
                  _tileErrorShown = true;
                  showTopNotification(
                    context,
                    'Map tiles could not load. Check your connection or use your current location.',
                    isError: true,
                  );
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Text(
                  _pin == null
                      ? 'Tap the map to place the outlet pin.'
                      : 'Tap again to move the pin: ${_pin!.latitude.toStringAsFixed(5)}, ${_pin!.longitude.toStringAsFixed(5)}',
                ),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _locating ? null : _locate,
                      icon: const Icon(Icons.my_location),
                      label: Text(
                        _locating
                            ? 'Getting location…'
                            : 'Use Current Location',
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: _pin == null
                          ? null
                          : () => Navigator.pop(context, _pin),
                      child: const Text('Confirm Location'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class OutletLocationPreview extends StatelessWidget {
  const OutletLocationPreview({super.key, required this.point});
  final LatLng point;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 150,
    child: FlutterMap(
      key: ValueKey(point),
      options: MapOptions(
        initialCenter: point,
        initialZoom: 16,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.none,
        ),
      ),
      children: _layers(context, point),
    ),
  );
}

List<Widget> _layers(
  BuildContext context,
  LatLng? point, {
  VoidCallback? onTileError,
}) => [
  TileLayer(
    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    userAgentPackageName: 'unifood-a947c',
    maxNativeZoom: 19,
    errorTileCallback: (_, error, stack) => onTileError?.call(),
  ),
  if (point != null)
    MarkerLayer(
      markers: [
        Marker(
          point: point,
          alignment: Alignment.topCenter,
          width: 40,
          height: 40,
          child: IgnorePointer(
            child: Icon(
              Icons.location_on,
              size: 40,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
      ],
    ),
  SimpleAttributionLayer.singleLink(
    text: '© OpenStreetMap contributors',
    onTap: () => launchUrl(
      Uri.parse('https://www.openstreetmap.org/copyright'),
      mode: LaunchMode.externalApplication,
    ),
  ),
];
