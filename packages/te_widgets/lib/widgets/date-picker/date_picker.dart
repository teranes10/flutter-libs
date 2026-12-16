import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:te_widgets/te_widgets.dart';

/// A date picker input field with calendar popup.
///
/// `TDatePicker` provides a date selection widget with:
/// - Calendar popup for date selection
/// - Formatted date display
/// - Min/max date constraints
/// - Custom date formatting
/// - Validation support
/// - Value binding with ValueNotifier
///
/// ## Basic Usage
///
/// ```dart
/// TDatePicker(
///   label: 'Birth Date',
///   placeholder: 'Select date',
///   onValueChanged: (date) => print('Selected: \$date'),
/// )
/// ```
///
/// ## With Date Range
///
/// ```dart
/// TDatePicker(
///   label: 'Appointment Date',
///   firstDate: DateTime.now(),
///   lastDate: DateTime.now().add(Duration(days: 365)),
///   format: DateFormat('dd/MM/yyyy'),
/// )
/// ```
///
/// ## With ValueNotifier
///
/// ```dart
/// final selectedDate = ValueNotifier<DateTime?>(null);
///
/// TDatePicker(
///   label: 'Event Date',
///   valueNotifier: selectedDate,
/// )
/// ```
///
/// See also:
/// - [TDateTimePicker] for date and time selection
/// - [TTimePicker] for time-only selection
class TDatePicker extends StatefulWidget
    with TInputFieldMixin, TFocusMixin, TTextFieldMixin, TInputValueMixin<DateTime>, TInputValidationMixin<DateTime>, TPopupMixin {
  @override
  final String? label, tag, helperText, placeholder, info;
  @override
  final bool isRequired, disabled, autoFocus;

  /// Picker only: the text cannot be typed into and a tap anywhere on the field opens the picker. Off by default (the value is typed as
  /// DD/MM/YYYY and the icon opens the picker); always on with a custom [format].
  @override
  final bool readOnly;
  @override
  final bool clearable;
  @override
  final TTextFieldTheme? theme;
  @override
  final VoidCallback? onTap;
  @override
  final FocusNode? focusNode;
  @override
  final TextEditingController? textController;
  @override
  final DateTime? value;
  @override
  final ValueNotifier<DateTime?>? valueNotifier;
  @override
  final ValueChanged<DateTime?>? onValueChanged;
  @override
  final List<String? Function(DateTime?)>? rules;
  @override
  final Duration? validationDebounce;
  @override
  final VoidCallback? onShow;
  @override
  final VoidCallback? onHide;

  /// The earliest selectable date.
  final DateTime? firstDate;

  /// The latest selectable date.
  final DateTime? lastDate;

  /// Custom date format for display.
  ///
  /// Defaults to 'MMM dd, yyyy' (e.g., "Jan 15, 2024").
  final DateFormat? format;

  /// Creates a date picker input.
  const TDatePicker({
    super.key,
    this.label,
    this.tag,
    this.helperText,
    this.placeholder,
    this.info,
    this.isRequired = false,
    this.disabled = false,
    this.autoFocus = false,
    bool readOnly = false,
    this.clearable = false,
    this.theme,
    this.onTap,
    this.focusNode,
    this.textController,
    this.value,
    this.valueNotifier,
    this.onValueChanged,
    this.rules,
    this.validationDebounce,
    this.onShow,
    this.onHide,
    this.firstDate,
    this.lastDate,
    this.format,
  }) : readOnly = readOnly || format != null;

  @override
  State<TDatePicker> createState() => _TDatePickerState();
}

class _TDatePickerState extends State<TDatePicker>
    with
        TInputFieldStateMixin<TDatePicker>,
        TFocusStateMixin<TDatePicker>,
        TTextFieldStateMixin<TDatePicker>,
        TInputValueStateMixin<DateTime, TDatePicker>,
        TInputValidationStateMixin<DateTime, TDatePicker>,
        TTypedDateStateMixin<TDatePicker>,
        TPopupStateMixin<TDatePicker> {
  @override
  TDateTimeFormatType get formatType => TDateTimeFormatType.date;

  @override
  DateTime? get firstTypedDate => widget.firstDate;

  @override
  DateTime? get lastTypedDate => widget.lastDate;

  late DateFormat dateFormat;

  @override
  void initState() {
    dateFormat = widget.format ?? DateFormat('MMM dd, yyyy');
    super.initState();
  }

  @override
  void onExternalValueChanged(DateTime? value) {
    super.onExternalValueChanged(value);
    textController.text = displayText(currentValue, dateFormat.format);
  }

  void _onDateSelected(DateTime? date) {
    notifyValueChanged(date);
    setState(() {
      textController.text = displayText(date, dateFormat.format);
      errorsNotifier.value = [];
    });

    hidePopup();
  }

  @override
  double get contentMaxWidth => 425;

  @override
  double get contentMaxHeight => 360;

  @override
  Widget getContentWidget(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(6, 16, 6, 0),
      child: TCalendarPicker.single(
        value: currentValue,
        firstDate: widget.firstDate,
        lastDate: widget.lastDate,
        onChanged: _onDateSelected,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return buildWithDropdownTarget(
      child: buildDateField(
        icon: TIcon.raw(HugeIcons.strokeRoundedCalendar04,
            size: 16,
            color: colors.onSurfaceVariant,
            onTap: widget.disabled ? null : () => showPopup(context),
            semanticLabel: 'Open calendar',
            semanticIdentifier: 'date-picker-open'),
        onClear: () {
          _onDateSelected(null);
        },
        onOpen: () {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            showPopup(context);
          });
        },
      ),
    );
  }
}
