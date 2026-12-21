import 'package:material_ui/material_ui.dart';

import '../theme/unifood_theme.dart';

/// The single approved UniFood brand asset used by all role interfaces.
class UniFoodLogo extends StatelessWidget {
  const UniFoodLogo({super.key, this.size = 60, this.borderRadius = 8});

  static const assetPath = 'assets/images/logo/unifood_logo.jpeg';

  final double size;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Image.asset(
        assetPath,
        width: size,
        height: size,
        fit: BoxFit.contain,
        semanticLabel: 'UniFood logo',
        errorBuilder: (context, error, stackTrace) => Container(
          width: size,
          height: size,
          color: UfColors.surface,
          alignment: Alignment.center,
          child: Icon(
            Icons.fastfood_rounded,
            size: size * .6,
            color: UfColors.navy,
            semanticLabel: 'UniFood',
          ),
        ),
      ),
    );
  }
}
