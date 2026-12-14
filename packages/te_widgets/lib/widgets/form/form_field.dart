part of 'form_builder.dart';

/// A form field wrapper with factory methods for all input types.
///
/// `TFormField` provides a unified interface for creating form fields with:
/// - Automatic value binding to TFieldProp
/// - Factory methods for all widget types
/// - Responsive sizing (sm, md, lg)
/// - Integration with TFormBuilder
///
/// ## Factory Methods
///
/// - `text()` - Text input
/// - `tags()` - Tags input
/// - `number()` - Number input
/// - `date()` - Date picker
/// - `time()` - Time picker
/// - `dateTime()` - Date-time picker
/// - `dateTimeField()` - Masked date-time input
/// - `colorPicker()` / `color()` - Color picker
/// - `select()` - Single selection
/// - `multiSelect()` - Multiple selection
/// - `toggle()` - Switch
/// - `checkbox()` - Checkbox
/// - `checkboxGroup()` - Checkbox group
/// - `radioGroup()` - Radio group
/// - `filePicker()` - File upload
/// - `group()` - Nested form
/// - `groupFields()` - Group of manual fields
/// - `items()` - Dynamic list of forms
/// - `tabs()` - Sub-forms in tabs (horizontal/vertical)
/// - `horizontalTabs()` - Sub-forms in horizontal tabs
/// - `verticalTabs()` - Sub-forms in vertical tabs
///
/// ## Usage Example
///
/// ```dart
/// final name = TFieldProp<String>('');
///
/// TFormField.text(name, 'Name',
///   isRequired: true,
///   rules: [Validations.required],
/// ).size(6)  // 6 columns on medium screens
/// ```
///
/// Type parameter:
/// - [T]: The type of the field value
///
/// See also:
/// - [TFieldProp] for reactive properties
/// - [TFormBuilder] for form layout
class TFormField<T> {
  /// The reactive property for this field.
  final TFieldProp<T>? prop;

  /// Builder function that creates the widget.
  final Widget Function(ValueChanged<T?>) builder;

  /// Whether this field represents a sub-form (e.g. tabs or nested form group).
  final bool isSubForm;

  late final Widget _field;
  TGridSize _size = const TGridSize();
  VoidCallback? _callback;

  /// The field's label where it is shown away from its input, e.g. a column title when a list of forms renders as a
  /// table ([TFormBaseTableHeaders.toTableHeaders]). Null = read from the built input widget, which fails when the
  /// input is wrapped (a Consumer, a ValueListenableBuilder): pass it for custom builders.
  final String? label;

  /// Creates a form field.
  TFormField({required this.builder, this.prop, this.isSubForm = false, this.label}) {
    _field = builder.call(_onValueChanged);
  }

  void _onValueChanged(T? value) {
    prop?._setUserValue(value);
    _callback?.call();
  }

  void _attach(VoidCallback callback) {
    _callback = callback;
  }

  Object? Function()? _display;

  /// How the value reads where it is shown, not edited (e.g. a table cell): "40 × 30 × 25 cm" rather than the bare value. Null = the value itself.
  TFormField<T> display(Object? Function() text) {
    _display = text;
    return this;
  }

  /// Sets the responsive size of the field.
  ///
  /// - [md]: Medium screen size (required, 1-12 columns)
  /// - [sm]: Small screen size (optional, 1-12 columns)
  /// - [lg]: Large screen size (optional, 1-12 columns)
  TFormField<T> size(int md, {int? sm, int? lg}) {
    _size = TGridSize(sm: sm, md: md, lg: lg);
    return this;
  }

  static TFormField<T> text<T extends String?>(
    TFieldProp<T> prop,
    String? label, {
    String? tag,
    String? placeholder,
    String? helperText,
    String? info,
    bool isRequired = false,
    bool disabled = false,
    bool autoFocus = false,
    bool readOnly = false,
    bool clearable = false,
    TTextFieldTheme? theme,
    FocusNode? focusNode,
    VoidCallback? onTap,
    TextEditingController? textController,
    List<String? Function(T?)>? rules,
    int rows = 1,
    bool obscureText = false,
  }) {
    return TFormField<T>(
      prop: prop,
      builder: (onValueChanged) => TTextField<T>(
        label: label,
        tag: tag,
        placeholder: placeholder,
        helperText: helperText,
        info: info,
        isRequired: isRequired,
        disabled: disabled,
        autoFocus: autoFocus,
        readOnly: readOnly,
        clearable: clearable,
        theme: theme,
        focusNode: focusNode,
        onTap: onTap,
        textController: textController,
        rules: rules,
        rows: rows,
        obscureText: obscureText,
        value: prop.value,
        valueNotifier: prop.valueNotifier,
        onValueChanged: onValueChanged,
      ),
    );
  }

