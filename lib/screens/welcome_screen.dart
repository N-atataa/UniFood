import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/device_location.dart';
import '../widgets/unifood_logo.dart';

const welcomePreference = 'unifood.welcome.v1';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key, required this.onContinue});
  final VoidCallback onContinue;
  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  bool busy = false;
  Future<void> finish(bool enable) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      if (enable) await requestLocationAccess();
    } catch (_) {
      // Permission is optional; My Location remains available on the map.
    }
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool(welcomePreference, true);
    } catch (_) {
      // Continue for this launch even if local storage is unavailable.
    }
    if (mounted) widget.onContinue();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Center(child: UniFoodLogo(size: 88)),
                const SizedBox(height: 24),
                Text(
                  'Welcome to UniFood',
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Use your location to discover nearby campus outlets and estimate straight-line distances. You can still browse and order without it, or enable it later from the outlet map.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: busy ? null : () => finish(true),
                  child: const Text('Enable Location'),
                ),
                TextButton(
                  onPressed: busy ? null : () => finish(false),
                  child: const Text('Maybe Later'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
