import 'dart:async';
import 'dart:math';
import 'dart:ui';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:te_widgets/te_widgets.dart';

/// Every tunable number of the glass look in one place. Edit a value and hot-restart to try your own.
/// Alphas are 0-255. "dark" / "light" are the two theme brightnesses.
abstract final class TGlassTuning {
  // ── Backdrop (Liquid) ───────────────────────────────────────────────────────────────────────────────
  /// Colour saturation of what's behind the glass (1 = unchanged).
  static const double saturation = 1.4;

  /// Backdrop brightness scale: below 1 dims bright spots more than dark ones.
  static const double dimDark = 0.9;
  static const double dimLight = 1.0;

  // ── Fill (Liquid) ───────────────────────────────────────────────────────────────────────────────────
  /// Dark mode: how far the surface colour is lightened toward white (0-1).
  static const double darkFillLighten = 0.14;

  // ── Backed overlays ───────────────────────────────────────────────────────────────────────────────────
  /// Fill alpha of an overlay that floats over arbitrary content (menus, dropdowns, side sheets, panes over a web map): dense enough to read
  /// over anything, still glass. See [TGlassSurface.overlay].
  static const int overlayFillAlpha = 215;

  /// How solid the layout background painted inside such an overlay is ([TGlassBackdrop]): a little under 1 lets what is behind show faintly,
  /// like glass, while the content stays readable.
  static const double overlayBackdropOpacity = 0.7;

  /// Dark mode: fill alpha as a fraction of [TGlassStyle.fillAlpha] (lower = more see-through).
  static const double darkFillAlphaFactor = 0.5;

  /// Light mode: how far the surface colour is mixed toward white (0-1).
  static const double lightFillWhiten = 0.5;

  // ── Elevation shadow (Liquid) ───────────────────────────────────────────────────────────────────────
  static const int shadowAlphaDark = 34;
  static const int shadowAlphaLight = 30;
  static const double shadowBlur = 16;
  static const double shadowOffsetY = 5;

  /// Tight contact shadow right under the edge.
  static const int contactShadowAlphaDark = 14;
  static const int contactShadowAlphaLight = 16;
  static const double contactShadowBlur = 5;
  static const double contactShadowOffsetY = 2;

  // ── Inner glow (Liquid): soft wash just inside the edge. Gradient stops are top, upper-mid, lower-mid, bottom.
  static const double glowWidth = 14;
  static const double glowBlur = 9;
  static const List<int> glowAlphaDark = [32, 8, 8, 26];
  static const List<int> glowAlphaLight = [44, 10, 10, 32];

  // ── Lens bands (Liquid): light bands inside the top and bottom edges ────────────────────────────────
  /// Band height as a fraction of the surface height, clamped to [bandMinHeight]..[bandMaxHeight].
  static const double bandHeightFactor = 0.3;
  static const double bandMinHeight = 8;
  static const double bandMaxHeight = 26;

  /// Gap between the edge and the bands.
  static const double bandInset = 2.5;
  static const int topBandAlphaDark = 26;
  static const int topBandAlphaLight = 38;
  static const int bottomBandAlphaDark = 14;
  static const int bottomBandAlphaLight = 24;

  // ── Edge ring (Liquid) ──────────────────────────────────────────────────────────────────────────────
  /// Crisp line: width and alpha stops (top, upper-mid, lower-mid, bottom).
  static const double ringWidth = 1;
  static const List<int> ringAlphaDark = [90, 36, 36, 66];
  static const List<int> ringAlphaLight = [235, 120, 110, 190];

  /// Light mode: dark hairline just outside the white ring (alpha stops top to bottom), so the pane's outline reads
  /// against a pale background, where a white edge alone disappears.
  static const List<int> outlineAlphaLight = [22, 18, 22, 34];
  static const Color outlineColorLight = Color(0xFF0E2A2E);

  /// Soft blurred band under the crisp line.
  static const double ringSoftWidth = 2;
  static const double ringSoftBlur = 2;
  static const List<int> ringSoftAlphaDark = [24, 10, 10, 18];
  static const List<int> ringSoftAlphaLight = [36, 15, 15, 26];

  // ── Background blobs ────────────────────────────────────────────────────────────────────────────────
  /// Default colour mix of the animated glass background (the "Lagoon" preset: deep teal, sea teal, mint and a violet
  /// haze), used until the user or `initializeApp(glassColors: ...)` sets another.
  static const List<Color> defaultBlobColors = lagoonColors;

  /// Accent used with the default palette while the user has not picked one.
  static const Color defaultAccent = lagoonAccent;

  /// Deep teal into mint with a soft violet haze.
  static const List<Color> lagoonColors = [Color(0xFF2E5F63), Color(0xFF4C8A89), Color(0xFF9DCBBE), Color(0xFF7F7BB5)];
  static const Color lagoonAccent = Color(0xFF1E8C95);

  /// The former default mix (the "Slate Blue" preset).
  static const List<Color> slateBlueColors = [Color(0xFF3B6EA5), Color(0xFF5B8DB8), Color(0xFF7AA5C9), Color(0xFF4A5F8A)];

  // ── Light layout background (non-glass) ─────────────────────────────────────────────────────────────
  /// Vertical wash of the light background (glass and plain), top to bottom, built from a palette: a deep band of its
  /// first colour behind the top bar and page title, then the second and third fading toward an almost white tint of
  /// the third. With Lagoon: deep teal, sea teal, mint, near-white mint. Stops are [lightWashStopsPx].
  static List<Color> lightWashFor(List<Color> palette) {
    Color at(int i) => palette[i % palette.length];
    final w = Colors.white;
    return [
      Color.lerp(at(0), w, 0.12)!,
      Color.lerp(at(0), w, 0.2)!,
      Color.lerp(at(1), w, 0.3)!,
      Color.lerp(at(2), w, 0.35)!,
      Color.lerp(at(2), w, 0.75)!,
      Color.lerp(at(2), w, 0.86)!,
    ];
  }

