import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:te_widgets/te_widgets.dart';

/// Marks a light wash background (the light layout ground, or light glass) whose top [TGlassTuning.lightWashBandPx]
/// logical pixels are the deep band. [TOnWash] widgets inside it switch to light text while they sit on that band.
class TWashArea extends StatefulWidget {
  final Widget child;
  const TWashArea({super.key, required this.child});

  @override
  State<TWashArea> createState() => _TWashAreaState();
}

class _TWashAreaState extends State<TWashArea> {
  final _anchor = GlobalKey();

  @override
  Widget build(BuildContext context) => _WashScope(anchor: _anchor, child: KeyedSubtree(key: _anchor, child: widget.child));
}

class _WashScope extends InheritedWidget {
  final GlobalKey anchor;
  const _WashScope({required this.anchor, required super.child});

  @override
  bool updateShouldNotify(_WashScope old) => old.anchor != anchor;
}

/// Light text, icons and outlines for content laid straight on the deep top band of a [TWashArea] (top bar, page
/// title row), like white text on a dark header. Anywhere else (lower on the page, inside dialogs, dark mode) it
/// leaves [child] as it is. The check runs after layout, so the switch follows the widget's real position.
class TOnWash extends StatefulWidget {
  final Widget child;
  const TOnWash({super.key, required this.child});

  /// Whether [context] is inside an active [TOnWash] (buttons use it to turn their outline variants into light panes).
  static bool isActive(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_OnWashMarker>()?.active ?? false;

  /// The colour scheme used on the band: white text and icons, a pale accent, translucent white outlines.
  static ColorScheme scheme(ColorScheme c) {
    const w = Colors.white;
    return c.copyWith(
      // Accent-coloured text and icons (active breadcrumb, toggles) would vanish on the teal: a pale tint of it instead.
      primary: Color.lerp(c.primary, w, 0.7),
      onSurface: w,
      onSurfaceVariant: w.withAlpha(215),
      outline: w.withAlpha(160),
      outlineVariant: w.withAlpha(90),
    );
  }

  @override
  State<TOnWash> createState() => _TOnWashState();
}

class _TOnWashState extends State<TOnWash> {
  bool _on = false;
  bool _scheduled = false;

  void _measure() {
    _scheduled = false;
    if (!mounted) return;
    final scope = context.getInheritedWidgetOfExactType<_WashScope>();
    final anchor = scope?.anchor.currentContext?.findRenderObject();
    final box = context.findRenderObject();
    var on = false;
    if (anchor is RenderBox && box is RenderBox && box.attached && box.hasSize && anchor.attached) {
      final top = box.localToGlobal(Offset.zero, ancestor: anchor).dy;
      on = top + box.size.height / 2 < TGlassTuning.lightWashBandPx;
    }
    if (on != _on) setState(() => _on = on);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final inWash = theme.brightness == Brightness.light && context.dependOnInheritedWidgetOfExactType<_WashScope>() != null;
    if (inWash && !_scheduled) {
      _scheduled = true;
      SchedulerBinding.instance.addPostFrameCallback((_) => _measure());
    }
    final on = inWash && _on;
    // Same tree shape either way, so the child keeps its state when the band switch flips.
    return Theme(
      data: on ? theme.copyWith(colorScheme: TOnWash.scheme(theme.colorScheme)) : theme,
      child: _OnWashMarker(active: on, child: widget.child),
    );
  }
}

class _OnWashMarker extends InheritedWidget {
  final bool active;
  const _OnWashMarker({required this.active, required super.child});

  @override
  bool updateShouldNotify(_OnWashMarker old) => old.active != active;
}
