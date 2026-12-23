import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show SystemNavigator;

import 'package:latlong2/latlong.dart';

import 'outlet_location_picker.dart';
import '../../utils/display_format.dart';
import '../../widgets/top_notification.dart';

import '../../services/outlet_service.dart';
import 'vendor_media_picker.dart';
import 'vendor_store.dart';

/// Outlet registration and editing using the existing backend schema.
class VendorOutletScreen extends StatefulWidget {
  const VendorOutletScreen({
    super.key,
    required this.store,
    this.isSetup = false,
  });
  final VendorStore store;
  final bool isSetup;

  @override
  State<VendorOutletScreen> createState() => _VendorOutletScreenState();
}

class _VendorOutletScreenState extends State<VendorOutletScreen> {
  @override
  Widget build(BuildContext context) {
    if (widget.isSetup) {
      return _OutletForm(store: widget.store, isSetup: true);
    }

    final outlet = widget.store.outlet;
    if (outlet == null) {
      return const Center(child: Text('Outlet unavailable.'));
    }

    final point = LatLng(outlet.latitude, outlet.longitude);
    final theme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Outlet profile', style: theme.headlineSmall),
        const SizedBox(height: 12),

        VendorMediaPicker(
          title: 'Outlet photo',
          path: outlet.imagePath,
          enabled: false,
          readOnly: true,
        ),
        const SizedBox(height: 12),

        Card(
          color: Colors.white,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Outlet information', style: theme.titleMedium),
                const SizedBox(height: 8),
                Text(outlet.name, style: theme.titleMedium),
                if (outlet.description.isNotEmpty) Text(outlet.description),

                const Divider(height: 32),

                Text('Address and location', style: theme.titleMedium),
                const SizedBox(height: 8),
                Text(outlet.address),
                if (isOutletMapPoint(point))
                  OutletLocationPreview(point: point),
                const SizedBox(height: 8),
                Text(
                  'Coordinates: ${outlet.location.latitude}, ${outlet.location.longitude}',
                ),

                const Divider(height: 32),

                Text('Operating hours and days', style: theme.titleMedium),
                const SizedBox(height: 8),
                Text(formatHours(outlet.openingTime, outlet.closingTime)),
                Text(outlet.operatingDays.join(', ')),
                const SizedBox(height: 12),

                VendorMediaPicker(
                  title: 'Payment QR code',
                  path: outlet.paymentQrPath,
                  isQr: true,
                  enabled: false,
                  readOnly: true,
                ),
                const SizedBox(height: 12),

                FilledButton.icon(
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit outlet profile'),
                  onPressed: widget.store.busy
                      ? null
                      : () => Navigator.of(context).push<void>(
                          MaterialPageRoute(
                            builder: (_) => Scaffold(
                              appBar: AppBar(
                                title: const Text('Edit outlet profile'),
                              ),
                              body: _OutletForm(store: widget.store),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _OutletForm extends StatefulWidget {
  const _OutletForm({required this.store, this.isSetup = false});
  final VendorStore store;
  final bool isSetup;
  @override
  State<_OutletForm> createState() => _OutletFormState();
}

class _OutletFormState extends State<_OutletForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name, _address, _description, _open, _close;
  late final Set<String> _days;
  late String _openingValue, _closingValue;
  LatLng? _location;
  bool _saving = false;
  bool _confirming = false;
  Object get _draft => (
    _name.text,
    _address.text,
    _description.text,
    _location,
    _openingValue,
    _closingValue,
    OutletService.validOperatingDays.where(_days.contains).join(','),
  );
  late final Object _initialDraft;

  @override
  void initState() {
    super.initState();
    final outlet = widget.store.outlet;
    _name = TextEditingController(text: outlet?.name ?? '');
    _address = TextEditingController(text: outlet?.address ?? '');
    _description = TextEditingController(text: outlet?.description ?? '');
    if (outlet != null) {
      final point = LatLng(outlet.latitude, outlet.longitude);
      if (isOutletMapPoint(point)) _location = point;
    }
    _openingValue = outlet?.openingTime ?? '08:00';
    _closingValue = outlet?.closingTime ?? '18:00';
    _open = TextEditingController(text: formatClock(_openingValue));
    _close = TextEditingController(text: formatClock(_closingValue));
    _days = {...?outlet?.operatingDays};
    _initialDraft = _draft;
  }

  Future<void> _leave() async {
    if (_saving || widget.store.busy || _confirming) return;
    if (_initialDraft != _draft) {
      _confirming = true;
      final discard = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Discard unsaved changes?'),
          content: const Text('Your unsaved outlet details will be lost.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Keep editing'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Discard'),
            ),
          ],
        ),
      );
      _confirming = false;
      if (!mounted || discard != true) return;
    }
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else if (widget.isSetup) {
      await SystemNavigator.pop();
    }
  }

  @override
  void dispose() {
    for (final controller in [_name, _address, _description, _open, _close]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickTime(TextEditingController controller) async {
    final isOpening = identical(controller, _open);
    final parts = (isOpening ? _openingValue : _closingValue).split(':');
    final hour = parts.length == 2 ? int.tryParse(parts[0]) : null;
    final minute = parts.length == 2 ? int.tryParse(parts[1]) : null;
    final picked = await showTimePicker(
      context: context,
      initialTime:
          hour != null &&
              minute != null &&
              hour >= 0 &&
              hour < 24 &&
              minute >= 0 &&
              minute < 60
          ? TimeOfDay(hour: hour, minute: minute)
          : const TimeOfDay(hour: 8, minute: 0),
    );
    if (picked != null && mounted) {
      final value =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      if (isOpening) {
        _openingValue = value;
      } else {
        _closingValue = value;
      }
      controller.text = formatClock(value);
    }
  }

  String? _required(String? value, String message) =>
      (value ?? '').trim().isEmpty ? message : null;
  Future<void> _chooseLocation() async {
    FocusScope.of(context).unfocus();
    final point = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute(
        builder: (_) => OutletLocationPicker(initial: _location),
      ),
    );
    if (mounted && point != null) setState(() => _location = point);
  }

  Future<void> _save() async {
    if (_saving || widget.store.busy) return;
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final point = _location;
    if (point == null) {
      showTopNotification(
        context,
        'Set your outlet location before saving.',
        isError: true,
      );
      return;
    }
    if (_openingValue == _closingValue || _days.isEmpty) {
      showTopNotification(
        context,
        'Select operating days and different opening and closing times.',
        isError: true,
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.store.saveOutlet(
        name: _name.text.trim(),
        address: _address.text.trim(),
        description: _description.text.trim(),
        latitude: point.latitude,
        longitude: point.longitude,
        openingTime: _openingValue,
        closingTime: _closingValue,
        operatingDays: OutletService.validOperatingDays
            .where(_days.contains)
            .toList(),
      );
      if (mounted) {
        showTopNotification(context, 'Outlet details saved.');
        if (!widget.isSetup) Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        showTopNotification(
          context,
          'Unable to save outlet: $e',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final enabled = !_saving && !widget.store.busy;
        final outlet = widget.store.outlet;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                onChanged: () => setState(() {}),
                canPop: enabled && _initialDraft == _draft,
                onPopInvokedWithResult: (didPop, result) {
                  if (!didPop) _leave();
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (outlet != null && !widget.isSetup)
                      VendorMediaPicker(
                        title: 'Outlet photo',
                        path: outlet.imagePath,
                        enabled: enabled,
                        upload: widget.store.uploadOutletPhoto,
                      ),
                    Text(
                      widget.isSetup
                          ? 'Set up your outlet'
                          : 'Outlet Information',
                      style: theme.headlineSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.isSetup
                          ? 'Enter your outlet details. It will start closed.'
                          : 'Edit your outlet information and operating hours.',
                      style: theme.bodyMedium,
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _name,
                      enabled: enabled,
                      decoration: const InputDecoration(
                        labelText: 'Outlet name',
                        prefixIcon: Icon(Icons.storefront_outlined),
                      ),
                      validator: (v) =>
                          _required(v, 'Please enter your outlet name.'),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _description,
                      enabled: enabled,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Description (optional)',
                        prefixIcon: Icon(Icons.info_outline),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text('Address and location', style: theme.titleMedium),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _address,
                      enabled: enabled,
                      decoration: const InputDecoration(
                        labelText: 'Location on campus',
                        prefixIcon: Icon(Icons.place_outlined),
                      ),
                      validator: (v) =>
                          _required(v, 'Please enter your location.'),
                    ),
                    const SizedBox(height: 16),

                    if (_location != null)
                      Text(
                        '${_location!.latitude.toStringAsFixed(5)}, ${_location!.longitude.toStringAsFixed(5)}',
                      ),
                    OutlinedButton.icon(
                      onPressed: enabled ? _chooseLocation : null,
                      icon: const Icon(Icons.place_outlined),
                      label: Text(
                        _location == null ? 'Set Location' : 'Change Location',
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text('Operating hours and days', style: theme.titleMedium),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _open,
                            readOnly: true,
                            enabled: enabled,
                            onTap: () => _pickTime(_open),
                            decoration: const InputDecoration(
                              labelText: 'Opens',
                              prefixIcon: Icon(Icons.access_time),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _close,
                            readOnly: true,
                            enabled: enabled,
                            onTap: () => _pickTime(_close),
                            decoration: const InputDecoration(
                              labelText: 'Closes',
                              prefixIcon: Icon(Icons.access_time_filled),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text('Operating days', style: theme.titleMedium),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: OutletService.validOperatingDays
                          .map(
                            (day) => FilterChip(
                              label: Text(day.substring(0, 3)),
                              labelStyle: _days.contains(day)
                                  ? const TextStyle(color: Colors.white)
                                  : null,
                              selected: _days.contains(day),
                              onSelected: !enabled
                                  ? null
                                  : (selected) => setState(() {
                                      if (selected) {
                                        _days.add(day);
                                      } else {
                                        _days.remove(day);
                                      }
                                    }),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 24),
                    if (outlet != null && !widget.isSetup)
                      VendorMediaPicker(
                        title: 'Payment QR code',
                        path: outlet.paymentQrPath,
                        enabled: enabled,
                        upload: widget.store.uploadQr,
                        isQr: true,
                      ),
                    SizedBox(
                      child: FilledButton(
                        onPressed: enabled ? _save : null,
                        child: Text(
                          _saving
                              ? 'Saving...'
                              : widget.isSetup
                              ? 'Save and continue'
                              : 'Save Changes',
                          style: const TextStyle(fontSize: 16),
                        ),
                      ),
                    ),
                    if (outlet != null && !widget.isSetup) ...[
                      TextButton(
                        onPressed: enabled ? _leave : null,
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
