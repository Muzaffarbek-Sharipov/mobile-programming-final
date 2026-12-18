import 'package:material_ui/material_ui.dart';

/// Look of the coordinator screens, taken from the wireframes (C1–C6):
/// greyscale, monospace, white cards on a light grey page, black primary
/// buttons and grey secondary ones.
///
/// Scoped to the Dashboard and Game Control with [WfTheme] so it does not
/// touch the app theme in `lib/theme/` (Shamsiddin). Once the app theme
/// follows the wireframes too, this file can shrink to the shared pieces.
abstract final class Wf {
  static const ink = Color(0xFF1F1F1F);
  static const page = Color(0xFFEBEBEB);
  static const card = Colors.white;
  static const fill = Color(0xFFDCDCDC);
  static const fillLight = Color(0xFFEDEDED);
  static const muted = Color(0xFF6B6B6B);
  static const radius = 12.0;

  static const fontFamily = 'monospace';
  static const fontFallback = ['Menlo', 'Courier New', 'Courier'];

  static ThemeData theme(ThemeData base) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: ink,
          dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
        ).copyWith(
          primary: ink,
          onPrimary: Colors.white,
          secondaryContainer: fill,
          onSecondaryContainer: ink,
          surface: card,
          onSurface: ink,
          onSurfaceVariant: muted,
          surfaceContainerHighest: fill,
        );

    final text = base.textTheme
        .apply(
          fontFamily: fontFamily,
          fontFamilyFallback: fontFallback,
          bodyColor: ink,
          displayColor: ink,
        )
        .copyWith();

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(8),
    );

    return base.copyWith(
      colorScheme: scheme,
      textTheme: text,
      scaffoldBackgroundColor: page,
      appBarTheme: AppBarTheme(
        backgroundColor: card,
        foregroundColor: ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
        titleTextStyle: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: ink,
        unselectedLabelColor: muted,
        indicatorColor: ink,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: fill,
        labelStyle: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        unselectedLabelStyle: text.titleSmall,
      ),
      cardTheme: CardThemeData(
        color: card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: ink,
          foregroundColor: Colors.white,
          disabledBackgroundColor: fill,
          minimumSize: const Size(0, 48),
          shape: buttonShape,
          textStyle: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: ink,
        foregroundColor: Colors.white,
        extendedTextStyle: text.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        indicatorColor: fill,
        labelTextStyle: WidgetStatePropertyAll(text.labelMedium),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: ink,
        behavior: SnackBarBehavior.floating,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        hintStyle: text.bodyLarge?.copyWith(color: muted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide.none,
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: ink,
        linearTrackColor: fill,
      ),
      dividerTheme: const DividerThemeData(color: fillLight, space: 1),
      // Wireframes S3 / S5 / S6: a "<" chevron instead of the default arrow.
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (_) => const Icon(Icons.chevron_left, size: 32),
      ),
    );
  }
}

/// Applies [Wf.theme] to [child].
class WfTheme extends StatelessWidget {
  const WfTheme({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Theme(data: Wf.theme(Theme.of(context)), child: child);
}

/// Uppercase status label: dark (LIVE, FULL) or grey (FINISHED, DRAFT).
/// Use [onGrey] when the badge sits on a grey card, so it stays visible.
class WfBadge extends StatelessWidget {
  const WfBadge(
    this.label, {
    super.key,
    this.dark = false,
    this.onGrey = false,
  });

  final String label;
  final bool dark;
  final bool onGrey;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: dark
            ? Wf.ink
            : onGrey
            ? Wf.fillLight
            : Wf.fill,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label.toUpperCase(),
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
          color: dark ? Colors.white : Wf.ink,
        ),
      ),
    );
  }
}

/// Full-width button: black when [primary], grey otherwise.
class WfButton extends StatelessWidget {
  const WfButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.primary = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool primary;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      backgroundColor: primary ? Wf.ink : Wf.fill,
      foregroundColor: primary ? Colors.white : Wf.ink,
      padding: const EdgeInsets.symmetric(horizontal: 12),
    );
    final child = Text(label, maxLines: 1, overflow: TextOverflow.ellipsis);
    return icon == null
        ? FilledButton(onPressed: onPressed, style: style, child: child)
        : FilledButton.icon(
            onPressed: onPressed,
            style: style,
            icon: Icon(icon, size: 20),
            label: child,
          );
  }
}

/// A row of [WfButton]s with equal widths.
class WfButtonRow extends StatelessWidget {
  const WfButtonRow({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final (i, child) in children.indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(child: child),
        ],
      ],
    );
  }
}

/// Grey note box, e.g. "Only one game can be live at a time."
class WfNote extends StatelessWidget {
  const WfNote(this.text, {super.key, this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Wf.fill,
        borderRadius: BorderRadius.circular(Wf.radius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 22),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}

/// Black-on-grey progress bar with "12 / 20" next to it.
class WfProgress extends StatelessWidget {
  const WfProgress({super.key, required this.value, required this.max});

  final int value;
  final int max;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: max == 0 ? 0 : (value / max).clamp(0.0, 1.0),
              minHeight: 6,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Text(
          '$value / $max',
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

/// Grey pill with the selected segment in black: "Round 1 | Round 2 | …".
class WfSegmented extends StatelessWidget {
  const WfSegmented({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelected,
    this.enabledCount,
    this.onLockedSelected,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;

  /// Called when a greyed-out item is tapped, e.g. to offer starting that
  /// round. null leaves greyed-out items inert.
  final ValueChanged<int>? onLockedSelected;

  // Only the first [enabledCount] items can be tapped, the rest are greyed
  // out. null means all of them.
  final int? enabledCount;

  bool _enabled(int i) => enabledCount == null || i < enabledCount!;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme.titleSmall;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Wf.fill,
        borderRadius: BorderRadius.circular(Wf.radius),
      ),
      child: Row(
        children: [
          for (final (i, label) in labels.indexed)
            Expanded(
              child: GestureDetector(
                onTap: _enabled(i)
                    ? () => onSelected(i)
                    : (onLockedSelected == null
                          ? null
                          : () => onLockedSelected!(i)),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == selected ? Wf.ink : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    label,
                    maxLines: 1,
                    style: text?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: i == selected
                          ? Colors.white
                          : (_enabled(i) ? Wf.ink : Wf.muted),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Small uppercase grey section label, e.g. "PRE-START CHECKLIST".
class WfSectionLabel extends StatelessWidget {
  const WfSectionLabel(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text.toUpperCase(),
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Wf.muted,
                letterSpacing: 0.8,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// White bar pinned to the bottom of a screen (Export / Add team, Undo …).
class WfBottomBar extends StatelessWidget {
  const WfBottomBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Wf.card,
        border: Border(top: BorderSide(color: Wf.fill)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: child,
        ),
      ),
    );
  }
}

void showComingSoon(BuildContext context, String what) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text('$what is coming soon')));
}
