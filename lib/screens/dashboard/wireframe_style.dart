import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoPageTransitionsBuilder;
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// The app's design system: deep lapis blue, turquoise and a little gold, the
/// colours of the Registan tiles. Every screen wraps itself in [WfTheme] and
/// reads colours, spacing and motion from [Wf]. The rules are written up in
/// docs/DESIGN.md.
///
/// The names are kept from the wireframe days: [ink] is the dark blue used
/// for text and dark surfaces, [fill] the light blue for chips and
/// secondary buttons, [muted] the secondary text colour.
abstract final class Wf {
  static const ink = Color(0xFF0F1E45); // night
  static const lapis = Color(0xFF2557E6); // actions, selection
  static const lapisSoft = Color(0xFFDDE6FD);
  static const turquoise = Color(0xFF14A3B3); // registered, success
  static const turquoiseSoft = Color(0xFFD5F1F3);
  static const gold = Color(0xFFF0B43C); // live, winners
  static const goldSoft = Color(0xFFFCEFD3);
  static const danger = Color(0xFFD64545);
  static const dangerSoft = Color(0xFFFBE3E3);

  static const page = Color(0xFFF3F6FC);
  static const card = Colors.white;
  static const fill = Color(0xFFE4EAF6);
  static const fillLight = Color(0xFFEEF2FA);
  static const line = Color(0xFFDCE3F1);
  static const muted = Color(0xFF5D6886);

  // 4 pt grid
  static const s1 = 4.0;
  static const s2 = 8.0;
  static const s3 = 12.0;
  static const s4 = 16.0;
  static const s5 = 20.0;
  static const s6 = 24.0;
  static const s8 = 32.0;

  static const radiusSm = 10.0; // chips, small tiles
  static const radiusMd = 14.0; // buttons, fields
  static const radius = 16.0; // cards
  static const radiusLg = 24.0; // hero cards, dialogs
  static const radiusXl = 28.0; // bottom sheets

