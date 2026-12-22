import 'dart:typed_data';

import '../../widgets/top_notification.dart';

import 'package:material_ui/material_ui.dart';

import 'vendor_models.dart';
import 'vendor_media_picker.dart';
import 'vendor_store.dart';
import 'vendor_theme.dart';

/// Add a new menu item, or edit an existing one when [item] is given.
///
/// Follows the Task 2 Figma Add/Edit Item form: name, price (RM),
/// category chips, availability switch and a Save button.
class VendorMenuItemFormScreen extends StatefulWidget {
  final VendorMenuItem? item;
  final VendorStore store;

  const VendorMenuItemFormScreen({super.key, this.item, required this.store});

  @override
  State<VendorMenuItemFormScreen> createState() =>
      _VendorMenuItemFormScreenState();
}

class _VendorMenuItemFormScreenState extends State<VendorMenuItemFormScreen> {
  static const _categories = [
    'Rice',
    'Noodles',
    'Snacks',
    'Drinks',
    'Desserts',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _price;
  late final TextEditingController _description;
  late String _category;
  late bool _available;
  Uint8List? _photo;
  String? _createdId;
  bool _saving = false;

  bool get _isEditing => widget.item != null;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _name = TextEditingController(text: item?.name ?? '');
    _price = TextEditingController(
      text: item == null
          ? ''
          : '${item.priceSen ~/ 100}.${(item.priceSen % 100).toString().padLeft(2, '0')}',
    );
    _description = TextEditingController(text: item?.description ?? '');
    _category = item?.category ?? _categories.first;
    _available = item?.available ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _description.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    if ((value ?? '').trim().isEmpty) return 'Please enter the food name.';
    return null;
  }

  int? _parsePrice(String value) {
    final text = value.trim();
    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(text)) return null;
    final parts = text.split('.');
    final whole = int.tryParse(parts.first);
    if (whole == null || whole > 90071992547409) return null;
    final cents = parts.length == 2 ? int.parse(parts[1].padRight(2, '0')) : 0;
    return whole * 100 + cents;
  }

  String? _validatePrice(String? value) {
    final sen = _parsePrice(value ?? '');
    return sen == null || sen <= 0
        ? 'Enter a valid price, for example 6.50.'
        : null;
  }

  Future<void> _save() async {
    if (_saving || widget.store.busy) return;
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final id =
          _createdId ??
          await widget.store.saveMenuItem(
            id: widget.item?.id,
            name: _name.text.trim(),
            priceSen: _parsePrice(_price.text)!,
            category: _category,
            description: _description.text.trim(),
            available: _available,
          );
      if (!mounted) return;
      if (!_isEditing) _createdId = id;
      if (_photo != null) await widget.store.uploadMenuPhoto(id, _photo!);
      if (!mounted) return;
      showTopNotification(
        context,
        _isEditing ? 'Menu item updated.' : 'Menu item added.',
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        showTopNotification(
          context,
          _createdId == null
              ? 'Unable to save menu item: $e'
              : 'Item created. Photo upload failed: $e',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Theme(
      data: buildVendorTheme(),
      child: ListenableBuilder(
        listenable: widget.store,
        builder: (context, _) {
          final enabled =
              !_saving && !widget.store.busy && widget.store.error == null;
          final editable = enabled && _createdId == null;
          return PopScope(
            canPop: !_saving && !widget.store.busy,
            child: Scaffold(
              appBar: AppBar(
                title: Text(_isEditing ? 'Edit menu item' : 'Add menu item'),
              ),
              body: SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_isEditing)
                              VendorMediaPicker(
                                title: 'Food photo',
                                path: widget.item!.imagePath,
                                enabled: enabled,
                                upload: (bytes) => widget.store.uploadMenuPhoto(
                                  widget.item!.id,
                                  bytes,
                                ),
                              )
                            else ...[
                              VendorMediaPicker(
                                title: 'Food photo',
                                path: '',
                                draft: _photo,
                                enabled: enabled,
                                onSelected: (value) =>
                                    setState(() => _photo = value),
                              ),
                              if (_createdId != null)
                                const Text(
                                  'Menu item already saved. Retry the photo upload, or remove the selection and finish without a photo.',
                                ),
                            ],
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _name,
                              enabled: editable,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'Food name',
                              ),
                              validator: _validateName,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _price,
                              enabled: editable,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'Price',
                                prefixText: 'RM ',
                              ),
                              validator: _validatePrice,
                            ),
                            const SizedBox(height: 16),
                            Text('Category', style: textTheme.titleMedium),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children:
                                  [
                                    ...{..._categories, _category},
                                  ].map((c) {
                                    final selected = _category == c;
                                    return ChoiceChip(
                                      label: Text(c),
                                      selected: selected,
                                      labelStyle: TextStyle(
                                        color: selected
                                            ? Colors.white
                                            : UfColors.text,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      onSelected: editable
                                          ? (_) => setState(() => _category = c)
                                          : null,
                                    );
                                  }).toList(),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _description,
                              enabled: editable,
                              maxLines: 3,
                              maxLength: 120,
                              decoration: const InputDecoration(
                                labelText: 'Description (optional)',
                                alignLabelWithHint: true,
                              ),
                            ),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Available'),
                              subtitle: Text(
                                _available
                                    ? 'Students can order this item'
                                    : 'Shown as sold out',
                              ),
                              value: _available,
                              onChanged: editable
                                  ? (value) =>
                                        setState(() => _available = value)
                                  : null,
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              height: 52,
                              child: FilledButton(
                                onPressed: enabled ? _save : null,
                                child: Text(
                                  _saving
                                      ? 'Saving...'
                                      : _isEditing
                                      ? 'Save changes'
                                      : _createdId == null
                                      ? 'Add to menu'
                                      : _photo == null
                                      ? 'Finish'
                                      : 'Retry photo upload',
                                  style: const TextStyle(fontSize: 16),
                                ),
                              ),
                            ),
                            if (_isEditing)
                              const Padding(
                                padding: EdgeInsets.only(top: 8),
                                child: Text(
                                  'Switch availability off to stop selling an item. Order history is preserved.',
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
