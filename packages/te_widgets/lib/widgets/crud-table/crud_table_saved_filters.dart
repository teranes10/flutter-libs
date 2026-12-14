part of 'crud_table.dart';

/// One saved filter condition: a field, an operator and its value, on or off.
typedef _SavedFilter = ({String field, String op, dynamic value, bool enabled});

/// The saved filters as chips: tap one to turn it on or off, its × removes it from the table's saved filters.
///
/// Every saved condition is kept per list: the ones that are on are the list's advanced search, the ones
/// that are off are kept aside in [_TCrudTableState._disabledFilters] and saved with them.
extension _TCrudSavedFiltersExt<T, K, F extends TFormBase> on _TCrudTableState<T, K, F> {
  TListController<T, K> get _activeFilterController => currentTab == 0 ? _listController : _archiveListController;

  List<_SavedFilter> _savedFilters() {
    final on = _activeFilterController.value.advancedSearch ?? const {};
    final off = _disabledFilters[currentTab] ?? const {};
    Iterable<_SavedFilter> read(Map<String, dynamic> map, bool enabled) sync* {
      for (final MapEntry(key: field, value: ops) in map.entries) {
        if (ops is! Map) continue;
        for (final MapEntry(key: op, value: value) in ops.entries) {
          yield (field: field, op: '$op', value: value, enabled: enabled);
        }
      }
    }

    final applied = [...read(on, true)];
    // A condition applied again from the filter panel shows once, as applied.
    bool isApplied(_SavedFilter f) => applied.any((a) => a.field == f.field && a.op == f.op);
    return [...applied, ...read(off, false).where((f) => !isApplied(f))];
  }

  static Map<String, dynamic> _withoutCondition(Map<String, dynamic> map, String field, String op) {
    final ops = map[field];
    if (ops is! Map) return map;
    final rest = Map<String, dynamic>.from(ops)..remove(op);
    final next = {...map};
    if (rest.isEmpty) {
      next.remove(field);
    } else {
      next[field] = rest;
    }
    return next;
  }

  static Map<String, dynamic> _withCondition(Map<String, dynamic> map, String field, String op, dynamic value) {
    final ops = map[field];
    return {
      ...map,
      field: {if (ops is Map) ...Map<String, dynamic>.from(ops), op: value},
    };
  }

  /// Turns [filter] off (kept aside, saved) or back on (applied to the list).
  void _toggleSavedFilter(_SavedFilter filter) {
    final controller = _activeFilterController;
    final on = controller.value.advancedSearch ?? const <String, dynamic>{};
    final off = _disabledFilters[currentTab] ?? const <String, dynamic>{};
    // ignore: invalid_use_of_protected_member
    setState(() {
      _disabledFilters[currentTab] =
          filter.enabled ? _withCondition(off, filter.field, filter.op, filter.value) : _withoutCondition(off, filter.field, filter.op);
    });
    controller.handleAdvancedSearchChange(
        filter.enabled ? _withoutCondition(on, filter.field, filter.op) : _withCondition(on, filter.field, filter.op, filter.value));
    _settingsDebouncer.run(_persistFilters);
  }

  /// Removes [filter] from the saved filters, on or off.
  void _removeSavedFilter(_SavedFilter filter) {
    if (filter.enabled) {
      final controller = _activeFilterController;
      controller.handleAdvancedSearchChange(_withoutCondition(controller.value.advancedSearch ?? const {}, filter.field, filter.op));
    } else {
      // ignore: invalid_use_of_protected_member
      setState(() => _disabledFilters[currentTab] = _withoutCondition(_disabledFilters[currentTab] ?? const {}, filter.field, filter.op));
    }
    _settingsDebouncer.run(_persistFilters);
  }

  /// The operator of a saved condition; `isNull: false` is "is not null".
  static TFilterOperator _savedFilterOperator(String op, dynamic value) =>
      TFilterOperator.fromId(op == 'isNull' && value == false ? 'isNotNull' : op);

  /// `Column op value` in words, e.g. `Price >= 10`, `Status in Open, Closed` or `Driver is null`.
  String _savedFilterText(String field, String op, dynamic value, List<TFilterDef<T>> defs) {
    final def = defs.where((d) => d.key == field).firstOrNull;
    final label = def?.label ?? field;
    final operator = _savedFilterOperator(op, value);
    if (op == 'isNull') return '$label ${operator.shortLabel ?? operator.label}';
    return '$label ${operator.shortLabel ?? operator.label} ${_filterValueText(value, def)}';
  }

  String _filterValueText(dynamic value, TFilterDef<T>? def, {int maxListItems = 3}) {
    if (value is List) {
      final shown = value.take(maxListItems).map((e) => _filterValueText(e, def)).join(', ');
      return value.length > maxListItems ? '$shown +${value.length - maxListItems}' : shown;
    }
    if (def == null || value == null) return '$value';
    switch (def.type) {
      case TFilterType.date || TFilterType.dateTime:
        final date = value is DateTime ? value : DateTime.tryParse('$value');
        if (date == null) return '$value';
        final format = def.dateFormat ?? (def.type == TFilterType.date ? DateFormat.yMMMd() : DateFormat.yMMMd().add_jm());
        return format.format(date.toLocal());
      case TFilterType.boolean:
        return value == true || value == 'true' ? 'Yes' : 'No';
      case TFilterType.enumFilter || TFilterType.select:
        for (final item in def.items ?? const []) {
          final itemValue = def.itemValue?.call(item) ?? (item is Enum ? item.name : item);
          if (itemValue == value || (item is Enum && item.name == value)) {
            return def.itemText?.call(item) ?? (item is Enum ? item.name : '$item');
          }
        }
        return '$value';
      default:
        return '$value';
    }
  }