  static TFormField<List<String>> tags(
    TFieldProp<List<String>> prop,
    String? label, {
    String? tag,
    String? placeholder,
    String? helperText,
    String? info,
    bool isRequired = false,
    bool disabled = false,
    bool autoFocus = false,
    bool readOnly = false,
    bool clearable = false,
    TTagsFieldTheme? theme,
    FocusNode? focusNode,
    VoidCallback? onTap,
    TTagsController? textController,
    List<String? Function(List<String>?)>? rules,
    String? inputValue,
    ValueChanged<String>? onInputChanged,
    bool addTagOnEnter = true,
  }) {
    return TFormField<List<String>>(
      prop: prop,
      builder: (onValueChanged) => TTagsField(
        label: label,
        tag: tag,
        placeholder: placeholder,
        helperText: helperText,
        info: info,
        isRequired: isRequired,
        disabled: disabled,
        autoFocus: autoFocus,
        readOnly: readOnly,
        clearable: clearable,
        theme: theme,
        focusNode: focusNode,
        onTap: onTap,
        textController: textController,
        rules: rules,
        addTagOnEnter: addTagOnEnter,
        value: prop.value,
        valueNotifier: prop.valueNotifier,
        onValueChanged: onValueChanged,
      ),
    );
  }

  static TFormField<T> number<T extends num?>(
    TFieldProp<T> prop,
    String? label, {
    String? tag,
    String? placeholder,
    String? helperText,
    String? info,
    bool isRequired = false,
    bool disabled = false,
    bool autoFocus = false,
    bool readOnly = false,
    bool clearable = false,
    TNumberFieldTheme? theme,
    FocusNode? focusNode,
    VoidCallback? onTap,
    TextEditingController? textController,
    List<String? Function(T?)>? rules,
  }) {
    return TFormField<T>(
      prop: prop,
      builder: (onValueChanged) => TNumberField<T>(
        label: label,
        tag: tag,
        placeholder: placeholder,
        helperText: helperText,
        info: info,
        isRequired: isRequired,
        disabled: disabled,
        autoFocus: autoFocus,
        readOnly: readOnly,
        clearable: clearable,
        theme: theme,
        focusNode: focusNode,
        onTap: onTap,
        textController: textController,
        rules: rules,
        value: prop.value,
        valueNotifier: prop.valueNotifier,
        onValueChanged: onValueChanged,
      ),
    );
  }

  static TFormField<T> date<T extends DateTime?>(
    TFieldProp<T> prop,
    String? label, {
    String? tag,
    String? placeholder,
    String? helperText,
    String? info,
    bool isRequired = false,
    bool disabled = false,
    bool autoFocus = false,
    bool readOnly = false,
    bool clearable = false,
    TTextFieldTheme? theme,
    FocusNode? focusNode,
    VoidCallback? onTap,
    TextEditingController? textController,
    List<String? Function(DateTime?)>? rules,
    VoidCallback? onShow,
    VoidCallback? onHide,
    DateFormat? format,
    DateTime? firstDate,
    DateTime? lastDate,
  }) {
    return TFormField<T>(
      prop: prop,
      builder: (onValueChanged) => TDatePicker(
        label: label,
        tag: tag,
        placeholder: placeholder,
        helperText: helperText,
        info: info,
        isRequired: isRequired,
        disabled: disabled,
        autoFocus: autoFocus,
        readOnly: readOnly,
        clearable: clearable,
        theme: theme,
        focusNode: focusNode,
        onTap: onTap,
        textController: textController,
        rules: rules,
        onShow: onShow,
        onHide: onHide,
        format: format,
        firstDate: firstDate,
        lastDate: lastDate,
        value: prop.value,
        valueNotifier: prop.valueNotifier,
        onValueChanged: (v) => onValueChanged(v as T?),
      ),
    );
  }

  static TFormField<TimeOfDay> time(
    TFieldProp<TimeOfDay> prop,
    String? label, {
    String? tag,
    String? placeholder,
    String? helperText,
    String? info,
    bool isRequired = false,
    bool disabled = false,
    bool autoFocus = false,
    bool readOnly = false,
    bool clearable = false,
    TTextFieldTheme? theme,
    FocusNode? focusNode,
    VoidCallback? onTap,
    TextEditingController? textController,
    List<String? Function(TimeOfDay?)>? rules,
    VoidCallback? onShow,
    VoidCallback? onHide,
    DateFormat? format,
  }) {
    return TFormField<TimeOfDay>(
      prop: prop,
      builder: (onValueChanged) => TTimePicker(
        label: label,
        tag: tag,
        placeholder: placeholder,
        helperText: helperText,
        info: info,
        isRequired: isRequired,
        disabled: disabled,
        autoFocus: autoFocus,
        readOnly: readOnly,
        clearable: clearable,
        theme: theme,
        focusNode: focusNode,
        onTap: onTap,
        textController: textController,
        rules: rules,
        onShow: onShow,
        onHide: onHide,
        format: format,
        value: prop.value,
        valueNotifier: prop.valueNotifier,
        onValueChanged: onValueChanged,
      ),
    );
  }

