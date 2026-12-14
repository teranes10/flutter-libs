import 'package:flutter/material.dart';

/// Lets a floating card (a [TModal], a [TPopover]) be moved over the screen by dragging its header.
///
/// Wrap the card in a [TDragMove] and its header in a [TDragMoveHandle]: a drag on the handle moves the whole card, and the card never leaves the
/// screen. Every opening starts back at the card's own position, since the offset lives in this widget's state.
class TDragMove extends StatefulWidget {
  /// The card to move.
  final Widget child;

  /// Whether the card can be moved. When false, a [TDragMoveHandle] inside does nothing.
  final bool enabled;

  const TDragMove({super.key, required this.child, this.enabled = true});

  @override
  State<TDragMove> createState() => _TDragMoveState();
}

class _TDragMoveState extends State<TDragMove> {
  final GlobalKey _cardKey = GlobalKey();
  Offset _offset = Offset.zero;

  /// Moves the card by [delta], short of any screen edge it would cross. A card already partly off screen (opened near an edge) may still move
  /// anywhere that brings it no further out.
  void _moveBy(Offset delta) {
    final box = _cardKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final card = box.localToGlobal(Offset.zero) & box.size;
    final screen = MediaQuery.sizeOf(context);

    double clamp(double start, double d, double extent, double room) {
      final lo = start < 0 ? start : 0.0;
      final hi = start > room - extent ? start : room - extent;
      return (start + d).clamp(lo, hi < lo ? lo : hi) - start;
    }

    final moved = Offset(
      clamp(card.left, delta.dx, card.width, screen.width),
      clamp(card.top, delta.dy, card.height, screen.height),
    );
    if (moved != Offset.zero) setState(() => _offset += moved);
  }

  @override
  Widget build(BuildContext context) {
    return _TDragMoveScope(
      onMove: widget.enabled ? _moveBy : null,
      child: Transform.translate(
        offset: widget.enabled ? _offset : Offset.zero,
        child: KeyedSubtree(key: _cardKey, child: widget.child),
      ),
    );
  }
}

class _TDragMoveScope extends InheritedWidget {
  final ValueChanged<Offset>? onMove;

  const _TDragMoveScope({required this.onMove, required super.child});

  @override
  bool updateShouldNotify(_TDragMoveScope oldWidget) => (onMove == null) != (oldWidget.onMove == null);
}

/// The part of a card (its header) that moves the enclosing [TDragMove] when dragged. Outside a [TDragMove], or with it disabled, it is
/// just [child], so a header can always be wrapped (a [TPageWrapper] shown as a page has nothing to move).
///
/// Taps still reach buttons inside the handle (a close button): only a drag past the touch slop moves the card.
class TDragMoveHandle extends StatelessWidget {
  final Widget child;

  const TDragMoveHandle({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final onMove = context.dependOnInheritedWidgetOfExactType<_TDragMoveScope>()?.onMove;
    if (onMove == null) return child;
    return MouseRegion(
      cursor: SystemMouseCursors.move,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // No semantics node: on the web a tappable node over the header would take clicks meant for its buttons.
        excludeFromSemantics: true,
        onPanUpdate: (details) => onMove(details.delta),
        child: child,
      ),
    );
  }
}
