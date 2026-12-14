import 'dart:async';
import 'dart:ui' show SemanticsHitTestBehavior;
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter/services.dart';
import 'package:te_widgets/extensions/build_context_x.dart';
import 'package:te_widgets/widgets/surface/glass.dart';
import 'package:te_widgets/helpers/popup_position.dart';
import 'package:te_widgets/widgets/drag-move/drag_move.dart';
import 'package:te_widgets/widgets/icon/icon.dart';
import 'package:te_widgets/widgets/menu/menu_root_trigger.dart';
import 'package:hugeicons/hugeicons.dart';

/// Controller to programmatically show, hide, or toggle a [TPopover].
/// Sent by a [TButton] when it is pressed, however that happened: pointer, keyboard, or an accessibility (semantics) tap. A tap-mode [TPopover]
/// around the button opens or closes on it, so a popover trigger works for screen readers and keyboards too, not only for a pointer.
class TTriggerPressedNotification extends Notification {
  const TTriggerPressedNotification();
}

class TPopoverController extends ChangeNotifier {
  final OverlayPortalController _portalController = OverlayPortalController();

  /// Whether the popover overlay is currently showing.
  bool get isShowing => _portalController.isShowing;

  /// Shows the popover.
  void show() {
    if (!_portalController.isShowing) {
      _portalController.show();
      notifyListeners();
    }
  }

  /// Hides the popover.
  void hide() {
    if (_portalController.isShowing) {
      _portalController.hide();
      notifyListeners();
    }
  }

  /// Toggles visibility of the popover.
  void toggle() {
    if (_portalController.isShowing) {
      hide();
    } else {
      show();
    }
  }
}

/// A floating, anchored popup card attached to a target [child] trigger.
///
/// Supports customizable alignment relative to trigger, title bar with close button,
/// outside-tap dismissal, keyboard (Esc) handling, and custom content builders.
class TPopover extends StatefulWidget {
  /// The target trigger widget.
  final Widget child;

  /// Static widget content inside the popover card.
  final Widget? content;

  /// Dynamic builder providing the [close] callback.
  final Widget Function(BuildContext context, VoidCallback close)? builder;

  /// Optional header title text.
  final String? title;

  /// Optional custom title widget.
  final Widget? titleWidget;

  /// Whether to display a close button in the header.
  final bool showCloseButton;

  /// Alignment of the popover relative to its target trigger.
  final TPopupAlignment alignment;

  /// Trigger gesture mode (tap or hover).
  final TMenuTriggerMode triggerMode;

  /// Gap distance in pixels between the trigger and the popover.
  final double offset;

  /// Keep the popover open on a tap or click outside it. By default (false) any outside press closes it;
  /// the trigger itself still toggles it, and the close button, Esc or [controller] close it either way.
  final bool persistent;

  /// Optional fixed width for the popover card.
  final double? width;

  /// Minimum width constraint.
  final double minWidth;

  /// Maximum width constraint.
  final double maxWidth;

  /// Optional minimum height constraint.
  final double? minHeight;

  /// Optional maximum height constraint.
  final double? maxHeight;

  /// Inner padding of the popover card.
  final EdgeInsetsGeometry padding;

  /// Border radius of the popover card.
  final BorderRadiusGeometry? borderRadius;

  /// Background color override.
  final Color? backgroundColor;

  /// Border color override.
  final Color? borderColor;

  /// Glass fill alpha (0-255). Raise it (e.g. 215) when the popover opens over content the backdrop blur cannot reach,
  /// such as a web map (platform view), so the content stays readable.
  final int? glassAlpha;

  /// Elevation shadow depth.
  final double elevation;

  /// Optional controller to programmatically manage the popover.
  final TPopoverController? controller;

  /// Callback fired when popover opens.
  final VoidCallback? onOpen;

  /// Callback fired when popover closes.
  final VoidCallback? onClose;

  /// Whether the popover can be moved over the screen by dragging its header (shown with [title], [titleWidget] or [showCloseButton]).
  /// It reopens at its anchored position. Defaults to true.
  final bool draggable;

  const TPopover({
    super.key,
    required this.child,
    this.content,
    this.builder,
    this.title,
    this.titleWidget,
    this.showCloseButton = false,
    this.alignment = TPopupAlignment.bottomLeft,
    this.triggerMode = TMenuTriggerMode.tap,
    this.offset = 8.0,
    this.persistent = false,
    this.width,
    this.minWidth = 160.0,
    this.maxWidth = 360.0,
    this.minHeight,
    this.maxHeight,
    this.padding = const EdgeInsets.all(14.0),
    this.borderRadius,
    this.backgroundColor,
    this.borderColor,
    this.glassAlpha,
    this.elevation = 8.0,
    this.controller,
    this.onOpen,
    this.onClose,
    this.draggable = true,
  }) : assert(content != null || builder != null, 'Either content or builder must be provided to TPopover');

