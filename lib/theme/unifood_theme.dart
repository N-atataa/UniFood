import 'package:material_ui/material_ui.dart';

/// UniFood colour palette from the Task 2 Style Guide.
/// Contrast ratios (vs white) were calculated in Task 2 (WCAG 2.1 AA).
class UfColors {
  const UfColors._();

  /// Primary (brand/UI): CTA buttons, active nav, containers. 11.28:1.
  static const Color navy = Color(0xFF173B68);

  /// Primary text. 21:1.
  static const Color text = Color(0xFF000000);

  /// Default white surface for app bars, dialogs and other components.
  static const Color background = Color(0xFFFFFFFF);

  /// Standard customer and vendor page background.
  static const Color pageBackground = Color(0xFFF7F9FC);

  /// Off-white used for empty input fields and soft containers.
  static const Color surface = Color(0xFFEAF2FA);

  /// Positive status (Open / Available): light green with dark green text.
  static const Color positiveBg = Color(0xFFBBFFC3);
  static const Color positiveText = Color(0xFF0F7200);

  /// Negative status (Closed / Unavailable): light red with dark red text.
  static const Color negativeBg = Color(0xFFFDD4D4);
  static const Color negativeText = Color(0xFF940000);

  /// Informational status and customer role.
  static const Color infoBg = Color(0xFFBBE7FF);
  static const Color infoText = Color(0xFF005572);

  /// Attention required / awaiting verification.
  static const Color warningBg = Color(0xFFFFF4BB);
  static const Color warningText = Color(0xFF8A6500);

  /// In-progress and pending statuses.
  static const Color progressBg = Color(0xFFFAC5AD);
  static const Color progressText = Color(0xFFA33200);

  /// Neutral, hidden and completed statuses.
  static const Color neutralBg = Color(0xFFF1F5F9);
  static const Color neutralText = Color(0xFF64748B);

  /// Administrator role.
  static const Color adminBg = Color(0xFFEDE9FE);
  static const Color adminText = Color(0xFF7C3AED);

  /// Text buttons and low-emphasis actions.
  static const Color textAction = Color(0xFF0146A7);

  /// Positive action buttons.
  static const Color positiveAction = Color(0xFF15803D);

  /// Destructive and negative action buttons.
  static const Color destructiveAction = Color(0xFF9B2C2C);
  static const Color destructiveBorder = Color(0xFFE5B8B8);

  /// Disabled action buttons.
  static const Color disabledBg = Color(0xFFE2E8F0);
  static const Color disabledText = Color(0xFF64748B);

  /// Administrator-restricted outlet dashboard.
  static const Color restrictedBg = Color(0xFFCBD5E1);
  static const Color restrictedText = Color(0xFF334155);
}

