import 'package:flutter/material.dart';

import 'vendor_models.dart';
import 'vendor_store.dart';
import 'vendor_theme.dart';
import 'vendor_tutorial_screen.dart';

/// Add a new menu item, or edit an existing one when [item] is given.
///
/// Follows the Task 2 Figma Add/Edit Item form: name, price (RM),
/// category chips, availability switch and a Save button.
class VendorMenuItemFormScreen extends StatefulWidget {
  final VendorMenuItem? item;

  const VendorMenuItemFormScreen({super.key, this.item});

  @override
  State<VendorMenuItemFormScreen> createState() =>
      _VendorMenuItemFormScreenState();
}

class _VendorMenuItemFormScreenState extends State<VendorMenuItemFormScreen> {
  static const _categories = ['Rice', 'Noodles', 'Snacks', 'Drinks', 'Desserts'];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _price;
  late final TextEditingController _description;
  late String _category;
  late bool _available;

  bool get _isEditing => widget.item != null;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _name = TextEditingController(text: item?.name ?? '');
    _price = TextEditingController(
      text: item == null ? '' : item.price.toStringAsFixed(2),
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

  String? _validatePrice(String? value) {
    final price = double.tryParse((value ?? '').trim());
    if (price == null || price <= 0) {
      return 'Enter a valid price, for example 6.50.';
    }
    return null;
  }

  void _save() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final store = VendorStore.instance;
    store.saveMenuItem(
      VendorMenuItem(
        id: widget.item?.id ?? store.newId(),
        name: _name.text.trim(),
        price: double.parse(_price.text.trim()),
        category: _category,
        description: _description.text.trim(),
        available: _available,
      ),
    );

    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(content: Text(_isEditing ? 'Menu item updated.' : 'Menu item added.')),
    );
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this item?'),
        content: Text('"${widget.item!.name}" will be removed from your menu.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep item'),
          ),
          FilledButton(
            // Red so it is not confused with a normal confirm button.
            style: FilledButton.styleFrom(
              backgroundColor: UfColors.negativeText,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    VendorStore.instance.deleteMenuItem(widget.item!.id);
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(const SnackBar(content: Text('Menu item deleted.')));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit menu item' : 'Add menu item'),
        actions: const [VendorHelpButton()],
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
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        // TODO(image): connect image_picker + Firebase Storage.
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Photo upload will be connected next.'),
                          ),
                        );
                      },
                      child: Container(
                        height: 140,
                        decoration: BoxDecoration(
                          color: UfColors.surface,
                          border: Border.all(color: const Color(0xFF6B6B6B)),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_a_photo_outlined,
                              size: 36,
                              color: UfColors.navy,
                            ),
                            SizedBox(height: 8),
                            Text('Add food photo'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _name,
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
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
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
                      children: _categories.map((c) {
                        final selected = _category == c;
                        return ChoiceChip(
                          label: Text(c),
                          selected: selected,
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : UfColors.text,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) => setState(() => _category = c),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _description,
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
                      onChanged: (value) => setState(() => _available = value),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 52,
                      child: FilledButton(
                        onPressed: _save,
                        child: Text(
                          _isEditing ? 'Save changes' : 'Add to menu',
                          style: const TextStyle(fontSize: 16),
                        ),
                      ),
                    ),
                    if (_isEditing) ...[
                      const SizedBox(height: 8),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: UfColors.negativeText,
                        ),
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Delete item'),
                        onPressed: _delete,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}