  static TFormField<T> dateTime<T extends DateTime?>(
    TFieldProp<T> prop,
    String? label, {
    String? tag,
    String? placeholder,
    String? helperText,
    String? info,
    bool isRequired = false,
    bool disabled = false,
    bool autoFocus = false,
    bool readOnly = false,
    bool clearable = false,
    TTextFieldTheme? theme,
    FocusNode? focusNode,
    VoidCallback? onTap,
    TextEditingController? textController,
    List<String? Function(DateTime?)>? rules,
    VoidCallback? onShow,
    VoidCallback? onHide,
    DateFormat? format,
    DateTime? firstDate,
    DateTime? lastDate,
  }) {
    return TFormField<T>(
      prop: prop,
      builder: (onValueChanged) => TDateTimePicker(
        label: label,
        tag: tag,
        placeholder: placeholder,
        helperText: helperText,
        info: info,
        isRequired: isRequired,
        disabled: disabled,
        autoFocus: autoFocus,
        readOnly: readOnly,
        clearable: clearable,
        theme: theme,
        focusNode: focusNode,
        onTap: onTap,
        textController: textController,
        rules: rules,
        onShow: onShow,
        onHide: onHide,
        format: format,
        firstDate: firstDate,
        lastDate: lastDate,
        value: prop.value,
        valueNotifier: prop.valueNotifier,
        onValueChanged: (v) => onValueChanged(v as T?),
      ),
    );
  }

  static TFormField<T> dateTimeField<T extends String?>(
    TFieldProp<T> prop,
    String? label, {
    String? tag,
    String? placeholder,
    String? helperText,
    String? info,
    bool isRequired = false,
    bool disabled = false,
    bool autoFocus = false,
    bool readOnly = false,
    bool clearable = false,
    TTextFieldTheme? theme,
    FocusNode? focusNode,
    VoidCallback? onTap,
    TextEditingController? textController,
    List<String? Function(T?)>? rules,
    TDateTimeFormatType formatType = TDateTimeFormatType.date,
  }) {
    return TFormField<T>(
      prop: prop,
      builder: (onValueChanged) => TDateTimeTextField(
        label: label,
        tag: tag,
        placeholder: placeholder,
        helperText: helperText,
        info: info,
        isRequired: isRequired,
        disabled: disabled,
        autoFocus: autoFocus,
        readOnly: readOnly,
        clearable: clearable,
        theme: theme,
        focusNode: focusNode,
        onTap: onTap,
        textController: textController,
        rules: rules,
        formatType: formatType,
        value: prop.value,
        valueNotifier: prop.valueNotifier,
        onValueChanged: onValueChanged,
      ),
    );
  }

  static TFormField<V?> select<T, V, K>(
    TFieldProp<V?> prop,
    String? label, {
    String? tag,
    String? placeholder,
    String? helperText,
    String? info,
    bool isRequired = false,
    bool disabled = false,
    bool autoFocus = false,
    bool readOnly = false,
    bool clearable = false,
    TTextFieldTheme? theme,
    FocusNode? focusNode,
    VoidCallback? onTap,
    TextEditingController? textController,
    List<String? Function(V?)>? rules,
    List<T>? items,
    ItemKeyAccessor<T, K>? itemKey,
    ItemValueAccessor<T, V>? itemValue,
    ItemTextAccessor<T>? itemText,
    ItemTextAccessor<T>? itemSubText,
    ItemTextAccessor<T>? itemImageUrl,
    ItemChildrenAccessor<T>? itemChildren,
    int? itemsPerPage = 6,
    TLoadListener<T>? onLoad,
    TRefLoadListener<T>? onRefLoad,
    int? searchDelay,
    TControllerReadyListener<T, K>? onControllerReady,
    TRefControllerReadyListener<T, K>? onRefControllerReady,
    TListTheme? listTheme,
  }) {
    return TFormField<V?>(
      prop: prop,
      label: label,
      builder: (onValueChanged) {
        Widget buildSelect([WidgetRef? ref]) {
          final effectiveOnLoad = (onRefLoad != null && ref != null) ? (TLoadOptions<T> options) => onRefLoad(ref, options) : onLoad;

          final effectiveOnControllerReady = (onRefControllerReady != null && ref != null)
              ? (TListController<T, K> controller) => onRefControllerReady(ref, controller)
              : onControllerReady;

          return TSelect<T, V, K>(
            listTheme: listTheme,
            label: label,
            tag: tag,
            placeholder: placeholder,
            helperText: helperText,
            info: info,
            isRequired: isRequired,
            disabled: disabled,
            autoFocus: autoFocus,
            readOnly: readOnly,
            clearable: clearable,
            theme: theme,
            focusNode: focusNode,
            onTap: onTap,
            textController: textController,
            rules: rules,
            items: items,
            itemText: itemText,
            itemSubText: itemSubText,
            itemImageUrl: itemImageUrl,
            itemChildren: itemChildren,
            itemValue: itemValue,
            itemKey: itemKey,
            itemsPerPage: itemsPerPage,
            onLoad: effectiveOnLoad,
            searchDelay: searchDelay,
            value: prop.value,
            valueNotifier: prop.valueNotifier,
            onValueChanged: onValueChanged,
            onControllerReady: effectiveOnControllerReady,
          );
        }

        if (onRefControllerReady != null || onRefLoad != null) {
          return Consumer(
            builder: (context, ref, child) => buildSelect(ref),
          );
        }

        return buildSelect();
      },
    );
  }