  /// Stops of [lightWashFor] in logical pixels from the top, so the deep band keeps its height on any screen. Past the
  /// last stop the last colour continues.
  static const List<double> lightWashStopsPx = [0, 100, 180, 300, 500, 900];

  /// Height of the deep band: [TOnWash] content whose centre is above it gets light text.
  static const double lightWashBandPx = 100;

  // ── Light glass (glass mode in light) ────────────────────────────────────────────────────────────────
  /// Sheen of a light glass pane over its fill: a glossy top-left highlight, a clear middle, a soft bottom-right
  /// reflection (alpha at the three stops). The fill under it is set by [lightFillFloor] and [lightFillScale].
  static const List<int> lightGlassSheenAlpha = [150, 0, 60];

  /// Liquid light: fill alpha as a fraction of the frosted light fill (see [lightFillFloor]), a little thinner so the
  /// wash shows through and the rim carries the shape.
  static const double lightLiquidFillFactor = 0.85;

  /// Light glass fill alpha from the "Fill opacity" tweak: [lightFillFloor] + tweak × [lightFillScale]. The floor keeps
  /// panes white enough for dark text over the teal; the slider still moves it (default 128 → about 65 % white).
  static const int lightFillFloor = 70;
  static const double lightFillScale = 0.75;

  /// Input field fill on light glass (white alpha).
  static const int lightGlassFieldAlpha = 120;

  /// Alpha of the drifting colour blobs over the light wash (the palette, lifted toward white).
  static const int lightWashBlobAlpha = 28;

  /// Light glass panes on the wash's deep band ([TOnWash], e.g. an outline button with white text): fill alpha and
  /// sheen scale, much clearer than a regular pane so the white text keeps its contrast.
  static const int onWashPaneAlpha = 40;
  static const double onWashPaneSheen = 0.45;

  // ── Glass background wash (dark) ─────────────────────────────────────────────────────────────────────
  /// The glass ground is a vertical wash built from the palette's first colour, like the light wash: how far the top
  /// is darkened, and how much of that colour the middle and bottom keep over the dark surface.
  static const double glassWashTopDarken = 0.12;
  static const double glassWashMid = 0.55;
  static const double glassWashBottom = 0.2;
  static const List<double> glassWashStops = [0, 0.4, 1];

  /// Blob alpha behind the glass.
  static const int blobAlphaDark = 38; // 15 %
  static const int blobAlphaLight = 10;

  /// Image background: alpha of the colour blobs laid over the photo (the photo's own palette; they follow the pointer
  /// and drift when idle). Lower = the photo shows more.
  static const int imageBlobAlphaDark = 38; // 15 %
  static const int imageBlobAlphaLight = 19;

  /// Image background: blob size as a fraction of the screen's longer side.
  static const double imageBlobRadius = 0.5;

  /// Image background: how the blobs blend with the photo (srcOver = plain tint, softLight/overlay = punchier colour).
  static const BlendMode imageBlobBlend = BlendMode.srcOver;

  /// Seconds for one auto-drift loop.
  static const double autoDriftLoopSeconds = 40;

  /// How fast blobs ease toward the pointer (higher = snappier).
  static const double pointerEase = 2.5;

  /// How far the pointer pulls blobs (fraction of the screen).
  static const double pointerPull = 0.35;
}

/// User-adjustable glass settings (the customizer's Glass sections). Scales are relative to the look's default,
/// so 1 always means "as designed" for both frosted and liquid.
@immutable
class TGlassTweaks {
  /// Backdrop blur sigma behind glass surfaces.
  final double blur;

  /// Backdrop colour saturation scale.
  final double saturation;

  /// Backdrop brightness scale (below 1 dims what is behind the glass).
  final double brightness;

  /// Alpha (0-255) of the surface fill.
  final int fillAlpha;

  /// Alpha (0-255) of the specular edge.
  final int shine;

  /// Saturation scale of the background photo.
  final double imageSaturation;

  /// Brightness scale of the background photo.
  final double imageBrightness;

  /// How strongly the pointer pulls the blobs / parallax (scale).
  final double pointerPull;

  /// Auto-drift speed (scale).
  final double driftSpeed;

  /// Defaults of each look (liquid is the constructor default).
  static TGlassTweaks defaults(TGlassLook look) =>
      look == TGlassLook.liquid ? const TGlassTweaks() : const TGlassTweaks(blur: 24, saturation: 0.9, fillAlpha: 107, shine: 77);

  const TGlassTweaks({
    this.blur = 15,
    this.saturation = 0.85,
    this.brightness = 1,
    this.fillAlpha = 128,
    this.shine = 128,
    this.imageSaturation = 0.9,
    this.imageBrightness = 0.75,
    this.pointerPull = 1,
    this.driftSpeed = 1,
  });

  TGlassTweaks copyWith({
    double? blur,
    double? saturation,
    double? brightness,
    int? fillAlpha,
    int? shine,
    double? imageSaturation,
    double? imageBrightness,
    double? pointerPull,
    double? driftSpeed,
  }) =>
      TGlassTweaks(
        blur: blur ?? this.blur,
        saturation: saturation ?? this.saturation,
        brightness: brightness ?? this.brightness,
        fillAlpha: fillAlpha ?? this.fillAlpha,
        shine: shine ?? this.shine,
        imageSaturation: imageSaturation ?? this.imageSaturation,
        imageBrightness: imageBrightness ?? this.imageBrightness,
        pointerPull: pointerPull ?? this.pointerPull,
        driftSpeed: driftSpeed ?? this.driftSpeed,
      );

  Map<String, num> toJson() => {
        'blur': blur,
        'saturation': saturation,
        'brightness': brightness,
        'fillAlpha': fillAlpha,
        'shine': shine,
        'imageSaturation': imageSaturation,
        'imageBrightness': imageBrightness,
        'pointerPull': pointerPull,
        'driftSpeed': driftSpeed,
      };