  /// Background of the dark hero surfaces: night into deep lapis.
  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [ink, Color(0xFF1B3A9E)],
  );

  /// Soft blue-tinted shadow, only for things that float: hero cards, the
  /// current team's row.
  static const lift = [
    BoxShadow(color: Color(0x1A1B3A9E), blurRadius: 24, offset: Offset(0, 8)),
  ];

  static const fast = Duration(milliseconds: 160);
  static const smooth = Duration(milliseconds: 320);
  static const slow = Duration(milliseconds: 520);
  static const curve = Curves.easeOutCubic;
  static const emphasized = Curves.easeInOutCubicEmphasized;

  /// [d], or zero when the phone asks for reduced motion.
  static Duration motion(BuildContext context, Duration d) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false ? Duration.zero : d;

  /// iOS and macOS get Apple conventions (centred titles, swipe-back
  /// transitions); everything else follows Material 3.
  static bool isApple(BuildContext context) =>
      switch (Theme.of(context).platform) {
        TargetPlatform.iOS || TargetPlatform.macOS => true,
        _ => false,
      };

  /// Light tap feedback for selections (tabs, segments, chips).
  static void tick() => HapticFeedback.selectionClick();

  static ThemeData theme(ThemeData base) {
    final scheme = ColorScheme.fromSeed(seedColor: lapis).copyWith(
      primary: lapis,
      onPrimary: Colors.white,
      primaryContainer: lapisSoft,
      onPrimaryContainer: ink,
      secondary: turquoise,
      onSecondary: Colors.white,
      secondaryContainer: fill,
      onSecondaryContainer: ink,
      tertiary: gold,
      onTertiary: ink,
      error: danger,
      surface: card,
      onSurface: ink,
      onSurfaceVariant: muted,
      surfaceContainerLowest: card,
      surfaceContainerLow: page,
      surfaceContainer: fillLight,
      surfaceContainerHigh: fill,
      surfaceContainerHighest: fill,
      outline: line,
      outlineVariant: line,
    );

    final text = _textTheme(base.textTheme);
    final rounded = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );

    return base.copyWith(
      colorScheme: scheme,
      textTheme: text,
      scaffoldBackgroundColor: page,
      splashFactory: InkRipple.splashFactory,
      // Material's fade-forward on Android, the native swipe-back slide on
      // Apple platforms
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.fuchsia: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      // Wireframes S3 / S5 / S6: a "<" chevron instead of the default arrow.
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (_) => const Icon(Icons.chevron_left, size: 32),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: page,
        foregroundColor: ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        shadowColor: line,
        // null lets each platform decide: centred on iOS, left on Android
        centerTitle: null,
        titleTextStyle: text.titleLarge,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: lapis,
        unselectedLabelColor: muted,
        indicator: const UnderlineTabIndicator(
          borderSide: BorderSide(color: lapis, width: 3),
          borderRadius: BorderRadius.vertical(top: Radius.circular(3)),
        ),
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: line,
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
          side: const BorderSide(color: line),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: lapis,
          foregroundColor: Colors.white,
          disabledBackgroundColor: fill,
          disabledForegroundColor: muted,
          minimumSize: const Size(0, 52),
          shape: rounded,
          animationDuration: fast,
          textStyle: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: lapis,
          minimumSize: const Size(0, 48),
          shape: rounded,
          side: const BorderSide(color: line),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: lapis,
          shape: rounded,
          textStyle: text.labelLarge,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(0, 46)),
          shape: WidgetStatePropertyAll(rounded),
          side: const WidgetStatePropertyAll(BorderSide(color: line)),
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? lapis : card,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? Colors.white : ink,
          ),
          textStyle: WidgetStatePropertyAll(text.labelLarge),
          animationDuration: smooth,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: card,
        selectedColor: lapisSoft,
        checkmarkColor: lapis,
        side: const BorderSide(color: line),
        shape: const StadiumBorder(),
        labelStyle: text.labelLarge?.copyWith(color: ink),
        deleteIconColor: muted,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: lapis,
        foregroundColor: Colors.white,
        elevation: 2,
        highlightElevation: 4,
        extendedTextStyle: text.titleSmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        indicatorColor: lapisSoft,
        height: 68,
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            color: s.contains(WidgetState.selected) ? lapis : muted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => text.labelMedium?.copyWith(
            color: s.contains(WidgetState.selected) ? ink : muted,
            fontWeight: s.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
          ),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: line,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: text.titleLarge,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: ink,
        actionTextColor: gold,
        contentTextStyle: text.bodyMedium?.copyWith(color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: rounded,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        hintStyle: text.bodyLarge?.copyWith(color: muted),
        border: _outline(line),
        enabledBorder: _outline(line),
        focusedBorder: _outline(lapis, width: 2),
        errorBorder: _outline(danger),
        focusedErrorBorder: _outline(danger, width: 2),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: lapis,
        textColor: ink,
        titleTextStyle: text.titleMedium,
        subtitleTextStyle: text.bodyMedium?.copyWith(color: muted),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: ink,
          minimumSize: const Size.square(48),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.white : muted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? lapis : fill,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? lapis : null,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? lapis : muted,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: card,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shadowColor: const Color(0x331B3A9E),
        textStyle: text.bodyLarge,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: ink,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: text.bodySmall?.copyWith(color: Colors.white),
      ),
      badgeTheme: const BadgeThemeData(backgroundColor: gold, textColor: ink),
      expansionTileTheme: const ExpansionTileThemeData(
        iconColor: lapis,
        collapsedIconColor: muted,
        shape: Border(),
        collapsedShape: Border(),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: lapis,
        selectionColor: lapisSoft,
        selectionHandleColor: lapis,
      ),
      iconTheme: const IconThemeData(color: ink),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: lapis,
        linearTrackColor: fill,
        circularTrackColor: Colors.transparent,
      ),
      dividerTheme: const DividerThemeData(color: line, space: 1),
    );
  }

  static OutlineInputBorder _outline(Color color, {double width = 1}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: width),
      );

  // Heavier, slightly tighter headings; even-width digits so scores and
  // "3 / 12" don't jump around when they change.
  static TextTheme _textTheme(TextTheme base) {
    const digits = [FontFeature.tabularFigures()];
    TextStyle? tune(TextStyle? s, FontWeight w, [double spacing = 0]) => s
        ?.copyWith(fontWeight: w, letterSpacing: spacing, fontFeatures: digits);

    return base
        .copyWith(
          displaySmall: tune(base.displaySmall, FontWeight.w800, -1),
          headlineLarge: tune(base.headlineLarge, FontWeight.w800, -0.8),
          headlineMedium: tune(base.headlineMedium, FontWeight.w800, -0.6),
          headlineSmall: tune(base.headlineSmall, FontWeight.w700, -0.4),
          titleLarge: tune(base.titleLarge, FontWeight.w700, -0.2),
          titleMedium: tune(base.titleMedium, FontWeight.w600),
          titleSmall: tune(base.titleSmall, FontWeight.w600),
          bodyLarge: tune(base.bodyLarge, FontWeight.w400),
          bodyMedium: tune(base.bodyMedium, FontWeight.w400),
          bodySmall: tune(base.bodySmall, FontWeight.w400),
          labelLarge: tune(base.labelLarge, FontWeight.w600),
          labelMedium: tune(base.labelMedium, FontWeight.w600),
          labelSmall: tune(base.labelSmall, FontWeight.w600),
        )
        .apply(bodyColor: ink, displayColor: ink);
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

/// Shrinks its child a little while it's pressed, so taps feel physical.
class WfPressable extends StatefulWidget {
  const WfPressable({super.key, required this.child, this.enabled = true});

  final Widget child;
  final bool enabled;

  @override
  State<WfPressable> createState() => _WfPressableState();
}

class _WfPressableState extends State<WfPressable> {
  var _down = false;

  void _set(bool down) {
    if (widget.enabled && down != _down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down ? 0.97 : 1,
        duration: Wf.motion(context, Wf.fast),
        curve: Wf.curve,
        child: widget.child,
      ),
    );
  }
}

