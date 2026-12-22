import 'package:material_ui/material_ui.dart';

import '../../widgets/media_thumbnail.dart';

import 'vendor_menu_item_form_screen.dart';
import 'vendor_models.dart';
import 'vendor_store.dart';
import 'vendor_theme.dart';
import 'vendor_widgets.dart';

/// Shows existing menu items and lets the vendor mark them available/unavailable.
///
/// Layout follows the Task 2 Figma vendor menu page: a "Menu Availability"
/// heading, one card per item with its own switch, and unavailable items
/// greyed out with a clear "Unavailable" tag.
class VendorMenuScreen extends StatelessWidget {
  const VendorMenuScreen({super.key, required this.store});
  final VendorStore store;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final items = store.menu;

        if (items.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'No menu items yet. Tap "Add item" to create your first one.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          itemCount: items.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Menu Availability', style: textTheme.headlineSmall),
                    const SizedBox(height: 4),
                    Text(
                      'Switch an item off when it sells out. '
                      'Tap an item to edit it.',
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              );
            }

            final item = items[index - 1];
            return Card(
              // Unavailable items are greyed out, as in the Figma design.
              color: item.available
                  ? Theme.of(context).colorScheme.surface
                  : UfColors.disabledBg,
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        VendorMenuItemFormScreen(item: item, store: store),
                  ),
                ),
                leading: MediaThumbnail(
                  path: item.imagePath,
                  width: 56,
                  height: 56,
                  fallbackIcon: categoryIcon(item.category),
                ),
                title: Text(item.name, style: textTheme.titleMedium),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${item.category} • ${rm(item.price)}'),
                    const SizedBox(height: 6),
                    UfStatusPill(
                      label: item.available ? 'Available' : 'Unavailable',
                      tone: item.available ? UfTone.positive : UfTone.negative,
                    ),
                  ],
                ),
                trailing: Semantics(
                  label: '${item.name} available',
                  child: Switch(
                    value: item.available,
                    onChanged: store.busy
                        ? null
                        : (value) => runVendorAction(
                            context,
                            () => store.setAvailable(item.id, value),
                          ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