  factory TGlassTweaks.fromJson(Map<String, dynamic> j) {
    const d = TGlassTweaks();
    double n(String k, double def) => (j[k] as num?)?.toDouble() ?? def;
    return TGlassTweaks(
      blur: n('blur', d.blur),
      saturation: n('saturation', d.saturation),
      brightness: n('brightness', d.brightness),
      fillAlpha: n('fillAlpha', d.fillAlpha.toDouble()).round(),
      shine: n('shine', d.shine.toDouble()).round(),
      imageSaturation: n('imageSaturation', d.imageSaturation),
      imageBrightness: n('imageBrightness', d.imageBrightness),
      pointerPull: n('pointerPull', d.pointerPull),
      driftSpeed: n('driftSpeed', d.driftSpeed),
    );
  }
}

/// Colour matrix with saturation [s] and brightness (RGB scale) [k].
ColorFilter _satBrightFilter(double s, double k) {
  final r = 0.2126 * (1 - s), g = 0.7152 * (1 - s), b = 0.0722 * (1 - s);
  return ColorFilter.matrix(<double>[
    (r + s) * k, g * k, b * k, 0, 0, //
    r * k, (g + s) * k, b * k, 0, 0,
    r * k, g * k, (b + s) * k, 0, 0,
    0, 0, 0, 1, 0,
  ]);
}

/// Visual flavour of glass surfaces.
enum TGlassLook {
  /// Flat frosted glass: blur, translucent fill, light border.
  frosted,

  /// Raised, thick glass: outer elevation shadow, bright/dark rim, inner glow and boosted colour behind it.
  liquid;

  String get label => this == frosted ? 'Frosted' : 'Liquid';
}

/// Look of the optional liquid-glass mode: blurred backdrop, translucent fill and a light-catching edge.
@immutable
class TGlassStyle {
  /// Backdrop blur sigma.
  final double blur;

  /// Alpha (0-255) of the surface fill laid over the blurred backdrop.
  final int fillAlpha;

  /// Fill alpha in light mode: higher than [fillAlpha] so dark text stays readable over the colourful backdrop.
  final int lightFillAlpha;

  /// Alpha (0-255) of the specular border.
  final int borderAlpha;

  /// Alpha (0-255) of the top-left sheen gradient.
  final int highlightAlpha;

  /// Frosted (flat) or liquid (raised, thick) rendering.
  final TGlassLook look;

  /// Scales on the look's default backdrop saturation / brightness (see [TGlassTweaks]).
  final double saturationScale;
  final double brightnessScale;

  bool get isLiquid => look == TGlassLook.liquid;

  const TGlassStyle({
    this.blur = 18,
    this.fillAlpha = 120,
    this.lightFillAlpha = 120,
    this.borderAlpha = 90,
    this.highlightAlpha = 50,
    this.look = TGlassLook.frosted,
    this.saturationScale = 1,
    this.brightnessScale = 1,
  });

  /// Backdrop filter: blur, plus a saturation boost in liquid mode so the colour behind the glass stays vivid.
  /// [dark]: scales the backdrop down so bright spots (a blob under the pointer) are dimmed more than dark ones,
  /// which keeps text on the glass readable wherever the background drifts.
  ImageFilter backdropFilterFor(bool dark) {
    final blurFilter = ImageFilter.blur(sigmaX: blur, sigmaY: blur);
    final liquidBase = isLiquid;
    final sat = (liquidBase ? TGlassTuning.saturation : 1.0) * saturationScale;
    final k = (liquidBase ? (dark ? TGlassTuning.dimDark : TGlassTuning.dimLight) : 1.0) * brightnessScale;
    if (sat == 1 && k == 1) return blurFilter;
    return ImageFilter.compose(outer: _satBrightFilter(sat, k), inner: blurFilter);
  }

  /// Translucent version of [c] for small widgets (chips) that sit on a glass surface and skip the costly blur.
  Color tint(Color c) => c.withAlpha((c.a * 255 * fillAlpha / 255 + 40).clamp(0, 255).round());

  /// Light-catching edge colour for tinted small widgets.
  Color get edge => Colors.white.withAlpha(borderAlpha);

  /// Edge colour for the current brightness: a bright specular white in light mode (stronger than dark mode's so it
  /// still shines over pale backdrops), the regular [edge] in dark mode.
  Color edgeOf(BuildContext context) => context.colors.isDarkMode ? edge : Colors.white.withAlpha(235);

  /// [c] made translucent when glass is active (for fields, buttons and other small surfaces that sit on glass
  /// without their own blur). Returns [c] unchanged when glass is off or [c] is already transparent.
  static Color surface(BuildContext context, Color c, [bool? override]) {
    final style = resolve(context, override);
    if (style == null || c.a == 0) return c;
    final dark = context.colors.isDarkMode;
    return c.withAlpha(dark ? style.fillAlpha : style.lightFillAlpha - 20);
  }

  /// Glass-tuned copy of [s]: stronger outlines and secondary text, because the regular palette's faint greys
  /// disappear over the blurred, colourful backdrop. Used only when glass is on, so the regular palette is untouched.
  static ColorScheme scheme(ColorScheme s) {
    final dark = s.brightness == Brightness.dark;
    final toward = dark ? Colors.white : Colors.black;
    Color mix(Color c, double t) => Color.lerp(c, toward, t)!;
    return s.copyWith(
      // Clearly muted next to onSurface (secondary text, table keys) yet still readable over the blurred backdrop.
      onSurfaceVariant: Color.lerp(s.onSurface, s.surface, 0.125)!,
      outline: mix(s.outline, dark ? 0.45 : 0.25),
      outlineVariant: mix(s.outlineVariant, dark ? 0.35 : 0.15),
    );
  }

