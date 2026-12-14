import 'package:flutter/material.dart';
import 'package:te_widgets/te_widgets.dart';

/// A customizable modal dialog component.
///
/// `TModal` provides a centered modal overlay with:
/// - Optional header and footer
/// - Scrollable content area
/// - Persistent or dismissible modes
/// - Custom width and sizing
/// - Close button support
///
/// ## Basic Usage
///
/// ```dart
/// showDialog(
///   context: context,
///   builder: (context) => TModal(
///     Text('Modal content goes here'),
///     title: 'Modal Title',
///     showCloseButton: true,
///     onClose: () => Navigator.pop(context),
///   ),
/// );
/// ```
///
/// ## With Custom Header and Footer
///
/// ```dart
/// showDialog(
///   context: context,
///   builder: (context) => TModal(
///     YourContentWidget(),
///     header: CustomHeaderWidget(),
///     footer: Row(
///       children: [
///         TButton(text: 'Cancel', onTap: () => Navigator.pop(context)),
///         TButton(text: 'Save', onTap: () => save()),
///       ],
///     ),
///   ),
/// );
/// ```
///
/// ## Persistent Modal
///
/// ```dart
/// TModal(
///   YourContent(),
///   persistent: true,  // Cannot be dismissed by tapping outside
///   title: 'Important',
///   showCloseButton: true,
/// )
/// ```
///
/// See also:
/// - [TAlert] for simple alert dialogs
class TModal extends StatelessWidget {
  /// Whether the modal is persistent (cannot be dismissed by tapping outside).
  ///
  /// Defaults to false.
  final bool persistent;

  /// The width of the modal.
  ///
  /// Defaults to 500.
  final double? width;

  /// The content widget to display in the modal.
  final Widget child;

  /// The title text for the default header.
  final String? title;

  /// Whether to show the close button in the default header.
  final bool? showCloseButton;

  /// Callback fired when the modal is closed.
  final VoidCallback? onClose;

  /// Gap/margin around the modal.
  ///
  /// Defaults to 15.
  final double gap;

  final double minWidth;
  final double minHeight;
  final bool fullscreen;

  /// Optional actions to display in the header before the close button.
  final List<Widget>? actions;

  final Function(BuildContext context, Widget child)? layoutBuilder;

  /// The modal opens over a platform view (a web map, a video) that the glass blur cannot reach, so a see-through glass card would show it
  /// unblurred behind the text. The card then gets the dense overlay fill with the layout's own background painted inside ([TGlassBackdrop]),
  /// like popovers and menus over a map. No effect without glass.
  final bool overPlatformView;

  /// Whether the modal can be moved over the screen by dragging its header (the default header, or a [TPageWrapper] header from
  /// [layoutBuilder]). Never on mobile or [fullscreen]. Defaults to true.
  final bool draggable;

