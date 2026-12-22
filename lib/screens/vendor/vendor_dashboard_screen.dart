import 'package:material_ui/material_ui.dart';

import '../../utils/display_format.dart';
import '../../widgets/media_thumbnail.dart';

import 'vendor_models.dart';
import 'vendor_store.dart';
import 'vendor_theme.dart';
import 'vendor_widgets.dart';

/// Overview of outlet status and incoming orders.
///
/// Layout follows the Task 2 Figma vendor dashboard:
/// Outlet Status card, Order Overview tiles, Action Required list.
class VendorDashboardScreen extends StatelessWidget {
  /// Switches the bottom navigation tab (0 dashboard, 1 menu, 2 orders, 3 outlet).
  final ValueChanged<int> onGoTo;
  final VendorStore store;

  const VendorDashboardScreen({
    super.key,
    required this.onGoTo,
    required this.store,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final outlet = store.outlet!;
        final active = store.orders.where((o) => o.status.isActive).toList();
        final isHidden = !outlet.isVisible;
        final isOpen = outlet.isOpen && !isHidden;

        final statusBg = isHidden
            ? UfColors.restrictedBg
            : isOpen
            ? UfColors.positiveBg
            : UfColors.negativeBg;

        final statusFg = isHidden
            ? UfColors.restrictedText
            : isOpen
            ? UfColors.positiveText
            : UfColors.negativeText;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Outlet status: green when open, red when closed.
            // Colour is paired with a text label (Task 2 inclusive design).
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: statusBg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Outlet Status',
                    style: textTheme.labelSmall?.copyWith(color: statusFg),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      MediaThumbnail(
                        path: outlet.imagePath,
                        width: 56,
                        height: 56,
                        fallbackIcon: Icons.storefront_outlined,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          outlet.name,
                          style: textTheme.headlineSmall?.copyWith(
                            color: UfColors.text,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${outlet.address} • ${formatHours(outlet.openingTime, outlet.closingTime)}',
                    style: textTheme.bodyMedium?.copyWith(color: UfColors.text),
                  ),
                  const SizedBox(height: 8),
                  // Transparent Material so the switch row's tap ripple is
                  // drawn on top of the coloured container (fixes the
                  // "ink splashes may be invisible" warning).
                  Material(
                    type: MaterialType.transparency,
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        isHidden
                            ? 'Hidden by Administrator'
                            : isOpen
                            ? 'Open for orders'
                            : 'Closed',
                        style: textTheme.titleMedium?.copyWith(color: statusFg),
                      ),
                      subtitle: Text(
                        isHidden
                            ? 'Your outlet is currently unavailable to customers. '
                                  'Contact the administrator for assistance.'
                            : isOpen
                            ? 'Students can order from your outlet.'
                            : 'Students cannot order. Switch on to open.',
                        style: textTheme.bodySmall?.copyWith(
                          color: UfColors.text,
                        ),
                      ),
                      value: isOpen,
                      onChanged: store.busy || isHidden
                          ? null
                          : (value) => runVendorAction(
                              context,
                              () => store.setOpen(value),
                            ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            Text('Order Overview', style: textTheme.titleMedium),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    label: 'Incoming',
                    value: store.countWhere(OrderStatus.newOrder),
                    icon: Icons.fiber_new,
                    background: UfColors.negativeBg,
                    foreground: UfColors.negativeText,
                    onTap: () => onGoTo(2),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _StatCard(
                    label: 'Preparing',
                    value: store.countWhere(OrderStatus.preparing),
                    icon: Icons.soup_kitchen_outlined,
                    background: UfColors.surface,
                    foreground: UfColors.navy,
                    onTap: () => onGoTo(2),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _StatCard(
                    label: 'Ready',
                    value: store.countWhere(OrderStatus.ready),
                    icon: Icons.check_circle_outline,
                    background: UfColors.positiveBg,
                    foreground: UfColors.positiveText,
                    onTap: () => onGoTo(2),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Card(
              color: Colors.white,
              margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                leading: const Icon(Icons.payments_outlined),
                title: const Text('Verified sales'),
                trailing: Text(
                  rm(store.verifiedSales),
                  style: textTheme.titleMedium,
                ),
              ),
            ),
            const SizedBox(height: 24),

            Row(
              children: [
                Expanded(
                  child: Text('Action Required', style: textTheme.titleMedium),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () => onGoTo(2),
                  child: const Text('View all orders'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (active.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: Text('No active orders right now.')),
              )
            else
              ...active
                  .take(3)
                  .map((order) => OrderCard(order: order, store: store)),
          ],
        );
      },
    );
  }
}

/// Tappable count tile that opens the Orders tab.
class _StatCard extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      label: '$value $label orders. Open orders.',
      child: ExcludeSemantics(
        child: Card(
          color: background,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
              child: Column(
                children: [
                  Icon(icon, color: foreground),
                  const SizedBox(height: 8),
                  Text(
                    '$value',
                    style: textTheme.headlineSmall?.copyWith(color: foreground),
                  ),
                  Text(
                    label,
                    style: textTheme.bodySmall?.copyWith(
                      color: foreground,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