  /// [solid] normally; in glass mode a light frosted overlay instead (for small opaque chips such as icon buttons
  /// and badges that would otherwise read as dark blocks over the backdrop).
  static Color frost(BuildContext context, Color solid) {
    if (resolve(context) == null) return solid;
    return Colors.white.withAlpha(context.colors.isDarkMode ? 28 : 150);
  }

  /// Hover highlight for menu/list rows on glass: a light wash (dark mode) or primary tint (light mode) in place of
  /// the opaque dim surface, which reads as a dark slab over the backdrop.
  static Color hoverOverlay(BuildContext context) {
    final colors = context.colors;
    return colors.isDarkMode ? Colors.white.withAlpha(32) : colors.primary.withAlpha(28);
  }

  /// Selected-row highlight on glass: a primary wash.
  static Color activeOverlay(BuildContext context) {
    final colors = context.colors;
    return colors.primary.withAlpha(colors.isDarkMode ? 90 : 48);
  }

  /// Visible outline for fields on glass: the theme's faint outline vanishes over the blurred backdrop.
  Color fieldEdge(BuildContext context) {
    final colors = context.colors;
    // The glass scheme's outline (see [scheme]) already carries the contrast; keep it near-opaque.
    return colors.outline.withAlpha(colors.isDarkMode ? 200 : 170);
  }

  /// Resolves whether glass is active: [override] true/false wins, null follows the app theme
  /// ([TWidgetThemeExtension.glass], off by default). Returns null when glass is off.
  static TGlassStyle? resolve(BuildContext context, [bool? override]) {
    final themed = context.themeOrNull?.glass;
    return switch (override) {
      true => themed ?? const TGlassStyle(),
      false => null,
      null => themed,
    };
  }
}

/// Glass surface: clips to [borderRadius], blurs what is behind it and paints a translucent [color]
/// with a sheen and a specular border. Needs something colourful behind it to read as glass.
class TGlassSurface extends StatelessWidget {
  final TGlassStyle style;
  final BorderRadius borderRadius;
  final Color color;
  final Widget child;

  /// Fill alpha override (0-255); strong surfaces (snackbars, tooltips) keep text readable.
  final int? alpha;

  /// Light mode: scale on the white sheen ([TGlassTuning.lightGlassSheenAlpha]); below 1 lets more of the background through.
  final double lightSheen;

  const TGlassSurface({
    super.key,
    required this.style,
    required this.borderRadius,
    required this.color,
    required this.child,
    this.alpha,
    this.lightSheen = 1,
  });

  /// Wraps [child] in a glass surface when glass is active, else returns it unchanged. Callers drop their own
  /// opaque fill when [TGlassStyle.resolve] is non-null.
  static Widget wrap(BuildContext context,
      {required BorderRadius radius, required Color color, required Widget child, int? alpha, double lightSheen = 1}) {
    final style = TGlassStyle.resolve(context);
    if (style == null) return child;
    return TGlassSurface(style: style, borderRadius: radius, color: color, alpha: alpha, lightSheen: lightSheen, child: child);
  }

  /// Tint of a backed overlay: in dark mode the theme's background colour (the default mid surface, lightened by the glass, turns a washed-out
  /// grey over bright content); in light mode the theme surface, which already reads well.
  static Color overlayTint(BuildContext context) {
    final theme = Theme.of(context);
    return theme.brightness == Brightness.dark ? theme.scaffoldBackgroundColor : theme.colorScheme.surface;
  }

  /// A glass overlay that stays readable over ANY content: a dense fill ([TGlassTuning.overlayFillAlpha]) in [overlayTint], with the layout's own
  /// background painted inside ([TGlassBackdrop]) so the pane reads like the page around it and its glass rows have something to blur, even over
  /// a platform view (a web map) the backdrop blur cannot reach. Menus, dropdowns and side sheets use it. Returns [child] unchanged without glass.
  static Widget overlay(BuildContext context,
      {required BorderRadius radius, required Widget child, EdgeInsetsGeometry padding = EdgeInsets.zero}) {
    final style = TGlassStyle.resolve(context);
    if (style == null) return padding == EdgeInsets.zero ? child : Padding(padding: padding, child: child);
    return TGlassSurface(
      style: style,
      borderRadius: radius,
      color: overlayTint(context),
      alpha: TGlassTuning.overlayFillAlpha,
      child: TGlassBackdrop(borderRadius: radius, padding: padding, child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final white = Colors.white;
    final dark = context.colors.isDarkMode;
    final liquid = style.isLiquid;
    // With a `gradient`, BoxDecoration does not paint `color` as a fill: the colour's alpha scales the gradient's opacity
    // instead. Dark mode is tuned with that scaling; light mode leaves the colour out and paints its fill as a separate
    // layer under the sheen. An explicit [alpha] (dense surfaces: tooltips, snackbars, panes over a web map the blur
    // cannot reach) always gets that separate fill.
    // Light glass (glass mode): a see-through white fill (the "Fill opacity" tweak, thinner for liquid) under a glossy
    // sheen with a clear middle.
    final lightGlass = !dark;
    final lightBase = TGlassTuning.lightFillFloor + style.lightFillAlpha * TGlassTuning.lightFillScale;
    final lightFillAlpha = alpha ?? (liquid ? lightBase * TGlassTuning.lightLiquidFillFactor : lightBase).round();
    final fill = lightGlass
        ? Color.lerp(color, white, TGlassTuning.lightFillWhiten)!.withAlpha(lightFillAlpha.clamp(0, 255))
        : alpha == null
            ? null
            : (dark
                    ? (liquid ? Color.lerp(color, white, TGlassTuning.darkFillLighten)! : color)
                    : Color.lerp(color, white, TGlassTuning.lightFillWhiten)!)
                .withAlpha(alpha!);
    final sheen = DecoratedBox(
      decoration: BoxDecoration(
        // Liquid dark: a lighter, more transparent fill so the colour behind shows through instead of a dark slab.
        color: dark
            ? (liquid ? Color.lerp(color, white, TGlassTuning.darkFillLighten)! : color)
                .withAlpha(alpha ?? (liquid ? (style.fillAlpha * TGlassTuning.darkFillAlphaFactor).round() : style.fillAlpha))
            : null,
        borderRadius: borderRadius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          // Light mode: glossy sheen, bright at the top-left, a clear band in the middle, a soft reflection at the bottom-right.
          colors: dark
              ? [white.withAlpha(style.highlightAlpha), white.withAlpha(0)]
              : [for (final a in TGlassTuning.lightGlassSheenAlpha) white.withAlpha((a * lightSheen).round().clamp(0, 255))],
          stops: dark ? null : const [0.0, 0.55, 1.0],
        ),
        border: liquid ? null : Border.all(color: style.edgeOf(context), width: dark ? 1 : 1.4),
      ),
      child: child,
    );
    final glass = ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: style.backdropFilterFor(dark),
        child: fill == null ? sheen : DecoratedBox(decoration: BoxDecoration(color: fill, borderRadius: borderRadius), child: sheen),
      ),
    );
    if (!liquid) return glass;
    // Both are foreground painters: a shadow painted *under* the glass is picked up by the backdrop blur and bleeds
    // into the pane as a dark inset shadow.
    return CustomPaint(
      foregroundPainter: _LiquidRimPainter(borderRadius, dark),
      child: CustomPaint(foregroundPainter: _LiquidShadowPainter(borderRadius, dark), child: glass),
    );
  }
}

