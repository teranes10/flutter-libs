import 'package:flutter/material.dart';
import 'package:te_widgets/te_widgets.dart';

/// Service for showing modal dialogs.
///
/// `TModalService` provides a simplified API for displaying [TModal] dialogs.
class TModalService {
  /// Shows a modal dialog.
  ///
  /// - [builder]: Function to build the content of the modal.
  /// - [header]: Optional custom header builder.
  /// - [footer]: Optional custom footer builder.
  /// - [persistent]: Whether the modal can be dismissed by tapping outside.
  /// - [width]: The width of the modal (default 500).
  /// - [title]: The title text for the default header.
  /// - [showCloseButton]: Whether to show a close button.
  /// - [hostsPlatformView]: The modal shows a platform view (a Google map, a video, an iframe). On the web, Flutter's dialog route covers
  ///   the whole screen with a semantics node that takes every pointer event when semantics are on, so the platform view would never get a
  ///   click, drag or wheel. This opens the same-looking dialog without it.
  /// - [overPlatformView]: The modal opens OVER a platform view (a web map) the glass blur cannot reach: see [TModal.overPlatformView].
  /// - [draggable]: The modal can be moved by dragging its header: see [TModal.draggable].
  static Future<T?> show<T>(
    BuildContext context,
    TModalWidgetBuilder<T> builder, {
    bool persistent = false,
    double? width,
    double? minWidth,
    double? minHeight,
    bool fullscreen = false,
    double gap = 50,
    String? title,
    bool? showCloseButton,
    List<Widget>? actions,
    Widget Function(BuildContext context, Widget child)? layoutBuilder,
    bool hostsPlatformView = false,
    bool overPlatformView = false,
    bool draggable = true,
  }) {
    // Glass + light: a faint cool tint; the default black54 greys the page, a white veil makes the modal vanish.
    final barrierColor = TGlassStyle.resolve(context) != null && !context.colors.isDarkMode ? context.colors.primary.withAlpha(38) : null;
    Widget build(BuildContext dialogContext) {
      final mContext = TModalContext<T>(dialogContext);

      return TModal(
        builder.call(mContext),
        persistent: persistent,
        width: width,
        fullscreen: fullscreen,
        gap: gap,
        title: title,
        showCloseButton: showCloseButton,
        actions: actions,
        layoutBuilder: layoutBuilder,
        overPlatformView: overPlatformView,
        draggable: draggable,
        onClose: () {
          Navigator.of(dialogContext).pop();
        },
      );
    }

    if (hostsPlatformView) return _showWithoutSemanticsBarrier<T>(context, build, persistent: persistent, barrierColor: barrierColor);
    return showDialog<T>(context: context, barrierDismissible: persistent, barrierColor: barrierColor, builder: build);
  }

  /// [showDialog] as it looks (root navigator, captured themes, safe area, 150 ms ease-out fade, black54 barrier) without the opaque semantics
  /// node its [DialogRoute] wraps around the page.
  static Future<T?> _showWithoutSemanticsBarrier<T>(
    BuildContext context,
    WidgetBuilder builder, {
    required bool persistent,
    Color? barrierColor,
  }) {
    final navigator = Navigator.of(context, rootNavigator: true);
    final themes = InheritedTheme.capture(from: context, to: navigator.context);
    return navigator.push<T>(
      RawDialogRoute<T>(
        barrierDismissible: persistent,
        barrierColor: barrierColor ?? Colors.black54,
        barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
        transitionDuration: const Duration(milliseconds: 150),
        pageBuilder: (context, animation, secondary) => themes.wrap(SafeArea(child: Builder(builder: builder))),
        transitionBuilder: (context, animation, secondary, child) =>
            FadeTransition(opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut), child: child),
      ),
    );
  }

  /// Shows an adaptive modal dialog.
  ///
  /// On desktop, this displays a regular modal using [show].
  /// On mobile, it pushes a new page using [TPageWrapper].
  static Future<T?> showAdaptive<T>(
    BuildContext context,
    TModalWidgetBuilder<T> builder, {
    String? title,
    String? subTitle,
    String? imageUrl,
    String? description,
    bool persistent = false,
    double? width,
    bool? showCloseButton,
    List<Widget>? actions,
    Widget Function(BuildContext context, Widget child)? layoutBuilder,
    bool hostsPlatformView = false,
    bool overPlatformView = false,
    bool draggable = true,
  }) {
    final layout = layoutBuilder ??
        (ctx, child) => defaultAdaptiveLayoutBuilder(
              ctx,
              child,
              title: title,
              subTitle: subTitle,
              imageUrl: imageUrl,
              description: description,
              actions: actions,
              onBackPressed: () => Navigator.of(ctx).pop(),
            );

    // Mobile: always push a full page.
    if (!context.isDesktop) {
      return Navigator.of(context).push<T>(
        MaterialPageRoute(
          builder: (mContext) {
            final modalCtx = TModalContext<T>(mContext);
            return Scaffold(
              body: layout(mContext, builder(modalCtx)),
            );
          },
        ),
      );
    }

    return show<T>(
      context,
      builder,
      persistent: persistent,
      width: width,
      title: title,
      showCloseButton: showCloseButton,
      actions: actions,
      layoutBuilder: layout,
      hostsPlatformView: hostsPlatformView,
      overPlatformView: overPlatformView,
      draggable: draggable,
    );
  }

  /// Default layout builder for [showAdaptive] mobile (page push) mode.
  static Widget defaultAdaptiveLayoutBuilder(
    BuildContext context,
    Widget child, {
    String? title,
    String? subTitle,
    String? imageUrl,
    String? description,
    List<Widget>? actions,
    VoidCallback? onBackPressed,
  }) {
    return TPageWrapper(
      title: title,
      subTitle: subTitle,
      imageUrl: imageUrl,
      description: description,
      actions: actions,
      onBackPressed: onBackPressed,
      shrinkWrap: true,
      child: child,
    );
  }
}
