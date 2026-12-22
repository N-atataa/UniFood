import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

Future<void>? _pendingPermission;

Future<void> requestLocationAccess() => _pendingPermission ??=
    _checkLocationAccess().whenComplete(() => _pendingPermission = null);

Future<void> _checkLocationAccess() async {
  var permission = await Geolocator.checkPermission();

  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }

  if (permission == LocationPermission.deniedForever) {
    throw Exception(
      'Location access is disabled. Enable it in your app settings.',
    );
  }

  if (permission != LocationPermission.whileInUse &&
      permission != LocationPermission.always) {
    throw Exception('Location permission was not granted.');
  }
}

Future<LatLng> getDeviceLocation() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw Exception('Please enable location services in your device settings.');
  }

  await requestLocationAccess();

  final position = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.high,
      timeLimit: Duration(seconds: 20),
    ),
  );

  return LatLng(position.latitude, position.longitude);
}

String formatDistance(LatLng from, LatLng to) {
  final metres = Geolocator.distanceBetween(
    from.latitude,
    from.longitude,
    to.latitude,
    to.longitude,
  );

  if (metres < 1000) {
    return '${metres.round()} m away (approx.)';
  }

  return '${(metres / 1000).toStringAsFixed(1)} km away (approx.)';
}