/// Liquid-glass rim (inner glow, lens bands and edge ring) painted over [child], for nested panels that sit on a glass
/// surface and skip the blur. Returns [child] unchanged unless the active glass look is liquid.
class TGlassRim extends StatelessWidget {
  final BorderRadius borderRadius;
  final Widget child;
  const TGlassRim({super.key, required this.borderRadius, required this.child});

  @override
  Widget build(BuildContext context) {
    if (TGlassStyle.resolve(context)?.isLiquid != true) return child;
    return CustomPaint(foregroundPainter: _LiquidRimPainter(borderRadius, context.colors.isDarkMode), child: child);
  }
}

/// Soft elevation shadow, painted only outside the surface so it never shows through the translucent glass.
class _LiquidShadowPainter extends CustomPainter {
  final BorderRadius radius;
  final bool dark;
  _LiquidShadowPainter(this.radius, this.dark);

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = radius.toRRect(Offset.zero & size);
    canvas.save();
    // Even-odd: big rect minus the pane, so only the area outside the pane is painted (the shadow is a foreground
    // layer, drawing it unclipped would darken the content).
    canvas.clipPath(Path()
      ..fillType = PathFillType.evenOdd
      ..addRect((Offset.zero & size).inflate(80))
      ..addRRect(rrect));
    canvas.drawRRect(
      rrect.shift(const Offset(0, TGlassTuning.shadowOffsetY)),
      Paint()
        ..color = Colors.black.withAlpha(dark ? TGlassTuning.shadowAlphaDark : TGlassTuning.shadowAlphaLight)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, TGlassTuning.shadowBlur),
    );
    canvas.drawRRect(
      rrect.shift(const Offset(0, TGlassTuning.contactShadowOffsetY)),
      Paint()
        ..color = Colors.black.withAlpha(dark ? TGlassTuning.contactShadowAlphaDark : TGlassTuning.contactShadowAlphaLight)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, TGlassTuning.contactShadowBlur),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LiquidShadowPainter old) => old.radius != radius || old.dark != dark;
}

/// Thick-glass edge: a smooth, even ring that is a little brighter along the top and bottom (like light catching a
/// curved lens edge), plus a soft inner glow. The gradient runs top-to-bottom, not corner-to-corner, so wide rows
/// don't end up with one bright end and one dull end.
class _LiquidRimPainter extends CustomPainter {
  final BorderRadius radius;
  final bool dark;
  _LiquidRimPainter(this.radius, this.dark);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = radius.toRRect(rect);
    LinearGradient vertical(List<int> a) => LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [for (final v in a) Colors.white.withAlpha(v)],
        );
    canvas.save();
    canvas.clipRRect(rrect);
    // Inner glow: soft, wide and symmetric, strongest at the top and bottom edges.
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = TGlassTuning.glowWidth
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, TGlassTuning.glowBlur)
        ..shader = vertical(dark ? TGlassTuning.glowAlphaDark : TGlassTuning.glowAlphaLight).createShader(rect),
    );
    canvas.restore();
    // Fake lens: soft light bands just inside the top and bottom edges, following the rounded corners (the look of
    // light bending through a thick curved edge, without a refraction shader, which web can't run).
    final bandH = (size.height * TGlassTuning.bandHeightFactor).clamp(TGlassTuning.bandMinHeight, TGlassTuning.bandMaxHeight);
    canvas.save();
    canvas.clipRRect(rrect.deflate(TGlassTuning.bandInset));
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, bandH + 3),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withAlpha(dark ? TGlassTuning.topBandAlphaDark : TGlassTuning.topBandAlphaLight),
            Colors.white.withAlpha(0)
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, bandH + 3)),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, size.height - bandH - 3, size.width, bandH + 3),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            Colors.white.withAlpha(dark ? TGlassTuning.bottomBandAlphaDark : TGlassTuning.bottomBandAlphaLight),
            Colors.white.withAlpha(0)
          ],
        ).createShader(Rect.fromLTWH(0, size.height - bandH - 3, size.width, bandH + 3)),
    );
    canvas.restore();
    // Light: a faint dark hairline on the very edge outlines the pane on a pale background; the white ring sits
    // just inside it as the highlight.
    if (!dark) {
      canvas.drawRRect(
        rrect.deflate(0.25),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.75
          ..isAntiAlias = true
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [for (final v in TGlassTuning.outlineAlphaLight) TGlassTuning.outlineColorLight.withAlpha(v)],
          ).createShader(rect),
      );
    }
    // Edge ring: even all round, slightly brighter at top and bottom, softened by a faint wider blurred pass.
    final edge = rrect.deflate(dark ? 0.6 : 1.1);
    final ring = vertical(dark ? TGlassTuning.ringAlphaDark : TGlassTuning.ringAlphaLight);
    canvas.drawRRect(
      edge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = TGlassTuning.ringSoftWidth
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, TGlassTuning.ringSoftBlur)
        ..shader = vertical(dark ? TGlassTuning.ringSoftAlphaDark : TGlassTuning.ringSoftAlphaLight).createShader(rect),
    );
    canvas.drawRRect(
      edge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = TGlassTuning.ringWidth
        ..isAntiAlias = true
        ..shader = ring.createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_LiquidRimPainter old) => old.radius != radius || old.dark != dark;
}