/// Builds the shared UniFood theme. Use it in vendor_preview.dart like this:
///
///   theme: buildUniFoodTheme(),
///
/// (replace the old ThemeData(colorSchemeSeed: Colors.deepOrange ...)).
ThemeData buildUniFoodTheme({Color scaffoldBackground = UfColors.background}) {
  final ColorScheme scheme = ColorScheme.fromSeed(seedColor: UfColors.navy)
      .copyWith(
        primary: UfColors.navy,
        onPrimary: Colors.white,
        surface: UfColors.background,
        onSurface: UfColors.text,
        error: UfColors.negativeText,
      );

  final ThemeData base = ThemeData(useMaterial3: true, colorScheme: scheme);
  final RoundedRectangleBorder rounded = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12),
  );

  OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: color, width: width),
  );

  return base.copyWith(
    scaffoldBackgroundColor: scaffoldBackground,
    dialogTheme: DialogThemeData(
      shape: rounded,
      backgroundColor: UfColors.background,
    ),

    // Typography (Task 2, section 3.1)
    textTheme: base.textTheme.copyWith(
      headlineSmall: base.textTheme.headlineSmall?.copyWith(
        fontSize: 24,
        fontWeight: FontWeight.w700,
      ),
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
      ),
      bodySmall: base.textTheme.bodySmall?.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w400,
      ),
      labelSmall: base.textTheme.labelSmall?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    ),

    appBarTheme: const AppBarTheme(
      backgroundColor: UfColors.background,
      foregroundColor: UfColors.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: UfColors.text,
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
    ),

    // Action buttons (CTA): rounded, navy fill, white text, 52 px tall.
    // For a full-width CTA wrap the button in SizedBox(width: double.infinity).
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: UfColors.navy,
        foregroundColor: Colors.white,
        disabledBackgroundColor: UfColors.disabledBg,
        disabledForegroundColor: UfColors.disabledText,
        minimumSize: const Size(88, 52),
        shape: rounded,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: UfColors.navy,
        foregroundColor: Colors.white,
        disabledBackgroundColor: UfColors.disabledBg,
        disabledForegroundColor: UfColors.disabledText,
        shape: rounded,
        minimumSize: const Size(88, 48),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style:
          OutlinedButton.styleFrom(
            foregroundColor: UfColors.navy,
            disabledForegroundColor: UfColors.disabledText,
            minimumSize: const Size(88, 52),
            shape: rounded,
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ).copyWith(
            side: WidgetStateProperty.resolveWith<BorderSide>(
              (states) => BorderSide(
                color: states.contains(WidgetState.disabled)
                    ? UfColors.disabledBg
                    : UfColors.navy,
                width: 1.5,
              ),
            ),
          ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: UfColors.textAction,
        disabledForegroundColor: UfColors.disabledText,
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),

    // Form inputs: outlined, rounded, off-white fill.
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: UfColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: border(const Color(0xFF6B6B6B), 1),
      enabledBorder: border(const Color(0xFF6B6B6B), 1),
      focusedBorder: border(UfColors.navy, 2),
      errorBorder: border(UfColors.negativeText, 1),
      focusedErrorBorder: border(UfColors.negativeText, 2),
      errorStyle: const TextStyle(color: UfColors.negativeText),
    ),

    // Bottom navigation: icon + text label, always visible.
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: UfColors.surface,
      height: 72,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: UfColors.text,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (Set<WidgetState> states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? UfColors.navy
              : const Color(0xFF444444),
        ),
      ),
    ),

    // Filtering chips: pill shaped.
    chipTheme: const ChipThemeData(
      shape: StadiumBorder(),
      side: BorderSide(color: UfColors.navy),
      backgroundColor: Colors.white,
      selectedColor: UfColors.navy,
      checkmarkColor: Colors.white,
      labelStyle: TextStyle(color: UfColors.text, fontWeight: FontWeight.w600),
      secondaryLabelStyle: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
      ),
    ),

    // Toggle switches (open/closed, available/unavailable).
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.all(Colors.white),
      trackColor: WidgetStateProperty.resolveWith(
        (Set<WidgetState> states) => states.contains(WidgetState.selected)
            ? UfColors.positiveText
            : const Color(0xFF6B6B6B),
      ),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),

    // Content cards: rounded containers.
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 1,
      margin: EdgeInsets.zero,
      shape: rounded,
    ),
  );
}

enum UfTone { positive, negative, neutral, info, warning, progress, admin }

/// Status tag in a pill container (Task 2: semi-bold 12 px).
/// Always shows a text label, so colour is never the only signal.
///
/// Examples:
///   UfStatusPill(label: 'Open', tone: UfTone.positive)
///   UfStatusPill(label: 'Unavailable', tone: UfTone.negative)
class UfStatusPill extends StatelessWidget {
  const UfStatusPill({
    super.key,
    required this.label,
    this.tone = UfTone.neutral,
  });

  final String label;
  final UfTone tone;

  @override
  Widget build(BuildContext context) {
    final Color background = switch (tone) {
      UfTone.positive => UfColors.positiveBg,
      UfTone.negative => UfColors.negativeBg,
      UfTone.neutral => UfColors.neutralBg,
      UfTone.info => UfColors.infoBg,
      UfTone.warning => UfColors.warningBg,
      UfTone.progress => UfColors.progressBg,
      UfTone.admin => UfColors.adminBg,
    };

    final Color foreground = switch (tone) {
      UfTone.positive => UfColors.positiveText,
      UfTone.negative => UfColors.negativeText,
      UfTone.neutral => UfColors.neutralText,
      UfTone.info => UfColors.infoText,
      UfTone.warning => UfColors.warningText,
      UfTone.progress => UfColors.progressText,
      UfTone.admin => UfColors.adminText,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: foreground),
      ),
    );
  }
}
