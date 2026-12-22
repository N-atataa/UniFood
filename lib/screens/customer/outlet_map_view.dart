import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/outlet_model.dart';
import '../../utils/display_format.dart';
import '../../utils/device_location.dart';

bool hasMappableLocation(OutletModel outlet) {
  final lat = outlet.latitude;
  final lng = outlet.longitude;

  return lat.isFinite &&
      lng.isFinite &&
      lat.abs() <= 85.0511 &&
      lng.abs() <= 180 &&
      !(lat == 0 && lng == 0);
}

class OutletMapView extends StatefulWidget {
  const OutletMapView({
    super.key,
    required this.outlets,
    this.location,
    this.onLocated,
    required this.onOpenOutlet,
  });

  final LatLng? location;
  final ValueChanged<LatLng>? onLocated;
  final List<OutletModel> outlets;
  final ValueChanged<OutletModel> onOpenOutlet;

  @override
  State<OutletMapView> createState() => _OutletMapViewState();
}

class _OutletMapViewState extends State<OutletMapView> {
  late LatLng? _myLocation = widget.location;
  bool _locating = false;
  bool _focusOnMe = false;
  int _locationRevision = 0;

  Future<void> _locateMe() async {
    if (_locating) return;

    setState(() => _locating = true);

    try {
      final location = await getDeviceLocation();

      if (!mounted) return;

      setState(() {
        _myLocation = location;
        _focusOnMe = true;
        _locationRevision++;
      });
      widget.onLocated?.call(location);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) {
        setState(() => _locating = false);
      }
    }
  }

  Future<void> _showOutlet(BuildContext context, OutletModel outlet) async {
    final myLocation = _myLocation;

    final openMenu = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  outlet.name,
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(outlet.address),
                if (myLocation != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    formatDistance(
                      myLocation,
                      LatLng(outlet.latitude, outlet.longitude),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Text(formatHours(outlet.openingTime, outlet.closingTime)),
                const SizedBox(height: 8),
                Text(
                  outlet.isOpen ? 'Open' : 'Closed',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: outlet.isOpen
                        ? Colors.green.shade800
                        : Colors.red.shade800,
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () => Navigator.pop(sheetContext, true),
                  child: const Text('View Menu'),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (openMenu == true && context.mounted) {
      widget.onOpenOutlet(outlet);
    }
  }

  @override
  Widget build(BuildContext context) {
    final myLocation = _myLocation;

    final locatedOutlets = widget.outlets
        .where((outlet) => outlet.isVisible && hasMappableLocation(outlet))
        .toList();

    if (locatedOutlets.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No map locations available. Switch to List view '
            'to browse outlets.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final points = locatedOutlets
        .map((outlet) => LatLng(outlet.latitude, outlet.longitude))
        .toSet()
        .toList();

    final mapKey =
        locatedOutlets
            .map(
              (outlet) =>
                  '${outlet.outletId}:${outlet.latitude}:${outlet.longitude}',
            )
            .toList()
          ..sort();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: _locating ? null : _locateMe,
                icon: const Icon(Icons.my_location),
                label: Text(_locating ? 'Getting location...' : 'My Location'),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  setState(() {
                    _focusOnMe = false;
                    _locationRevision++;
                  });
                },
                icon: const Icon(Icons.storefront_outlined),
                label: const Text('Show Outlets'),
              ),
            ],
          ),
        ),
        Expanded(
          child: FlutterMap(
            key: ValueKey('${mapKey.join('|')}:$_locationRevision'),
            options: myLocation != null && _focusOnMe
                ? MapOptions(
                    initialCenter: myLocation,
                    initialZoom: 17,
                    maxZoom: 19,
                  )
                : points.length == 1
                ? MapOptions(
                    initialCenter: points.first,
                    initialZoom: 17,
                    maxZoom: 19,
                  )
                : MapOptions(
                    initialCameraFit: CameraFit.coordinates(
                      coordinates: points,
                      padding: const EdgeInsets.all(48),
                      maxZoom: 17,
                    ),
                    maxZoom: 19,
                  ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'unifood-a947c',
                maxNativeZoom: 19,
              ),
              MarkerLayer(
                markers: locatedOutlets.map((outlet) {
                  return Marker(
                    point: LatLng(outlet.latitude, outlet.longitude),
                    width: 48,
                    height: 48,
                    child: IconButton(
                      tooltip:
                          '${outlet.name} - ${outlet.isOpen ? 'Open' : 'Closed'}',
                      onPressed: () => _showOutlet(context, outlet),
                      icon: Icon(
                        Icons.location_on,
                        size: 38,
                        color: outlet.isOpen
                            ? Colors.green.shade700
                            : Colors.red.shade700,
                      ),
                    ),
                  );
                }).toList(),
              ),
              if (myLocation != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: myLocation,
                      width: 24,
                      height: 24,
                      child: IgnorePointer(
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.blue,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              SimpleAttributionLayer.singleLink(
                text: '© OpenStreetMap contributors',
                onTap: () async {
                  await launchUrl(
                    Uri.parse('https://www.openstreetmap.org/copyright'),
                    mode: LaunchMode.externalApplication,
                  );
                },
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Wrap(
            spacing: 16,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.location_on, color: Colors.green.shade700),
                  const Text('Open'),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.location_on, color: Colors.red.shade700),
                  const Text('Closed'),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.circle, size: 14, color: Colors.blue),
                  const SizedBox(width: 4),
                  const Text('My location'),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