  static TFormField<List<V>> multiSelect<T, V, K>(
    TFieldProp<List<V>> prop,
    String? label, {
    String? tag,
    String? placeholder,
    String? helperText,
    String? info,
    bool isRequired = false,
    bool disabled = false,
    bool autoFocus = false,
    bool readOnly = false,
    bool clearable = false,
    TTagsFieldTheme? theme,
    FocusNode? focusNode,
    VoidCallback? onTap,
    TTagsController? textController,
    List<String? Function(List<V>?)>? rules,
    List<T>? items,
    ItemKeyAccessor<T, K>? itemKey,
    ItemValueAccessor<T, V>? itemValue,
    ItemTextAccessor<T>? itemText,
    ItemTextAccessor<T>? itemSubText,
    ItemTextAccessor<T>? itemImageUrl,
    ItemChildrenAccessor<T>? itemChildren,
    int itemsPerPage = 10,
    TLoadListener<T>? onLoad,
    TRefLoadListener<T>? onRefLoad,
    int? searchDelay,
    TControllerReadyListener<T, K>? onControllerReady,
    TRefControllerReadyListener<T, K>? onRefControllerReady,
    TListTheme? listTheme,
  }) {
    return TFormField<List<V>>(
      prop: prop,
      label: label,
      builder: (onValueChanged) {
        Widget buildMultiSelect([WidgetRef? ref]) {
          final effectiveOnLoad = (onRefLoad != null && ref != null) ? (TLoadOptions<T> options) => onRefLoad(ref, options) : onLoad;

          final effectiveOnControllerReady = (onRefControllerReady != null && ref != null)
              ? (TListController<T, K> controller) => onRefControllerReady(ref, controller)
              : onControllerReady;

          return TMultiSelect<T, V, K>(
            listTheme: listTheme,
            label: label,
            tag: tag,
            placeholder: placeholder,
            helperText: helperText,
            info: info,
            isRequired: isRequired,
            disabled: disabled,
            autoFocus: autoFocus,
            readOnly: readOnly,
            clearable: clearable,
            theme: theme,
            focusNode: focusNode,
            onTap: onTap,
            textController: textController,
            rules: rules,
            items: items,
            itemText: itemText,
            itemSubText: itemSubText,
            itemImageUrl: itemImageUrl,
            itemChildren: itemChildren,
            itemValue: itemValue,
            itemKey: itemKey,
            itemsPerPage: itemsPerPage,
            onLoad: effectiveOnLoad,
            searchDelay: searchDelay,
            value: prop.value,
            valueNotifier: prop.valueNotifier,
            onValueChanged: onValueChanged,
            onControllerReady: effectiveOnControllerReady,
          );
        }

        if (onRefControllerReady != null || onRefLoad != null) {
          return Consumer(
            builder: (context, ref, child) => buildMultiSelect(ref),
          );
        }

        return buildMultiSelect();
      },
    );
  }

  static TFormField<T> group<T extends TFormBase>(
    TFieldProp<T> prop, {
    String? label,
    String? description,
    bool initiallyExpanded = false,
    Widget? footer,
  }) {
    return TFormField<T>(
      prop: prop,
      isSubForm: true,
      builder: (onValueChanged) => TFormBuilder(
        label: label,
        description: description,
        input: prop.value,
        footer: footer,
        onValueChanged: () {
          onValueChanged(prop.value);
        },
        initiallyExpanded: initiallyExpanded,
      ),
    );
  }

  static TFormField<dynamic> groupFields(
    List<TFormField> fields, {
    String? label,
    String? description,
    bool initiallyExpanded = false,
    Widget? footer,
  }) {
    return TFormField(
      isSubForm: true,
      builder: (onValueChanged) => TFormBuilder(
        label: label,
        description: description,
        fields: fields,
        footer: footer,
        onValueChanged: () {
          onValueChanged(null);
        },
        initiallyExpanded: initiallyExpanded,
      ),
    );
  }

