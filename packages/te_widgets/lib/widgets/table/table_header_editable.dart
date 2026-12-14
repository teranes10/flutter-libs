part of 'table_header.dart';

// Editable-cell builders for [TTableHeader.editable], [TTableHeader.textField] and [TTableHeader.numberField].

Widget Function(BuildContext, TListItem<T, K>, int) _editableCellBuilder<T, K>({
  required String text,
  required Object? Function(T) get,
  required Widget Function(BuildContext ctx, T data) builder,
  required Widget Function(BuildContext ctx, T data)? displayBuilder,
  required String? Function(T data)? error,
  required String? placeholder,
}) =>
    (ctx, item, index) {
      final cellScope = TTableCellScope.maybeScopeOf(ctx);
      final activeCursor = cellScope?.activeCellNotifier ?? TTableCellScope.maybeOf(ctx);
      final data = item.data;
      final cellKey = "${item.key}_$text";
      final colors = ctx.colors;
      final cellError = error?.call(data) ?? cellScope?.getError(data, text, cellKey);
      final hasError = cellError != null && cellError.isNotEmpty;
      final textStyle = TTableScope.maybeOf(ctx)?.contentTextStyle ?? ctx.theme.tableTheme.rowCardTheme.contentTextStyle;
      Widget buildDisplay() {
        if (displayBuilder != null) {
          return displayBuilder(ctx, data);
        }

        final rawVal = get(data);
        final displayStr = rawVal?.toString() ?? '';
        final isEmpty = displayStr.trim().isEmpty;

        if (hasError) {
          return TTooltip(
            message: cellError,
            waitDuration: const Duration(milliseconds: 200),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    isEmpty ? (placeholder ?? '—') : displayStr,
                    style: textStyle?.copyWith(
                          color: colors.error,
                          fontWeight: FontWeight.w600,
                        ) ??
                        TextStyle(
                          color: colors.error,
                          fontWeight: FontWeight.w600,
                        ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 4),
                TIcon.raw(
                  HugeIcons.strokeRoundedAlert02,
                  size: 14,
                  color: colors.error,
                ),
              ],
            ),
          );
        }

        if (isEmpty && placeholder != null) {
          return Text(
            placeholder,
            style: textStyle?.copyWith(
                  color: colors.onSurfaceVariant.withAlpha(100),
                  fontStyle: FontStyle.italic,
                ) ??
                TextStyle(
                  color: colors.onSurfaceVariant.withAlpha(100),
                  fontStyle: FontStyle.italic,
                ),
            overflow: TextOverflow.ellipsis,
          );
        }

        return Text(
          displayStr,
          style: textStyle,
          overflow: TextOverflow.ellipsis,
        );
      }

      Widget buildEditor() {
        final editorWidget = builder(ctx, data);
        if (hasError) {
          return TTooltip(
            message: cellError,
            waitDuration: const Duration(milliseconds: 200),
            child: editorWidget,
          );
        }
        return editorWidget;
      }

      if (activeCursor != null) {
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => activeCursor.value = cellKey,
          child: ValueListenableBuilder(
            valueListenable: activeCursor,
            builder: (ctx, active, _) => (active?.startsWith('${item.key}_') ?? false) ? buildEditor() : buildDisplay(),
          ),
        );
      }
      return buildDisplay();
    };

Widget Function(BuildContext ctx, T data) _textFieldEditor<T>({
  required TInputDecorationType decorationType,
  required TInputSize size,
  required String? placeholder,
  required String? Function(T) get,
  required void Function(T, String?) set,
  required Duration commitDelay,
}) =>
    (ctx, data) {
      return _DebouncedCellEditor<String?>(
        delay: commitDelay,
        commit: (v) => set(data, v),
        builder: (onChanged) => TTextField<String>(
          theme: ctx.theme.textFieldTheme.copyWith(
            decorationType: decorationType,
            size: size,
            labelPosition: TLabelPosition.aboveField,
          ),
          placeholder: placeholder,
          autoFocus: true,
          value: get(data),
          onValueChanged: onChanged,
        ),
      );
    };

Widget Function(BuildContext ctx, T data) _numberFieldEditor<T>({
  required TInputDecorationType decorationType,
  required TInputSize size,
  required String? placeholder,
  required num? Function(T) get,
  required void Function(T, num?) set,
  required Duration commitDelay,
}) =>
    (ctx, data) {
      return _DebouncedCellEditor<num?>(
        delay: commitDelay,
        commit: (v) => set(data, v),
        builder: (onChanged) => TNumberField<num>(
          theme: ctx.theme.numberFieldTheme.copyWith(
            decorationType: decorationType,
            size: size,
            labelPosition: TLabelPosition.aboveField,
            splitStepper: true,
          ),
          placeholder: placeholder,
          autoFocus: true,
          value: get(data),
          onValueChanged: onChanged,
        ),
      );
    };

/// Holds an editor's changes back until typing pauses for [delay], then hands the latest value to [commit].
///
/// Committing every keystroke makes the owner rebuild the table each time (a model's notifyListeners), which replays
/// the row's edit/view transition on every character. A change still pending when the editor closes (the user tabs
/// or clicks away) is committed after the current frame, so nothing is lost and the owner never rebuilds mid-frame.
class _DebouncedCellEditor<V> extends StatefulWidget {
  final Duration delay;
  final void Function(V value) commit;
  final Widget Function(ValueChanged<V> onChanged) builder;

  const _DebouncedCellEditor({super.key, required this.delay, required this.commit, required this.builder});

  @override
  State<_DebouncedCellEditor<V>> createState() => _DebouncedCellEditorState<V>();
}

class _DebouncedCellEditorState<V> extends State<_DebouncedCellEditor<V>> {
  Timer? _timer;
  bool _pending = false;
  late V _latest;

  void _onChanged(V value) {
    _latest = value;
    _pending = true;
    _timer?.cancel();
    if (widget.delay == Duration.zero) return _flush();
    _timer = Timer(widget.delay, _flush);
  }

  void _flush() {
    _timer?.cancel();
    if (!_pending) return;
    _pending = false;
    widget.commit(_latest);
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (_pending) {
      final commit = widget.commit;
      final value = _latest;
      _pending = false;
      WidgetsBinding.instance.addPostFrameCallback((_) => commit(value));
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(_onChanged);
}