/// The layout's own glass background ([TGlassBackground]: the theme base with its drifting colour blobs, or the user's glass image), painted at
/// [opacity] behind [child] inside a pane. For panes that float over content the glass blur cannot make readable, or cannot reach at all (a web
/// map is a platform view): the pane then reads like the page around it, and its glass rows have something Flutter-drawn to blur. Sized by
/// [child]; without glass it is just [padding] around [child].
class TGlassBackdrop extends StatelessWidget {
  const TGlassBackdrop({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.borderRadius = BorderRadius.zero,
    this.opacity = TGlassTuning.overlayBackdropOpacity,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;

  /// How solid the painted background is (see [TGlassTuning.overlayBackdropOpacity]).
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final padded = padding == EdgeInsets.zero ? child : Padding(padding: padding, child: child);
    if (TGlassStyle.resolve(context) == null) return padded;
    return ClipRRect(
      borderRadius: borderRadius,
      child: Stack(
        children: [
          // Fills whatever size the content takes: the background's own Stack expands, so it must not size the pane.
          Positioned.fill(
            child: ExcludeSemantics(
              child: IgnorePointer(
                child: Opacity(opacity: opacity, child: const TGlassBackground(child: SizedBox.expand())),
              ),
            ),
          ),
          padded,
        ],
      ),
    );
  }
}

/// Colourful gradient blobs that give [TGlassSurface] something to refract. Shown behind the layout in glass mode.
///
/// Settings come from the theme state: custom colour mix, pointer reaction (+ auto drift after the configurable idle time, default 10s, can be
/// turned off), or a static image (user-picked and stored in IndexedDB, or an asset set from code).
class TGlassBackground extends ConsumerStatefulWidget {
  final Widget child;

  /// Overrides the theme's colour mix.
  final List<Color>? colors;

  /// Non-glass mode: soft tinted blobs over [base] that drift and follow the pointer like the glass background,
  /// but ignore glass images and the glass colour/alpha settings (the animation switches still apply).
  final bool plain;

  /// Flat colour under the blobs in [plain] mode.
  final Color? base;

  /// [plain] mode: vertical gradient (top to bottom) painted under the blobs instead of [base], with stops as
  /// fractions ([washStops]) or in logical pixels from the top ([washStopsPx]).
  final List<Color>? wash;
  final List<double>? washStops;
  final List<double>? washStopsPx;

  /// [plain] mode: blob alpha (0-255).
  final int plainAlpha;

  const TGlassBackground({
    super.key,
    required this.child,
    this.colors,
    this.plain = false,
    this.base,
    this.wash,
    this.washStops,
    this.washStopsPx,
    this.plainAlpha = 10,
  });

  @override
  ConsumerState<TGlassBackground> createState() => _TGlassBackgroundState();
}

class _TGlassBackgroundState extends ConsumerState<TGlassBackground> with SingleTickerProviderStateMixin {
  Duration _idle = const Duration(seconds: 10);
  static const _autoSpeed = 2 * pi / TGlassTuning.autoDriftLoopSeconds; // radians per second

  final _phase = ValueNotifier<double>(0);
  final _pointer = ValueNotifier<Offset>(const Offset(0.5, 0.5)); // smoothed, 0-1
  Offset _target = const Offset(0.5, 0.5);
  late final Ticker _ticker = createTicker(_tick);
  Timer? _idleTimer;
  Duration _last = Duration.zero;
  bool _auto = false;
  bool _enabled = false;
  double _speedScale = 1;

  void _sync(bool enabled) {
    if (enabled == _enabled) return;
    _enabled = enabled;
    if (enabled) {
      GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
      _restartIdle();
    } else {
      GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
      _idleTimer?.cancel();
      _auto = false;
      if (_ticker.isActive) _ticker.stop();
    }
  }

  void _restartIdle() {
    _idleTimer?.cancel();
    _idleTimer = Timer(_idle, () {
      _auto = true;
      _start();
    });
  }

  void _start() {
    if (_ticker.isActive) return;
    _last = Duration.zero;
    _ticker.start();
  }

  void _onPointer(PointerEvent e) {
    if (e is! PointerHoverEvent && e is! PointerMoveEvent && e is! PointerDownEvent) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || box.size.isEmpty) return;
    final p = box.globalToLocal(e.position);
    _target = Offset((p.dx / box.size.width).clamp(0, 1), (p.dy / box.size.height).clamp(0, 1));
    _auto = false;
    _restartIdle();
    _start();
  }

  void _tick(Duration now) {
    final dt = _last == Duration.zero ? 0.016 : (now - _last).inMicroseconds / 1e6;
    _last = now;
    // Ease the pointer influence toward the target, frame-rate independent.
    final k = 1 - exp(-dt * TGlassTuning.pointerEase);
    final next = Offset.lerp(_pointer.value, _target, k)!;
    final moving = (next - _target).distance > 0.001;
    _pointer.value = moving ? next : _target;
    if (_auto) _phase.value += dt * _autoSpeed * _speedScale;
    if (!_auto && !moving) _ticker.stop();
  }