  /// Creates a modal dialog.
  const TModal(
    this.child, {
    super.key,
    this.persistent = false,
    this.width,
    this.title,
    this.showCloseButton,
    this.onClose,
    this.gap = 50.0,
    this.minWidth = 150.0,
    this.minHeight = 100.0,
    this.fullscreen = false,
    this.actions,
    this.layoutBuilder,
    this.overPlatformView = false,
    this.draggable = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final screenSize = MediaQuery.of(context).size;

    final mMaxWidth = screenSize.width - gap;
    final mMaxHeight = screenSize.height - gap;

    final mWidth = (fullscreen ? screenSize.width : (width ?? 650.0)).clamp(minWidth, mMaxWidth);
    final mHeight = fullscreen ? screenSize.height.clamp(minHeight, mMaxHeight) : null;

    final mConstraints = BoxConstraints(
      minWidth: minWidth,
      minHeight: minHeight,
      maxWidth: mMaxWidth,
      maxHeight: mMaxHeight,
    );

    final mBorderRadius = BorderRadius.circular(12);

    const preferredTopRatio = 0.165;

    // Neither tap catcher is exposed to semantics: a tappable semantics node gets `pointer-events: all` on the web, and these span the whole
    // screen and the whole card, so they would swallow every pointer event over platform views inside the modal (a Google map, a video).
    // Screen readers close the modal with its close button.
    return GestureDetector(
      excludeFromSemantics: true,
      onTap: () {
        if (!persistent) {
          onClose?.call();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: CustomSingleChildLayout(
          delegate: _ModalPositionDelegate(preferredTopRatio: preferredTopRatio),
          child: TDragMove(
            enabled: draggable && !fullscreen && !context.isMobile,
            child: GestureDetector(
              excludeFromSemantics: true,
              onTap: () {}, // Prevent tap propagation
              child: TGlassSurface.wrap(
                context,
                radius: mBorderRadius,
                color: overPlatformView ? TGlassSurface.overlayTint(context) : colors.surface,
                // Modals sit over a busy page, so they are more opaque than inline panels.
                alpha: overPlatformView ? TGlassTuning.overlayFillAlpha : (colors.isDarkMode ? null : 200),
                child: Material(
                  color: TGlassStyle.resolve(context) != null ? Colors.transparent : colors.surface,
                  borderRadius: mBorderRadius,
                  clipBehavior: Clip.antiAlias,
                  child: Container(
                    width: mWidth,
                    height: mHeight,
                    constraints: mConstraints,
                    foregroundDecoration: TGlassStyle.resolve(context) == null || colors.isDarkMode
                        ? null
                        : BoxDecoration(borderRadius: mBorderRadius, border: Border.all(color: colors.outline.withAlpha(70))),
                    child: _backed(context, mBorderRadius, layoutBuilder?.call(context, child) ?? _layout(context, colors, child)),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _backed(BuildContext context, BorderRadius radius, Widget content) =>
      overPlatformView ? TGlassBackdrop(borderRadius: radius, child: content) : content;

  Widget _layout(BuildContext context, ColorScheme colors, Widget child) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if ((title != null || showCloseButton == true || actions != null)) _buildHeader(context, colors),

        // Scrollable content area
        Flexible(
          child: SingleChildScrollView(child: child),
        ),
      ],
    );
  }

  Widget _buildHeader(BuildContext context, ColorScheme colors) {
    final isMobile = context.isMobile;
    final padding = isMobile
        ? const EdgeInsets.only(left: 10, right: 10, top: 15, bottom: 10)
        : const EdgeInsets.only(left: 25, right: 15, top: 15, bottom: 5);

    return TDragMoveHandle(
      child: Container(
        padding: padding,
        child: Row(
          mainAxisAlignment: isMobile ? MainAxisAlignment.start : MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          spacing: 6,
          children: [
            if (showCloseButton == true && isMobile)
              TIcon(
                  icon: HugeIcons.strokeRoundedArrowLeft01,
                  size: 21,
                  padding: EdgeInsets.fromLTRB(3, 3, 3, 1.2),
                  onTap: () => onClose?.call()),
            Expanded(
              child: title != null
                  ? Text(title ?? '',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w300,
                        color: colors.onSurface,
                        overflow: TextOverflow.ellipsis,
                      ))
                  : SizedBox.shrink(),
            ),
            if (actions != null) ...actions!,
            if (showCloseButton == true && !isMobile) TIcon.close(size: 20, onTap: () => onClose?.call()),
          ],
        ),
      ),
    );
  }
}

/// Positions a modal dialog at [preferredTopRatio] from the top of the screen
/// (e.g. 0.22 = 22% from top) for a natural upper-area feel on small dialogs.
///
/// Automatically clamps the position so the dialog never goes off-screen:
/// - Small dialogs → appear at [preferredTopRatio] from top.
/// - Large dialogs → top position shrinks toward 0 so they always fit.
/// - Dialog is always horizontally centered.
class _ModalPositionDelegate extends SingleChildLayoutDelegate {
  final double preferredTopRatio;

  const _ModalPositionDelegate({this.preferredTopRatio = 0.22});

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    // Pass through constraints unchanged — the dialog sizes itself.
    return constraints;
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    // Center horizontally.
    final x = (size.width - childSize.width) / 2;
    final maxTop = (size.height - childSize.height).clamp(0.0, double.infinity);
    final y = (size.height * preferredTopRatio).clamp(0.0, maxTop / 2);

    return Offset(x, y);
  }

  @override
  bool shouldRelayout(_ModalPositionDelegate old) => old.preferredTopRatio != preferredTopRatio;
}
