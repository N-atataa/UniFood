import 'package:material_ui/material_ui.dart';

enum CheckoutStage {
  cart('Cart'),
  payment('Payment'),
  confirmation('Confirmation');

  const CheckoutStage(this.label);
  final String label;
}

class CheckoutProgress extends StatelessWidget {
  const CheckoutProgress(this.current, {super.key});
  final CheckoutStage current;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final stage in CheckoutStage.values)
            Expanded(
              child: Semantics(
                label:
                    '${stage.label}: ${stage == current
                        ? 'current step'
                        : stage.index < current.index
                        ? 'completed'
                        : 'upcoming'}',
                excludeSemantics: true,
                child: Column(
                  children: [
                    Icon(
                      stage == current
                          ? Icons.radio_button_checked
                          : stage.index < current.index
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      color: stage.index <= current.index
                          ? colors.primary
                          : colors.onSurfaceVariant,
                    ),
                    Text(
                      stage.label,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: stage == current
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