  @override
  void dispose() {
    _sync(false);
    _ticker.dispose();
    _phase.dispose();
    _pointer.dispose();
    super.dispose();
  }

  /// Blurred (or plain) photo. Kept in its own repaint boundary so the parallax moves a cached layer instead of
  /// re-blurring the photo every frame.
  Widget photo(double blur, Widget image) => RepaintBoundary(
        child: blur > 0
            ? ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: blur, sigmaY: blur, tileMode: TileMode.mirror), child: image)
            : image,
      );

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final dark = scheme.isDarkMode;
    final state = ref.watch(themeNotifierProvider);
    // One stable layer stack for the whole load: BlurHash preview (always the same keyed element, so it is never
    // rebuilt or re-decoded) with the real image fading in on top once it has decoded. Changing the tree shape between
    // "loading" and "loaded" is what used to restart the preview and flash empty frames.
    ImageFrameBuilder fade(int ms) => (c, child, frame, sync) => AnimatedOpacity(
          opacity: frame == null ? 0 : 1,
          duration: Duration(milliseconds: ms),
          curve: Curves.easeInOut,
          child: child,
        );
    final frame = fade(700);
    // Image source: the user's image, else the code-set asset (kept locally after its first download).
    final hash = state.glassImageHash ?? state.glassAssetHash;
    // A user image that is still loading from storage must not be preceded by the code asset: its own BlurHash and
    // thumbnail hold the place until the bytes arrive.
    final userImage = state.glassImageHash != null || state.glassImageThumb != null;
    final bytes = state.glassImageBytes ?? (userImage ? null : state.glassAssetBytes);
    final Widget? real = state.glassStatic && bytes != null
        ? Image.memory(bytes,
            key: ValueKey('glass-image-${identityHashCode(bytes)}'), fit: BoxFit.cover, gaplessPlayback: true, frameBuilder: frame)
        : null;
    // An asset that is still being fetched counts as loading: show the preview (or nothing), never the animated blobs.
    final loading = state.glassStatic && bytes == null && state.glassImageAsset != null;
    // Middle stage: the code-supplied tiny thumbnail, stretched (so naturally soft) and faded in over the BlurHash.
    // The user's own thumbnail replaces the one from code as soon as they have their own image.
    final thumbBytes = state.glassImageThumb ?? (state.glassImageHash != null ? null : state.glassThumbBytes);
    final thumb = state.glassStatic && thumbBytes != null
        ? Image.memory(thumbBytes,
            key: ValueKey('glass-thumb-${identityHashCode(thumbBytes)}'),
            fit: BoxFit.cover,
            gaplessPlayback: true,
            filterQuality: FilterQuality.medium,
            frameBuilder: fade(450))
        : null;
    // Decorative only: excluded from semantics. Left in, the photo is a screen-sized "image" node, and on the web (semantics on) that node
    // sits above the page and takes every pointer event meant for a platform view below it (a Google map stopped panning, zooming and
    // taking clicks).
    final image = state.glassStatic && (real != null || hash != null || thumb != null || loading)
        ? ExcludeSemantics(
            child: Stack(fit: StackFit.expand, children: [
              if (hash != null) TBlurHashView(key: const ValueKey('glass-blurhash'), hash: hash),
              if (thumb != null) thumb,
              if (real != null) real,
            ]),
          )
        : null;
    final tweaks = state.glassTweaks;
    _speedScale = tweaks.driftSpeed;
    final idle = Duration(seconds: state.glassIdleSeconds);
    if (idle != _idle) {
      _idle = idle;
      if (_enabled && !_auto) _restartIdle();
    }
    // The pointer reaction and auto drift drive both the blobs and the image's parallax.
    _sync(state.glassAnimated);

    if (widget.plain) {
      return Stack(fit: StackFit.expand, children: [
        RepaintBoundary(
          child: CustomPaint(
            painter: _BlobPainter(
                _phase, _pointer, widget.colors ?? [scheme.primary, scheme.primary], widget.base ?? scheme.surface, widget.plainAlpha,
                wash: widget.wash, washStops: widget.washStops, washStopsPx: widget.washStopsPx, pull: tweaks.pointerPull),
          ),
        ),
        widget.child,
      ]);
    }

    if (image != null) {
      final blur = state.glassImageBlur;
      return Stack(fit: StackFit.expand, children: [
        // Blur softens photo detail so it doesn't fight the content; the clip stops blurred edges bleeding in.
        ClipRect(
          child: photo(
            blur,
            tweaks.imageSaturation == 1 && tweaks.imageBrightness == 1
                ? image
                : ColorFiltered(colorFilter: _satBrightFilter(tweaks.imageSaturation, tweaks.imageBrightness), child: image),
          ),
        ),
        // Scrim so glass surfaces and text stay readable over any photo.
        ColoredBox(color: Colors.black.withAlpha((state.glassImageDim * 2.55).round())),
        // Colour blobs from the photo's palette drift over it: pulled by the pointer, wandering on their own when idle.
        // No RepaintBoundary: the blend mode has to blend with the photo below.
        if (state.glassAnimated)
          IgnorePointer(
            child: CustomPaint(
              size: Size.infinite,
              painter: _BlobPainter(
                _phase,
                _pointer,
                state.glassColors ?? TGlassTuning.defaultBlobColors,
                Colors.transparent,
                dark
                    ? state.glassImageBlobAlpha
                    : (state.glassImageBlobAlpha * TGlassTuning.imageBlobAlphaLight / TGlassTuning.imageBlobAlphaDark)
                        .round()
                        .clamp(0, 255),
                drawBase: false,
                radiusFactor: TGlassTuning.imageBlobRadius,
                blend: TGlassTuning.imageBlobBlend,
                pull: tweaks.pointerPull,
              ),
            ),
          ),
        widget.child,
      ]);
    }

    final raw = widget.colors ?? state.glassColors ?? TGlassTuning.defaultBlobColors;
    // Light mode: the palette wash (deep at the top, near white at the bottom) with the palette's blobs, lifted toward
    // white, drifting over it.
    final blobs = dark ? raw : [for (final c in raw) Color.lerp(c, Colors.white, 0.2)!];
    // Tinted from the palette's first (deepest) colour, not the accent, so the ground follows the chosen mix. Dark mode
    // washes from that colour at the top down to the dark surface, like the light layout background.
    final deep = raw.first;
    final base = dark ? Color.lerp(scheme.surface, deep, TGlassTuning.glassWashBottom)! : Colors.white;
    final wash = dark
        ? [
            Color.lerp(deep, Colors.black, TGlassTuning.glassWashTopDarken)!,
            Color.lerp(scheme.surface, deep, TGlassTuning.glassWashMid)!,
            base,
          ]
        : TGlassTuning.lightWashFor(raw);
    final stack = Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(
              painter: _BlobPainter(
                  _phase,
                  _pointer,
                  blobs,
                  base,
                  dark
                      ? state.glassBlobAlpha
                      : (state.glassBlobAlpha * TGlassTuning.lightWashBlobAlpha / TGlassTuning.blobAlphaDark).round().clamp(0, 255),
                  wash: wash,
                  washStops: dark ? TGlassTuning.glassWashStops : null,
                  washStopsPx: dark ? null : TGlassTuning.lightWashStopsPx,
                  pull: tweaks.pointerPull)),
        ),
        widget.child,
      ],
    );
    // Light: the deep top band carries light text (see [TOnWash], which stays off in dark mode). Wrapped in both
    // modes so a light/dark toggle keeps the tree shape.
    return TWashArea(child: stack);
  }
}