  /// One chip per saved condition: column, operator icon, value (no value for "is null" / "is not null").
  List<Widget> _savedFilterChips(BuildContext ctx) {
    final defs = effectiveFilterDefs;
    final size = TChipSize.sm;
    return [
      for (final filter in _savedFilters())
        () {
          final type = filter.enabled ? TVariant.tonal : TVariant.outline;
          final color = filter.enabled ? ctx.colors.primary : ctx.colors.onSurfaceVariant;
          final textColor = ctx.getWidgetTheme(type, color).onContainer;
          final def = defs.where((d) => d.key == filter.field).firstOrNull;
          final operator = _savedFilterOperator(filter.op, filter.value);
          final text = _savedFilterText(filter.field, filter.op, filter.value, defs);
          return TTooltip(
            message: '$text\n${filter.enabled ? 'Applied: tap to turn off' : 'Off: tap to apply'}',
            child: Semantics(
              label: text,
              child: TChip(
                key: ValueKey('saved_filter_${filter.field}_${filter.op}_${filter.enabled}'),
                type: type,
                color: color,
                textColor: textColor,
                size: size,
                // Column and operator icon go in the chip's leading slot, so the value stays its text.
                icon: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: size.spacing,
                  children: [
                    Text(def?.label ?? filter.field,
                        style: TextStyle(color: textColor, fontSize: size.fontSize, fontWeight: FontWeight.w600)),
                    TIcon.raw(operator.icon, size: size.iconSize, color: textColor),
                  ],
                ),
                text: filter.op == 'isNull' ? null : _filterValueText(filter.value, def),
                onTap: () => _toggleSavedFilter(filter),
                trailing: TIcon(
                  icon: HugeIcons.strokeRoundedCancel01,
                  size: 12,
                  padding: EdgeInsets.zero,
                  onTap: () => _removeSavedFilter(filter),
                ),
              ),
            ),
          );
        }(),
    ];
  }
}

/// A single line of chips, right-aligned, shown only when all of them fit its width.
///
/// Laid out at a tight width (as a [TAlignedRowFill] is), it reports through [onFitChanged] whether they
/// fit; when they don't it paints nothing and takes no taps, and the caller shows them somewhere else.
class _ChipStrip extends MultiChildRenderObjectWidget {
  final double spacing;
  final ValueChanged<bool> onFitChanged;

  const _ChipStrip({required this.spacing, required this.onFitChanged, required super.children});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderChipStrip(spacing: spacing, onFitChanged: onFitChanged);

  @override
  void updateRenderObject(BuildContext context, _RenderChipStrip renderObject) {
    renderObject
      ..spacing = spacing
      ..onFitChanged = onFitChanged;
  }
}

class _ChipStripParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderChipStrip extends RenderBox
    with ContainerRenderObjectMixin<RenderBox, _ChipStripParentData>, RenderBoxContainerDefaultsMixin<RenderBox, _ChipStripParentData> {
  _RenderChipStrip({required double spacing, required this.onFitChanged}) : _spacing = spacing;

  double _spacing;
  set spacing(double v) {
    if (_spacing == v) return;
    _spacing = v;
    markNeedsLayout();
  }

  ValueChanged<bool> onFitChanged;
  bool _fits = false;
  bool? _reported;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _ChipStripParentData) child.parentData = _ChipStripParentData();
  }

  Size _measure(BoxConstraints constraints, Size Function(RenderBox child, BoxConstraints c) sizeOf, {List<Size>? sizes}) {
    final childConstraints = BoxConstraints(maxHeight: constraints.maxHeight);
    var width = 0.0;
    var height = 0.0;
    var count = 0;
    for (var child = firstChild; child != null; child = childAfter(child)) {
      final s = sizeOf(child, childConstraints);
      sizes?.add(s);
      width += s.width;
      if (s.height > height) height = s.height;
      count++;
    }
    if (count > 1) width += _spacing * (count - 1);
    return Size(width, height);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final natural = _measure(constraints, (child, c) => child.getDryLayout(c));
    final fits = natural.width <= constraints.maxWidth;
    return constraints.constrain(fits ? natural : Size.zero);
  }

  @override
  void performLayout() {
    final sizes = <Size>[];
    final natural = _measure(constraints, (child, c) {
      child.layout(c, parentUsesSize: true);
      return child.size;
    }, sizes: sizes);
    _fits = firstChild != null && natural.width <= constraints.maxWidth;
    size = constraints.constrain(_fits ? natural : Size.zero);

    var x = size.width - natural.width;
    var i = 0;
    for (var child = firstChild; child != null; child = childAfter(child), i++) {
      // Bottom-aligned: the chips sit on the row's baseline, with the tabs' underline.
      (child.parentData as _ChipStripParentData).offset = Offset(x, size.height - sizes[i].height);
      x += sizes[i].width + _spacing;
    }

    // Only the final, tight-width layout tells where the chips go; the loose ones are measurements.
    if (constraints.hasTightWidth && _reported != _fits) {
      final fits = _reported = _fits;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (attached) onFitChanged(fits);
      });
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_fits) defaultPaint(context, offset);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) => _fits && defaultHitTestChildren(result, position: position);
}