  static TFormField<List<T>> items<T extends TFormBase>(
    TFieldProp<List<T>> prop,
    T Function() onNewItem, {
    String? label,
    String buttonLabel = 'Add New',
    TItemAddPosition itemAddPosition = TItemAddPosition.first,
    bool initiallyExpanded = false,
    Widget? footer,
  }) {
    return TFormField<List<T>>(
      prop: prop,
      isSubForm: true,
      builder: (onValueChanged) => TItemsFormBuilder(
        label: label,
        buttonLabel: buttonLabel,
        onNewItem: onNewItem,
        itemAddPosition: itemAddPosition,
        value: prop.value,
        valueNotifier: prop.valueNotifier,
        footer: footer,
        onValueChanged: (value) {
          onValueChanged(value);
        },
      ),
    );
  }

  /// Creates a sub-form field rendered with tabs using [TTabs].
  ///
  /// Supports both [Axis.horizontal] and [Axis.vertical] tab layouts.
  ///
  /// Example:
  /// ```dart
  /// TFormField.tabs(
  ///   tabs: [
  ///     TFormTab(
  ///       title: 'General',
  ///       icon: HugeIcons.strokeRoundedInformationCircle,
  ///       input: GeneralForm(),
  ///     ),
  ///     TFormTab(
  ///       title: 'Security',
  ///       icon: HugeIcons.strokeRoundedShield01,
  ///       fields: [
  ///         TFormField.text(password, 'Password'),
  ///       ],
  ///     ),
  ///   ],
  ///   axis: Axis.horizontal,
  /// )
  /// ```
  static TFormField<dynamic> tabs({
    required List<TFormTab> tabs,
    Axis axis = Axis.horizontal,
    TFormType? formType,
    String? label,
    String? description,
    dynamic icon,
    bool initiallyExpanded = false,
    TTabController<dynamic>? controller,
    dynamic initialValue,
    ValueChanged<dynamic>? onTabChanged,
    double? tabWidth,
    bool scrollable = false,
    bool showNavigationButtons = true,
    bool inline = false,
    bool wrap = false,
    EdgeInsets? tabPadding,
    double tabSpacing = 2,
    double? indicatorWidth,
    Color? selectedColor,
    Color? unselectedColor,
    Color? indicatorColor,
    Color? borderColor,
    Widget Function(BuildContext, TTab<dynamic>, bool, VoidCallback?)? tabBuilder,
    double gapX = 16.0,
    double gapY = 26.0,
    Widget? footer,
  }) {
    return TFormField<dynamic>(
      isSubForm: true,
      builder: (onValueChanged) => TFormBuilder(
        tabs: tabs,
        tabAxis: axis,
        formType: formType,
        label: label,
        description: description,
        icon: icon,
        initiallyExpanded: initiallyExpanded,
        tabController: controller,
        initialTabValue: initialValue,
        onTabChanged: onTabChanged,
        tabWidth: tabWidth,
        scrollableTabs: scrollable,
        showTabNavigationButtons: showNavigationButtons,
        tabInline: inline,
        tabWrap: wrap,
        tabPadding: tabPadding,
        tabSpacing: tabSpacing,
        tabIndicatorWidth: indicatorWidth,
        tabSelectedColor: selectedColor,
        tabUnselectedColor: unselectedColor,
        tabIndicatorColor: indicatorColor,
        tabBorderColor: borderColor,
        tabBuilder: tabBuilder,
        gapX: gapX,
        gapY: gapY,
        footer: footer,
        onValueChanged: () {
          onValueChanged(null);
        },
      ),
    );
  }

  /// Creates a sub-form field rendered with horizontal tabs.
  static TFormField<dynamic> horizontalTabs({
    required List<TFormTab> tabs,
    TFormType? formType,
    String? label,
    String? description,
    dynamic icon,
    bool initiallyExpanded = false,
    TTabController<dynamic>? controller,
    dynamic initialValue,
    ValueChanged<dynamic>? onTabChanged,
    bool scrollable = false,
    bool showNavigationButtons = true,
    bool inline = false,
    bool wrap = false,
    EdgeInsets? tabPadding,
    double tabSpacing = 2,
    double? indicatorWidth,
    Color? selectedColor,
    Color? unselectedColor,
    Color? indicatorColor,
    Color? borderColor,
    Widget Function(BuildContext, TTab<dynamic>, bool, VoidCallback?)? tabBuilder,
    double gapX = 16.0,
    double gapY = 26.0,
    Widget? footer,
  }) {
    return tabsMethod(
      tabs: tabs,
      axis: Axis.horizontal,
      formType: formType,
      label: label,
      description: description,
      icon: icon,
      initiallyExpanded: initiallyExpanded,
      controller: controller,
      initialValue: initialValue,
      onTabChanged: onTabChanged,
      scrollable: scrollable,
      showNavigationButtons: showNavigationButtons,
      inline: inline,
      wrap: wrap,
      tabPadding: tabPadding,
      tabSpacing: tabSpacing,
      indicatorWidth: indicatorWidth,
      selectedColor: selectedColor,
      unselectedColor: unselectedColor,
      indicatorColor: indicatorColor,
      borderColor: borderColor,
      tabBuilder: tabBuilder,
      gapX: gapX,
      gapY: gapY,
      footer: footer,
    );
  }