class _BlobPainter extends CustomPainter {
  final ValueNotifier<double> phase;
  final ValueNotifier<Offset> pointer;
  final List<Color> colors;
  final Color base;
  final int alpha;
  final bool drawBase;
  final double radiusFactor;
  final BlendMode blend;
  final double pull;

  /// Vertical gradient (top to bottom) drawn as the base instead of the flat [base].
  final List<Color>? wash;
  final List<double>? washStops;

  /// [washStops] in logical pixels from the top (converted to fractions of the painted height).
  final List<double>? washStopsPx;

  _BlobPainter(this.phase, this.pointer, this.colors, this.base, this.alpha,
      {this.drawBase = true,
      this.radiusFactor = 0.45,
      this.blend = BlendMode.srcOver,
      this.pull = 1,
      this.wash,
      this.washStops,
      this.washStopsPx})
      : super(repaint: Listenable.merge([phase, pointer]));

  @override
  void paint(Canvas canvas, Size size) {
    if (drawBase) {
      final rect = Offset.zero & size;
      final w = wash;
      final px = washStopsPx;
      final stops = px == null || size.height <= 0 ? washStops : [for (final p in px) (p / size.height).clamp(0.0, 1.0)];
      canvas.drawRect(
          rect,
          w == null
              ? (Paint()..color = base)
              : (Paint()
                ..shader =
                    LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: w, stops: stops).createShader(rect)));
    }
    final radius = size.longestSide * radiusFactor;
    final p = pointer.value - const Offset(0.5, 0.5);
    for (var i = 0; i < colors.length; i++) {
      // Each blob follows its own Lissajous path (advanced only by auto drift) and is pulled by the pointer by its
      // own signed amount, so blobs spread and swirl as the pointer moves.
      final a = phase.value * (1 + i % 2) + i * 1.7;
      final b = phase.value * (1 + (i + 1) % 2) + i * 2.3;
      final pull = (i.isEven ? 1 : -1) * (TGlassTuning.pointerPull + 0.15 * (i % 3)) * this.pull;
      final center = Offset(
        size.width * (0.5 + 0.4 * sin(a) + p.dx * pull),
        size.height * (0.5 + 0.4 * cos(b) + p.dy * pull),
      );
      final shader = RadialGradient(
        colors: [colors[i].withAlpha(alpha), colors[i].withAlpha(0)],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(
          center,
          radius,
          Paint()
            ..shader = shader
            ..blendMode = blend);
    }
  }

  @override
  bool shouldRepaint(_BlobPainter old) =>
      !listEquals(old.colors, colors) ||
      !listEquals(old.wash, wash) ||
      old.base != base ||
      old.alpha != alpha ||
      old.pull != pull ||
      old.radiusFactor != radiusFactor;
}

/// Edge-to-edge glass for bars (bottom bars, top bars): blurs the backdrop, fills translucently and draws a
/// light divider on one side instead of a full border.
class TGlassBar extends StatelessWidget {
  final TGlassStyle style;
  final Color color;
  final Widget child;

  /// Draw the divider on the top edge (bottom bars) rather than the bottom edge.
  final bool dividerOnTop;

  /// Dark mode: a light frosted wash instead of the (dark) [color], which would read as a dark slab over the backdrop.
  final bool frosted;

  const TGlassBar(
      {super.key, required this.style, required this.color, required this.child, this.dividerOnTop = true, this.frosted = false});

  /// [child] wrapped in a glass bar when glass is active, else [fallback] built around it.
  static Widget wrap(BuildContext context, {required Color color, required Widget child, bool dividerOnTop = true, bool frosted = false}) {
    final style = TGlassStyle.resolve(context);
    if (style == null) return child;
    return TGlassBar(style: style, color: color, dividerOnTop: dividerOnTop, frosted: frosted, child: child);
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.colors.isDarkMode;
    final edge = BorderSide(color: Colors.white.withAlpha(style.borderAlpha));
    return ClipRect(
      child: BackdropFilter(
        filter: style.backdropFilterFor(dark),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: frosted && dark ? Colors.white.withAlpha(22) : color.withAlpha(dark ? style.fillAlpha : style.lightFillAlpha),
            border: dividerOnTop ? Border(top: edge) : Border(bottom: edge),
          ),
          child: child,
        ),
      ),
    );
  }
}
