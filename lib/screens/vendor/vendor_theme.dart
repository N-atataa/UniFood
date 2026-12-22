import 'package:material_ui/material_ui.dart';

import '../../theme/unifood_theme.dart';

export '../../theme/unifood_theme.dart';

// Compatibility wrapper for the existing vendor screens.
ThemeData buildVendorTheme({
  Color scaffoldBackground = UfColors.pageBackground,
}) => buildUniFoodTheme(scaffoldBackground: scaffoldBackground);