  /// Creates a sub-form field rendered with vertical tabs.
  static TFormField<dynamic> verticalTabs({
    required List<TFormTab> tabs,
    TFormType? formType,
    String? label,
    String? description,
    dynamic icon,
    bool initiallyExpanded = false,
    TTabController<dynamic>? controller,
    dynamic initialValue,
    ValueChanged<dynamic>? onTabChanged,
    double? tabWidth,
    bool scrollable = false,
    bool showNavigationButtons = true,
    EdgeInsets? tabPadding,
    double tabSpacing = 2,
    double? indicatorWidth,
    Color? selectedColor,
    Color? unselectedColor,
    Color? indicatorColor,
    Color? borderColor,
    Widget Function(BuildContext, TTab<dynamic>, bool, VoidCallback?)? tabBuilder,
    double gapX = 16.0,
    double gapY = 26.0,
    Widget? footer,
  }) {
    return tabsMethod(
      tabs: tabs,
      axis: Axis.vertical,
      formType: formType,
      label: label,
      description: description,
      icon: icon,
      initiallyExpanded: initiallyExpanded,
      controller: controller,
      initialValue: initialValue,
      onTabChanged: onTabChanged,
      tabWidth: tabWidth,
      scrollable: scrollable,
      showNavigationButtons: showNavigationButtons,
      tabPadding: tabPadding,
      tabSpacing: tabSpacing,
      indicatorWidth: indicatorWidth,
      selectedColor: selectedColor,
      unselectedColor: unselectedColor,
      indicatorColor: indicatorColor,
      borderColor: borderColor,
      tabBuilder: tabBuilder,
      gapX: gapX,
      gapY: gapY,
      footer: footer,
    );
  }

  static TFormField<dynamic> tabsMethod({
    required List<TFormTab> tabs,
    Axis axis = Axis.horizontal,
    TFormType? formType,
    String? label,
    String? description,
    dynamic icon,
    bool initiallyExpanded = false,
    TTabController<dynamic>? controller,
    dynamic initialValue,
    ValueChanged<dynamic>? onTabChanged,
    double? tabWidth,
    bool scrollable = false,
    bool showNavigationButtons = true,
    bool inline = false,
    bool wrap = false,
    EdgeInsets? tabPadding,
    double tabSpacing = 2,
    double? indicatorWidth,
    Color? selectedColor,
    Color? unselectedColor,
    Color? indicatorColor,
    Color? borderColor,
    Widget Function(BuildContext, TTab<dynamic>, bool, VoidCallback?)? tabBuilder,
    double gapX = 16.0,
    double gapY = 26.0,
    Widget? footer,
  }) =>
      TFormField.tabs(
        tabs: tabs,
        axis: axis,
        formType: formType,
        label: label,
        description: description,
        icon: icon,
        initiallyExpanded: initiallyExpanded,
        controller: controller,
        initialValue: initialValue,
        onTabChanged: onTabChanged,
        tabWidth: tabWidth,
        scrollable: scrollable,
        showNavigationButtons: showNavigationButtons,
        inline: inline,
        wrap: wrap,
        tabPadding: tabPadding,
        tabSpacing: tabSpacing,
        indicatorWidth: indicatorWidth,
        selectedColor: selectedColor,
        unselectedColor: unselectedColor,
        indicatorColor: indicatorColor,
        borderColor: borderColor,
        tabBuilder: tabBuilder,
        gapX: gapX,
        gapY: gapY,
        footer: footer,
      );

  static TFormField<bool> toggle(
    TFieldProp<bool> prop,
    String? label, {
    FocusNode? focusNode,
    bool isRequired = false,
    List<String? Function(bool?)>? rules,
    bool autoFocus = false,
    bool disabled = false,
    Color? color,
    TInputSize? size,
  }) {
    return TFormField<bool>(
      prop: prop,
      builder: (onValueChanged) => TSwitch(
        label: label,
        focusNode: focusNode,
        isRequired: isRequired,
        rules: rules,
        autoFocus: autoFocus,
        disabled: disabled,
        color: color,
        size: size,
        value: prop.value,
        valueNotifier: prop.valueNotifier,
        onValueChanged: onValueChanged,
      ),
    );
  }