  @override
  State<TPopover> createState() => _TPopoverState();
}

class _TPopoverState extends State<TPopover> {
  late TPopoverController _controller;
  bool _internalController = false;
  Offset? _downPosition;
  Timer? _hoverTimer;
  bool _isHovered = false;

  /// Receives Escape for the open popover. One node for the state's lifetime: creating (and focusing) a new node on every build would steal
  /// focus from a field inside the popover whenever its owner rebuilds (e.g. live data under an open, searchable list).
  final FocusNode _keyFocus = FocusNode(debugLabel: 'TPopover');

  @override
  void initState() {
    super.initState();
    if (widget.controller != null) {
      _controller = widget.controller!;
    } else {
      _controller = TPopoverController();
      _internalController = true;
    }
  }

  @override
  void didUpdateWidget(TPopover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      if (_internalController) {
        _controller.dispose();
      }
      if (widget.controller != null) {
        _controller = widget.controller!;
        _internalController = false;
      } else {
        _controller = TPopoverController();
        _internalController = true;
      }
    }
  }

  @override
  void dispose() {
    _keyFocus.dispose();
    _hoverTimer?.cancel();
    if (_internalController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _show() {
    if (!_controller.isShowing) {
      _controller.show();
      widget.onOpen?.call();
    }
  }

  void _hide() {
    if (_controller.isShowing) {
      _controller.hide();
      widget.onClose?.call();
    }
  }

  /// Whether [global] falls on the trigger, whose own tap toggles the popover.
  bool _isOnTrigger(Offset global) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return false;
    return (box.localToGlobal(Offset.zero) & box.size).contains(global);
  }

  void _toggle() {
    if (_controller.isShowing) {
      _hide();
    } else {
      _show();
    }
  }

  /// A pointer tap on the trigger, toggled after the event has been dispatched: a [TButton] trigger reports the same tap synchronously while it
  /// is dispatched ([TTriggerPressedNotification]), and then it is that report which toggles, once. Nor does it toggle when something else
  /// (the barrier, a close button) already opened or closed the popover during the same tap.
  bool _pointerTapPending = false;

  void _onPointerTap() {
    _pointerTapPending = true;
    final wasShowing = _controller.isShowing;
    scheduleMicrotask(() {
      if (!mounted || !_pointerTapPending) return;
      _pointerTapPending = false;
      if (_controller.isShowing == wasShowing) _toggle();
    });
  }

  bool _onTriggerPressed(TTriggerPressedNotification _) {
    if (widget.triggerMode != TMenuTriggerMode.tap) return false;
    _pointerTapPending = false;
    _toggle();
    return true;
  }

  void _onEnter() {
    if (widget.triggerMode == TMenuTriggerMode.hover) {
      _isHovered = true;
      _hoverTimer?.cancel();
      _hoverTimer = Timer(const Duration(milliseconds: 150), () {
        if (mounted && _isHovered) {
          _show();
        }
      });
    }
  }

  void _onExit() {
    if (widget.triggerMode == TMenuTriggerMode.hover) {
      _isHovered = false;
      _hoverTimer?.cancel();
      _hoverTimer = Timer(const Duration(milliseconds: 200), () {
        if (mounted && !_isHovered) {
          _hide();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final effectiveBg = widget.backgroundColor ?? (isDark ? colors.surfaceContainerHigh : colors.surface);
    final effectiveBorder = widget.borderColor ?? colors.outlineVariant.withValues(alpha: 0.7);
    final effectiveRadius = widget.borderRadius ?? BorderRadius.circular(10.0);

    return OverlayPortal.overlayChildLayoutBuilder(
      controller: _controller._portalController,
      overlayChildBuilder: (context, layoutInfo) {
        final double minW = widget.width ?? widget.minWidth;
        final double maxW = widget.width ?? widget.maxWidth;

        final constraints = TPopupConstraints.calculate(
          context,
          targetSize: layoutInfo.childSize,
          transform: layoutInfo.childPaintTransform,
          inputConstraints: BoxConstraints(
            minWidth: minW,
            maxWidth: maxW,
            minHeight: widget.minHeight ?? 0,
            maxHeight: widget.maxHeight ?? double.infinity,
          ),
          popupAlignment: widget.alignment,
        );

        return Stack(
          children: [
            // Barrier dismiss layer
            if (!widget.persistent)
              Positioned.fill(
                // A raw pointer-down listener, not a GestureDetector: a tap recognizer loses the gesture arena to whatever
                // is beneath (a scrollable, a button), so outside touches often failed to close. The card above stops the
                // hit test before this layer, so presses inside it never reach here. No semantics node: on the web a
                // click is delivered to the tappable node under it, so a node here would take clicks meant for the page.
                child: Listener(
                  behavior: HitTestBehavior.translucent,
                  onPointerDown: (event) {
                    if (!_isOnTrigger(event.position)) _hide();
                  },
                ),
              ),

            // Popover card positioned relative to target
            CustomSingleChildLayout(
              delegate: PopupPositionDelegate(
                constraints: constraints,
                alignment: widget.alignment,
                offset: widget.offset,
              ),
              child: TDragMove(
                enabled: widget.draggable,
                // Opaque to pointer events in the semantics tree, as Material's dialogs are: on the web (semantics on) a click on a part of the
                // card without a node of its own would otherwise go to a button of the page beneath, as that node's tap.
                child: Semantics(
                  container: true,
                  hitTestBehavior: SemanticsHitTestBehavior.opaque,
                  child: MouseRegion(
                    onEnter: (_) {
                      if (widget.triggerMode == TMenuTriggerMode.hover) {
                        _isHovered = true;
                        _hoverTimer?.cancel();
                      }
                    },
                    onExit: (_) {
                      if (widget.triggerMode == TMenuTriggerMode.hover) {
                        _onExit();
                      }
                    },
                    // autofocus applies once, when the popover opens; key events from a focused field inside bubble up to here.
                    child: Focus(
                      focusNode: _keyFocus,
                      autofocus: true,
                      onKeyEvent: (node, event) {
                        if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.escape) {
                          _hide();
                          return KeyEventResult.handled;
                        }
                        return KeyEventResult.ignored;
                      },
                      child: Material(
                        type: MaterialType.transparency,
                        child: TGlassSurface.wrap(
                          context,
                          radius: effectiveRadius.resolve(Directionality.of(context)),
                          color: effectiveBg,
                          alpha: widget.glassAlpha,
                          child: Container(
                            constraints: constraints.contentBox,
                            decoration: BoxDecoration(
                              color: TGlassStyle.resolve(context) != null ? null : effectiveBg,
                              borderRadius: effectiveRadius,
                              border: TGlassStyle.resolve(context) != null ? null : Border.all(color: effectiveBorder),
                              // Glass: no drop shadow. Under a translucent pane it shows through as a dark inner haze; the
                              // glass edge and sheen already lift the popover off the page.
                              boxShadow: TGlassStyle.resolve(context) != null
                                  ? null
                                  : [
                                      BoxShadow(
                                        color: colors.shadow.withValues(alpha: isDark ? 0.35 : 0.12),
                                        blurRadius: widget.elevation * 2,
                                        offset: Offset(0, widget.elevation / 2),
                                      ),
                                    ],
                            ),
                            child: ClipRRect(
                              borderRadius: effectiveRadius,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Optional Header
                                  if (widget.title != null || widget.titleWidget != null || widget.showCloseButton) ...[
                                    TDragMoveHandle(
                                      child: Padding(
                                        padding: const EdgeInsets.fromLTRB(14, 10, 10, 8),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: widget.titleWidget ??
                                                  Text(
                                                    widget.title ?? '',
                                                    style: TextStyle(
                                                      fontWeight: FontWeight.w600,
                                                      fontSize: 13,
                                                      color: colors.onSurface,
                                                    ),
                                                  ),
                                            ),
                                            if (widget.showCloseButton)
                                              InkWell(
                                                onTap: _hide,
                                                borderRadius: BorderRadius.circular(4),
                                                child: Padding(
                                                  padding: const EdgeInsets.all(4.0),
                                                  child:
                                                      TIcon.raw(HugeIcons.strokeRoundedCancel01, size: 16, color: colors.onSurfaceVariant),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    Divider(height: 1, color: colors.outlineVariant.withValues(alpha: 0.5)),
                                  ],

                                  // Content Body
                                  Padding(
                                    padding: widget.padding,
                                    child: widget.builder != null ? widget.builder!(context, _hide) : widget.content!,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
      child: MouseRegion(
        onEnter: (_) => _onEnter(),
        onExit: (_) => _onExit(),
        // A raw pointer listener (not a GestureDetector) so the trigger still fires when the
        // child is an enabled button whose own tap recognizer would win the gesture arena.
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (e) => _downPosition = e.position,
          onPointerUp: (e) {
            final down = _downPosition;
            _downPosition = null;
            if (widget.triggerMode == TMenuTriggerMode.tap && down != null && (e.position - down).distance < kTouchSlop) {
              _onPointerTap();
            }
          },
          child: NotificationListener<TTriggerPressedNotification>(onNotification: _onTriggerPressed, child: widget.child),
        ),
      ),
    );
  }
}