/// Uppercase status label. LIVE is gold with a pulsing dot, REGISTERED and
/// YOUR TEAM turquoise, OPEN blue, FULL amber, FINISHED and CLOSED grey;
/// [dark] is dark blue (CAPTAIN, COORDINATOR), the rest light blue. Use [onGrey] when the badge sits on a tinted card.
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
    final key = label.toLowerCase();
    final live = key == 'live';
    final (Color bg, Color fg) = switch (key) {
      'live' => (Wf.gold, Wf.ink),
      'registered' || 'your team' => (Wf.turquoise, Colors.white),
      'open' => (Wf.lapisSoft, Wf.lapis),
      'full' => (Wf.goldSoft, const Color(0xFF7A5300)),
      'finished' || 'closed' => (Wf.fill, Wf.muted),
      _ when dark => (Wf.ink, Colors.white),
      _ when onGrey => (Wf.card, Wf.ink),
      _ => (Wf.fill, Wf.ink),
    };

    return AnimatedContainer(
      duration: Wf.motion(context, Wf.smooth),
      curve: Wf.curve,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (live) ...[const WfLiveDot(), const SizedBox(width: 6)],
          Text(
            label.toUpperCase(),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

/// Small dot that pulses a few times when it appears, then stays lit.
class WfLiveDot extends StatefulWidget {
  const WfLiveDot({super.key, this.color = Wf.ink});

  final Color color;

  @override
  State<WfLiveDot> createState() => _WfLiveDotState();
}

class _WfLiveDotState extends State<WfLiveDot>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // a handful of pulses to draw the eye, not a forever animation
    if (Wf.motion(context, Wf.fast) != Duration.zero && !_pulse.isAnimating) {
      _pulse.repeat(count: 3);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 8,
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (_, _) {
          final t = Curves.easeOut.transform(_pulse.value);
          return Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              if (_pulse.isAnimating)
                Transform.scale(
                  scale: 1 + t * 1.6,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: widget.color.withValues(alpha: 0.35 * (1 - t)),
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color,
                ),
                child: const SizedBox.expand(),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Full-width button: blue when [primary], light blue otherwise.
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
      backgroundColor: primary ? Wf.lapis : Wf.fill,
      foregroundColor: primary ? Colors.white : Wf.ink,
      padding: const EdgeInsets.symmetric(horizontal: 12),
    );
    final child = Text(label, maxLines: 1, overflow: TextOverflow.ellipsis);
    return WfPressable(
      enabled: onPressed != null,
      child: icon == null
          ? FilledButton(onPressed: onPressed, style: style, child: child)
          : FilledButton.icon(
              onPressed: onPressed,
              style: style,
              icon: Icon(icon, size: 20),
              label: child,
            ),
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

/// Light blue note box, e.g. "Only one game can be live at a time."
class WfNote extends StatelessWidget {
  const WfNote(this.text, {super.key, this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Wf.lapisSoft,
        borderRadius: BorderRadius.circular(Wf.radius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 22, color: Wf.lapis),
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

/// Progress bar that grows smoothly to its value, with "12 / 20" next to it.
class WfProgress extends StatelessWidget {
  const WfProgress({super.key, required this.value, required this.max});

  final int value;
  final int max;

  @override
  Widget build(BuildContext context) {
    final target = max == 0 ? 0.0 : (value / max).clamp(0.0, 1.0);
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: target),
              duration: Wf.motion(context, const Duration(milliseconds: 600)),
              curve: Wf.curve,
              builder: (_, v, _) =>
                  LinearProgressIndicator(value: v, minHeight: 8),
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

/// Light blue pill with a blue thumb that slides to the selected item:
/// "Round 1 | Round 2 | …".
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
    final duration = Wf.motion(context, Wf.smooth);
    final n = labels.length;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Wf.fill,
        borderRadius: BorderRadius.circular(Wf.radius),
      ),
      child: SizedBox(
        height: 40,
        child: Stack(
          children: [
            if (n > 0)
              AnimatedAlign(
                duration: duration,
                curve: Wf.curve,
                alignment: Alignment(
                  n == 1 ? 0 : -1 + 2 * selected / (n - 1),
                  0,
                ),
                child: FractionallySizedBox(
                  widthFactor: 1 / n,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Wf.lapis,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            Row(
              children: [
                for (final (i, label) in labels.indexed)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _enabled(i)
                          ? () {
                              if (i != selected) Wf.tick();
                              onSelected(i);
                            }
                          : (onLockedSelected == null
                                ? null
                                : () => onLockedSelected!(i)),
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: duration,
                          style: (text ?? const TextStyle()).copyWith(
                            fontWeight: FontWeight.w700,
                            color: i == selected
                                ? Colors.white
                                : (_enabled(i) ? Wf.ink : Wf.muted),
                          ),
                          child: Text(label, maxLines: 1),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Small uppercase section label, e.g. "PRE-START CHECKLIST".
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
        border: Border(top: BorderSide(color: Wf.line)),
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

/// One of the app's SVG drawings from assets/svg. They share the palette and
/// a flat style: soft ground shadow, a few gold and turquoise sparkles.
enum WfArtwork {
  games('empty_games'),
  team('empty_team'),
  questions('empty_questions'),
  offline('offline'),
  trophy('trophy'),
  search('search');

  const WfArtwork(this.file);

  final String file;

  String get asset => 'assets/svg/$file.svg';
}

/// Draws a [WfArtwork]. Decorative, so screen readers skip it: the text next
/// to it says the same thing.
class WfArt extends StatelessWidget {
  const WfArt(this.artwork, {super.key, this.height = 120});

  final WfArtwork artwork;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: height * 4 / 3,
      child: SvgPicture.asset(artwork.asset, excludeFromSemantics: true),
    );
  }
}

/// The club's mark: a gold girih star around a question mark.
class WfLogo extends StatelessWidget {
  const WfLogo({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/svg/logo.svg',
    width: size,
    height: size,
    semanticsLabel: 'Zakovat Club',
  );
}

/// Faint girih tile pattern, for the dark hero surfaces only.
class WfPattern extends StatelessWidget {
  const WfPattern({super.key, this.size = 220, this.opacity = 0.09});

  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/svg/girih_pattern.svg',
    width: size,
    height: size,
    excludeFromSemantics: true,
    colorFilter: ColorFilter.mode(
      Colors.white.withValues(alpha: opacity),
      BlendMode.srcIn,
    ),
  );
}

/// The one dark, patterned card on a screen: the live game on Home, the
/// team header, the profile header. Text and icons inside turn white.
class WfHero extends StatelessWidget {
  const WfHero({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Wf.s5),
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: Wf.heroGradient,
        borderRadius: BorderRadius.circular(Wf.radiusLg),
        boxShadow: Wf.lift,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Wf.radiusLg),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            child: Stack(
              children: [
                const Positioned(right: -60, top: -50, child: WfPattern()),
                Padding(
                  padding: padding,
                  child: IconTheme.merge(
                    data: const IconThemeData(color: Colors.white),
                    child: DefaultTextStyle.merge(
                      style: text.bodyMedium?.copyWith(color: Colors.white),
                      child: child,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tinted rounded square holding an icon, used as the leading element of
/// list rows and info rows so icons always sit in the same place.
class WfIconTile extends StatelessWidget {
  const WfIconTile(
    this.icon, {
    super.key,
    this.color = Wf.lapis,
    this.background = Wf.lapisSoft,
    this.size = 40,
  });

  final IconData icon;
  final Color color;
  final Color background;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(Wf.radiusSm + 2),
      ),
      child: Icon(icon, size: size * 0.55, color: color),
    );
  }
}

/// Fades and slides [child] up once when it first appears. For the one
/// entrance on a screen, not for every card.
class WfReveal extends StatelessWidget {
  const WfReveal({super.key, required this.child, this.delay = Duration.zero});

  final Widget child;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    final total = Wf.motion(context, Wf.slow + delay);
    if (total == Duration.zero) return child;
    final start = delay.inMilliseconds / total.inMilliseconds;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      builder: (_, t, child) {
        final v = Wf.curve.transform(
          ((t - start) / (1 - start)).clamp(0.0, 1.0),
        );
        return Opacity(
          opacity: v,
          child: Transform.translate(
            offset: Offset(0, (1 - v) * 24),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}