  static TFormField<bool?> checkbox(
    TFieldProp<bool?> prop,
    String? label, {
    FocusNode? focusNode,
    bool isRequired = false,
    List<String? Function(bool?)>? rules,
    bool autoFocus = false,
    bool disabled = false,
    Color? color,
    TInputSize? size,
    String? helperText,
    String? info,
  }) {
    return TFormField<bool?>(
      prop: prop,
      builder: (onValueChanged) => TCheckbox(
        label: label,
        focusNode: focusNode,
        isRequired: isRequired,
        rules: rules,
        autoFocus: autoFocus,
        disabled: disabled,
        color: color,
        size: size,
        helperText: helperText,
        info: info,
        value: prop.value,
        valueNotifier: prop.valueNotifier,
        onValueChanged: onValueChanged,
      ),
    );
  }

  static TFormField<List<T>> checkboxGroup<T>(
    TFieldProp<List<T>> prop,
    String? label,
    List<TCheckboxGroupItem<T>> items, {
    String? tag,
    String? helperText,
    String? info,
    bool isRequired = false,
    bool disabled = false,
    bool autoFocus = false,
    bool clearable = false,
    TInputFieldTheme? theme,
    FocusNode? focusNode,
    VoidCallback? onTap,
    List<String? Function(List<T>?)>? rules,
    Color? color,
    bool block = true,
    bool vertical = false,
    bool tile = false,
    Axis tileDirection = Axis.horizontal,
  }) {
    return TFormField<List<T>>(
      prop: prop,
      builder: (onValueChanged) => TCheckboxGroup<T>(
        tile: tile,
        tileDirection: tileDirection,
        label: label,
        tag: tag,
        helperText: helperText,
        info: info,
        isRequired: isRequired,
        disabled: disabled,
        autoFocus: autoFocus,
        clearable: clearable,
        theme: theme,
        focusNode: focusNode,
        onTap: onTap,
        rules: rules,
        items: items,
        color: color,
        block: block,
        vertical: vertical,
        value: prop.value,
        valueNotifier: prop.valueNotifier,
        onValueChanged: onValueChanged,
      ),
    );
  }

  static TFormField<T?> radioGroup<T>(
    TFieldProp<T?> prop,
    String? label,
    List<TRadioGroupItem<T>> items, {
    String? tag,
    String? helperText,
    String? info,
    bool isRequired = false,
    bool disabled = false,
    bool autoFocus = false,
    bool clearable = false,
    TInputFieldTheme? theme,
    FocusNode? focusNode,
    VoidCallback? onTap,
    List<String? Function(T?)>? rules,
    Color? color,
    bool block = true,
    bool vertical = false,
    bool tile = false,
    Axis tileDirection = Axis.horizontal,
  }) {
    return TFormField<T?>(
      prop: prop,
      builder: (onValueChanged) => TRadioGroup<T>(
        label: label,
        tag: tag,
        helperText: helperText,
        info: info,
        isRequired: isRequired,
        disabled: disabled,
        autoFocus: autoFocus,
        clearable: clearable,
        theme: theme,
        focusNode: focusNode,
        onTap: onTap,
        rules: rules,
        items: items,
        color: color,
        block: block,
        vertical: vertical,
        tile: tile,
        tileDirection: tileDirection,
        value: prop.value,
        valueNotifier: prop.valueNotifier,
        onValueChanged: onValueChanged,
      ),
    );
  }

  static TFormField<List<TFile>> filePicker<T>(
    TFieldProp<List<TFile>> prop,
    String? label, {
    String? tag,
    String? placeholder,
    String? helperText,
    String? info,
    bool isRequired = false,
    bool disabled = false,
    bool autoFocus = false,
    bool clearable = false,
    TFilePickerTheme? theme,
    FocusNode? focusNode,
    VoidCallback? onTap,
    List<String? Function(List<TFile>?)>? rules,
    bool allowMultiple = false,
    List<String>? allowedExtensions,
    TFileType fileType = TFileType.any,
    bool isGalleryMode = false,
    ValueChanged<List<TFile>>? onAdd,
    ValueChanged<List<TFile>>? onRemove,
  }) {
    return TFormField<List<TFile>>(
      prop: prop,
      builder: (onValueChanged) => TFilePicker(
        label: label,
        tag: tag,
        placeholder: placeholder,
        helperText: helperText,
        info: info,
        isRequired: isRequired,
        disabled: disabled,
        autoFocus: autoFocus,
        clearable: clearable,
        theme: theme,
        focusNode: focusNode,
        onTap: onTap,
        rules: rules,
        allowMultiple: allowMultiple,
        allowedExtensions: allowedExtensions,
        fileType: fileType,
        isGalleryMode: isGalleryMode,
        value: prop.value,
        valueNotifier: prop.valueNotifier,
        onValueChanged: onValueChanged,
        onAdd: onAdd,
        onRemove: onRemove,
      ),
    );
  }

