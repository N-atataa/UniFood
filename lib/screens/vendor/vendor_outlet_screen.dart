import 'package:flutter/material.dart';

import 'vendor_home_screen.dart';
import 'vendor_store.dart';

/// Outlet setup (first time, after registration) and outlet editing (Outlet tab).
class VendorOutletScreen extends StatefulWidget {
  /// true = first-time setup screen with its own app bar.
  final bool isSetup;

  const VendorOutletScreen({super.key, this.isSetup = false});

  @override
  State<VendorOutletScreen> createState() => _VendorOutletScreenState();
}

class _VendorOutletScreenState extends State<VendorOutletScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _location;
  late final TextEditingController _phone;
  late final TextEditingController _open;
  late final TextEditingController _close;

  @override
  void initState() {
    super.initState();
    final outlet = VendorStore.instance.outlet;
    final setup = widget.isSetup;
    _name = TextEditingController(text: setup ? '' : outlet.name);
    _location = TextEditingController(text: setup ? '' : outlet.location);
    _phone = TextEditingController(text: setup ? '' : outlet.phone);
    _open = TextEditingController(text: setup ? '8:00 AM' : outlet.openTime);
    _close = TextEditingController(text: setup ? '6:00 PM' : outlet.closeTime);
  }

  @override
  void dispose() {
    _name.dispose();
    _location.dispose();
    _phone.dispose();
    _open.dispose();
    _close.dispose();
    super.dispose();
  }

  /// Reads times such as "8:00 AM" or "18:00". Returns null if unreadable.
  TimeOfDay? _parseTime(String text) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})\s*([AaPp][Mm])?$')
        .firstMatch(text.trim());
    if (match == null) return null;

    var hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final period = match.group(3)?.toLowerCase();

    if (period != null) {
      if (hour < 1 || hour > 12) return null;
      if (period == 'pm' && hour != 12) hour += 12;
      if (period == 'am' && hour == 12) hour = 0;
    }
    if (hour > 23 || minute > 59) return null;
    return TimeOfDay(hour: hour, minute: minute);
  }

  Future<void> _pickTime(TextEditingController controller) async {
    final picked = await showTimePicker(
      context: context,
      initialTime:
          _parseTime(controller.text) ?? const TimeOfDay(hour: 8, minute: 0),
    );
    if (picked != null && mounted) {
      controller.text = picked.format(context);
    }
  }

  String? _required(String? value, String message) {
    if ((value ?? '').trim().isEmpty) return message;
    return null;
  }

  String? _validatePhone(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'[\s-]'), '');
    if (!RegExp(r'^\+?\d{9,13}$').hasMatch(digits)) {
      return 'Enter a valid phone number, for example 0123456789.';
    }
    return null;
  }

  /// Error prevention: the closing time must be later than the opening time.
  String? _validateClose(String? value) {
    final missing = _required(value, 'Choose a time.');
    if (missing != null) return missing;

    final open = _parseTime(_open.text);
    final close = _parseTime(value!);
    if (open == null || close == null) return null;

    final openMinutes = open.hour * 60 + open.minute;
    final closeMinutes = close.hour * 60 + close.minute;
    if (closeMinutes <= openMinutes) {
      return 'Closing time must be after opening time.';
    }
    return null;
  }

  void _save() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    VendorStore.instance.updateOutlet(
      name: _name.text.trim(),
      location: _location.text.trim(),
      phone: _phone.text.trim(),
      openTime: _open.text.trim(),
      closeTime: _close.text.trim(),
    );

    if (widget.isSetup) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const VendorHomeScreen()),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Outlet details saved.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    // The form sits at the top (no vertical centring) and is centred
    // horizontally on wide screens.
    final form = SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!widget.isSetup) ...[
                  Text('Outlet Information', style: textTheme.headlineSmall),
                  const SizedBox(height: 4),
                ],
                Text(
                  widget.isSetup
                      ? 'Tell students about your outlet. You can change this later.'
                      : 'Edit your outlet information and operating hours.',
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _name,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Outlet name',
                    prefixIcon: Icon(Icons.storefront_outlined),
                  ),
                  validator: (v) => _required(v, 'Please enter your outlet name.'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _location,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Location on campus',
                    prefixIcon: Icon(Icons.place_outlined),
                  ),
                  validator: (v) => _required(v, 'Please enter your location.'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Contact number',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  validator: _validatePhone,
                ),
                const SizedBox(height: 24),
                Text('Operating hours', style: textTheme.titleMedium),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _open,
                        readOnly: true,
                        onTap: () => _pickTime(_open),
                        decoration: const InputDecoration(
                          labelText: 'Opens',
                          prefixIcon: Icon(Icons.access_time),
                        ),
                        validator: (v) => _required(v, 'Choose a time.'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _close,
                        readOnly: true,
                        onTap: () => _pickTime(_close),
                        decoration: const InputDecoration(
                          labelText: 'Closes',
                          prefixIcon: Icon(Icons.access_time_filled),
                        ),
                        validator: _validateClose,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 52,
                  child: FilledButton(
                    onPressed: _save,
                    child: Text(
                      widget.isSetup ? 'Save and continue' : 'Save changes',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (widget.isSetup) {
      return Scaffold(
        appBar: AppBar(title: const Text('Set up your outlet')),
        body: SafeArea(child: form),
      );
    }
    return form;
  }
}