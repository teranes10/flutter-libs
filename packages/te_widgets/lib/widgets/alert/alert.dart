import 'package:flutter/material.dart';
import 'package:te_widgets/te_widgets.dart';

/// A button configuration for alert dialogs.
///
/// Used to define action buttons in [TAlert] dialogs.
class AlertButton {
  /// The text to display on the button.
  final String? text;

  /// The icon to display on the button.
  final dynamic icon;

  /// Callback fired when the button is clicked.
  final VoidCallback? onClick;

  /// Creates an alert button configuration.
  AlertButton({this.text, this.icon, this.onClick});
}

/// A customizable alert dialog with title, content, and action buttons.
///
/// `TAlert` provides a Material Design alert dialog with:
/// - Optional title and icon
/// - Flexible content (String or Widget)
/// - Close and confirm action buttons
/// - Custom theming and colors
///
/// ## Basic Usage
///
/// ```dart
/// showDialog(
///   context: context,
///   builder: (context) => TAlert(
///     title: 'Confirm Action',
///     text: 'Are you sure you want to proceed?',
///     icon: HugeIcons.strokeRoundedAlert02,
///     color: AppColors.warning,
///     closeButton: AlertButton(
///       text: 'Cancel',
///       onClick: () => Navigator.pop(context),
///     ),
///     confirmButton: AlertButton(
///       text: 'Confirm',
///       onClick: () {
///         // Perform action
///         Navigator.pop(context);
///       },
///     ),
///   ),
/// );
/// ```
///
/// ## Simple Alert
///
/// ```dart
/// showDialog(
///   context: context,
///   builder: (context) => TAlert(
///     title: 'Success',
///     text: 'Operation completed successfully!',
///     icon: HugeIcons.strokeRoundedCheckmarkCircle01,
///     color: AppColors.success,
///     closeButton: AlertButton(
///       text: 'OK',
///       onClick: () => Navigator.pop(context),
///     ),
///   ),
/// );
/// ```
///
/// See also:
/// - [AlertButton] for button configuration
/// - [TAlertTheme] for customizing appearance
class TAlert extends StatelessWidget {
  /// The content text or widget to display.
  ///
  /// Can be either a String or a Widget.
  final dynamic text;

  /// The title of the alert dialog.
  final String? title;

  /// The icon to display at the top of the dialog.
  final dynamic icon;

  /// The primary color for the alert and confirm button.
  final Color? color;

  /// Configuration for the close/cancel button.
  final AlertButton? closeButton;

  /// Configuration for the confirm/action button.
  final AlertButton? confirmButton;

  /// Custom theme for the alert dialog.
  final TAlertTheme? theme;

  /// Whether to show a progress indicator instead of an icon.
  final bool progress;

  /// Optional stream to update the progress text dynamically.
  final Stream<String>? progressStream;

  /// Creates an alert dialog.
  const TAlert({
    super.key,
    this.title,
    this.text,
    this.icon,
    this.closeButton,
    this.confirmButton,
    this.color,
    this.theme,
    this.progress = false,
    this.progressStream,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final wTheme = theme ?? context.theme.alertTheme;

    final glass = TGlassStyle.resolve(context) != null;

    final iconWidget = icon != null ? TIcon.raw(icon, size: wTheme.iconSize!, color: color) : null;
    final content = text is String
        ? (progress
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(color: color, strokeWidth: 2.5),
                  ),
                  SizedBox(width: 16),
                  Flexible(
                    child: progressStream != null
                        ? StreamBuilder<String>(
                            stream: progressStream,
                            initialData: text,
                            builder: (context, snapshot) {
                              return Text(
                                snapshot.data ?? text,
                                textAlign: wTheme.contentTextAlign,
                                style: wTheme.contentStyle,
                              );
                            },
                          )
                        : Text(text, textAlign: wTheme.contentTextAlign, style: wTheme.contentStyle),
                  ),
                ],
              )
            : Text(text, textAlign: wTheme.contentTextAlign, style: wTheme.contentStyle))
        : (text is Widget ? text : null);
    final actions = <Widget>[
      if (closeButton != null)
        TButton(
          size: TButtonSize.md.copyWith(minW: wTheme.closeButtonWidth),
          type: wTheme.closeButtonType,
          color: confirmButton != null ? wTheme.closeButtonColor : color,
          icon: closeButton!.icon,
          text: closeButton!.text,
          onPressed: (_) => closeButton!.onClick?.call(),
        ),
      if (confirmButton != null)
        TButton(
          size: TButtonSize.md.copyWith(minW: wTheme.confirmButtonWidth),
          type: wTheme.confirmButtonType,
          color: color,
          icon: confirmButton!.icon,
          text: confirmButton!.text,
          onPressed: (_) => confirmButton!.onClick?.call(),
        ),
    ];

    // A Dialog laid out by hand, not an AlertDialog: AlertDialog wraps its body in IntrinsicWidth, which measures the content's intrinsic
    // size, and content holding a LayoutBuilder (a grid, a key-value section, an aligned row) cannot answer that and throws. The hosting
    // TModal already gives the alert its width, so the content just fills it. Paddings follow Material 3's AlertDialog.
    return Dialog(
      // The hosting TModal already paints the glass surface; in glass mode the dialog must be transparent and flat,
      // otherwise it renders as a second opaque box inside the glass frame.
      backgroundColor: glass ? Colors.transparent : colors.surface,
      surfaceTintColor: glass ? Colors.transparent : null,
      elevation: glass ? 0 : null,
      shadowColor: glass ? Colors.transparent : null,
      insetPadding: glass ? EdgeInsets.zero : wTheme.insetPadding,
      child: Semantics(
        scopesRoute: true,
        explicitChildNodes: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (iconWidget != null)
              Padding(
                padding: EdgeInsets.fromLTRB(24, 24, 24, title != null || content != null ? 16 : 24),
                child: Center(child: iconWidget),
              ),
            if (title != null)
              Padding(
                padding: EdgeInsets.fromLTRB(24, iconWidget == null ? 24 : 0, 24, content == null ? 20 : 0),
                child: Semantics(
                  container: true,
                  namesRoute: true,
                  child: Text(title!, style: wTheme.titleStyle, textAlign: iconWidget != null ? TextAlign.center : TextAlign.start),
                ),
              ),
            if (content != null)
              Flexible(
                child: Padding(
                  padding: wTheme.contentPadding ?? const EdgeInsets.fromLTRB(24, 16, 24, 24),
                  child: content,
                ),
              ),
            if (actions.isNotEmpty)
              Padding(
                padding: wTheme.actionsPadding ?? const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: OverflowBar(
                  alignment: wTheme.actionsAlignment,
                  spacing: 8,
                  overflowAlignment: OverflowBarAlignment.end,
                  children: actions,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