  /// Creates a color picker form field.
  static TFormField<Color?> colorPicker(
    TFieldProp<Color?> prop,
    String? label, {
    String? helperText,
    String? info,
    bool isRequired = false,
    bool disabled = false,
    bool autoFocus = false,
    bool onlyPlusIcon = false,
    bool enableCustomColor = true,
    List<Color> colors = const [
      Colors.red,
      Colors.pink,
      Colors.purple,
      Colors.deepPurple,
      Colors.indigo,
      Colors.blue,
      Colors.lightBlue,
      Colors.cyan,
      Colors.teal,
      Colors.green,
      Colors.lightGreen,
      Colors.lime,
      Colors.yellow,
      Colors.amber,
      Colors.orange,
      Colors.deepOrange,
      Colors.brown,
      Colors.grey,
      Colors.blueGrey,
      Colors.black,
    ],
    double itemSize = 36.0,
    FocusNode? focusNode,
    List<String? Function(Color?)>? rules,
  }) {
    return TFormField<Color?>(
      prop: prop,
      builder: (onValueChanged) => TColorPicker(
        label: label,
        isRequired: isRequired,
        disabled: disabled,
        onlyPlusIcon: onlyPlusIcon,
        enableCustomColor: enableCustomColor,
        colors: colors,
        itemSize: itemSize,
        focusNode: focusNode,
        rules: rules,
        value: prop.value,
        valueNotifier: prop.valueNotifier,
        onValueChanged: onValueChanged,
      ),
    );
  }

  /// Creates a color picker form field (alias for [colorPicker]).
  static TFormField<Color?> color(
    TFieldProp<Color?> prop,
    String? label, {
    String? helperText,
    String? info,
    bool isRequired = false,
    bool disabled = false,
    bool autoFocus = false,
    bool onlyPlusIcon = false,
    bool enableCustomColor = true,
    List<Color> colors = const [
      Colors.red,
      Colors.pink,
      Colors.purple,
      Colors.deepPurple,
      Colors.indigo,
      Colors.blue,
      Colors.lightBlue,
      Colors.cyan,
      Colors.teal,
      Colors.green,
      Colors.lightGreen,
      Colors.lime,
      Colors.yellow,
      Colors.amber,
      Colors.orange,
      Colors.deepOrange,
      Colors.brown,
      Colors.grey,
      Colors.blueGrey,
      Colors.black,
    ],
    double itemSize = 36.0,
    FocusNode? focusNode,
    List<String? Function(Color?)>? rules,
  }) {
    return colorPicker(
      prop,
      label,
      helperText: helperText,
      info: info,
      isRequired: isRequired,
      disabled: disabled,
      autoFocus: autoFocus,
      onlyPlusIcon: onlyPlusIcon,
      enableCustomColor: enableCustomColor,
      colors: colors,
      itemSize: itemSize,
      focusNode: focusNode,
      rules: rules,
    );
  }

  /// Creates a spacer form field with a specified [height], excluded from form valuation and validation.
  static TFormField<dynamic> spacer([double height = 16]) {
    return TFormField<dynamic>(
      builder: (_) => SizedBox(height: height),
    );
  }

  /// Creates a custom form field wrapping any arbitrary [child] widget, excluded from form valuation and validation.
  static TFormField<dynamic> custom(Widget child) {
    return TFormField<dynamic>(
      builder: (_) => child,
    );
  }

  /// Creates a filter builder form field for complex filters.
  static TFormField<T?> filter<T>(
    TFieldProp<T?> prop,
    String? label, {
    required List<TFilterDef> filters,
    T Function(Map<String, dynamic> json)? construct,
    Map<String, dynamic> Function(T value)? toJson,
    String? tag,
    String? helperText,
    String? info,
    bool isRequired = false,
    bool disabled = false,
    bool readOnly = false,
    String addFilterLabel = 'Add Filter',
    String clearAllLabel = 'Clear All',
    String emptyLabel = 'No filter conditions applied.',
    bool showClearAll = true,
    TFilterFieldTheme? theme,
    FocusNode? focusNode,
    List<String? Function(T?)>? rules,
  }) {
    return TFormField<T?>(
      prop: prop,
      builder: (onValueChanged) => TFilterField<T>(
        label: label,
        tag: tag,
        helperText: helperText,
        info: info,
        isRequired: isRequired,
        disabled: disabled,
        readOnly: readOnly,
        focusNode: focusNode,
        filters: filters,
        construct: construct,
        toJson: toJson,
        addFilterLabel: addFilterLabel,
        clearAllLabel: clearAllLabel,
        emptyLabel: emptyLabel,
        showClearAll: showClearAll,
        theme: theme,
        rules: rules,
        value: prop.value,
        valueNotifier: prop.valueNotifier,
        onValueChanged: onValueChanged,
      ),
    );
  }
}
