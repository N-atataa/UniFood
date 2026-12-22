import 'package:material_ui/material_ui.dart';

import '../../widgets/top_notification.dart';

import '../../utils/display_format.dart';

import 'vendor_models.dart';
import 'vendor_order_detail_screen.dart';
import 'vendor_theme.dart';
import 'vendor_store.dart';

IconData categoryIcon(String category) {
  switch (category) {
    case 'Rice':
      return Icons.rice_bowl_outlined;
    case 'Noodles':
      return Icons.ramen_dining_outlined;
    case 'Snacks':
      return Icons.fastfood_outlined;
    case 'Drinks':
      return Icons.local_cafe_outlined;
    case 'Desserts':
      return Icons.icecream_outlined;
    default:
      return Icons.restaurant_menu;
  }
}

/// Status label with colour AND icon, so meaning never relies on colour alone.
///
/// Colours come from the Task 2 Style Guide and match the dashboard tiles:
/// Incoming = red, Preparing = off-white/navy, Ready = green.
class StatusChip extends StatelessWidget {
  final OrderStatus status;

  const StatusChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    Color background;
    Color foreground;
    IconData icon;

    switch (status) {
      case OrderStatus.newOrder:
        background = UfColors.negativeBg;
        foreground = UfColors.negativeText;
        icon = Icons.fiber_new;
        break;
      case OrderStatus.preparing:
        background = UfColors.surface;
        foreground = UfColors.navy;
        icon = Icons.soup_kitchen_outlined;
        break;
      case OrderStatus.ready:
        background = UfColors.positiveBg;
        foreground = UfColors.positiveText;
        icon = Icons.check_circle_outline;
        break;
      case OrderStatus.collected:
        background = const Color(0xFFEDEDED);
        foreground = const Color(0xFF444444);
        icon = Icons.done_all;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: foreground),
          const SizedBox(width: 4),
          Text(
            status.label,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: foreground),
          ),
        ],
      ),
    );
  }
}

class PaymentChip extends StatelessWidget {
  final VendorOrder order;

  const PaymentChip({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final isQr = order.paymentMethod == PaymentMethod.qr;
    final String text;
    if (isQr) {
      text = order.paymentVerified
          ? 'QR payment verified'
          : order.isAwaitingVerification
          ? 'QR: awaiting verification'
          : order.isRejected
          ? 'QR payment rejected'
          : 'QR: awaiting customer submission';
    } else {
      text = order.paymentVerified ? 'Cash received' : 'Cash on pickup';
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(isQr ? Icons.qr_code_2 : Icons.payments_outlined, size: 18),
        const SizedBox(width: 6),
        Flexible(child: Text(text)),
        const SizedBox(width: 6),
        Icon(
          order.paymentVerified
              ? Icons.verified
              : order.isRejected
              ? Icons.cancel_outlined
              : Icons.hourglass_bottom,
          size: 16,
          color: order.paymentVerified
              ? UfColors.positiveText
              : order.isRejected
              ? UfColors.negativeText
              : UfColors.navy,
        ),
      ],
    );
  }
}

class OrderCard extends StatelessWidget {
  final VendorOrder order;

  const OrderCard({super.key, required this.order, required this.store});
  final VendorStore store;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) =>
                VendorOrderDetailScreen(orderId: order.id, store: store),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      orderDisplayReference(order.id),
                      style: textTheme.titleMedium,
                    ),
                  ),
                  StatusChip(status: order.status),
                ],
              ),
              const SizedBox(height: 4),
              Text('${order.customerName} • ${timeAgo(order.createdAt)}'),
              const SizedBox(height: 8),
              Text('${order.lines.length} item(s) • ${rm(order.total)}'),
              const SizedBox(height: 8),
              PaymentChip(order: order),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> runVendorAction(
  BuildContext context,
  Future<void> Function() action, {
  String? success,
}) async {
  try {
    await action();
    if (context.mounted && success != null) {
      showTopNotification(context, success);
    }
  } catch (e) {
    if (context.mounted) {
      showTopNotification(context, 'Action failed: $e', isError: true);
    }
  }
}
