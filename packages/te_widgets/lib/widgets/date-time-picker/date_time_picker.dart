import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:te_widgets/te_widgets.dart';

/// A date and time picker with tabbed interface.
///
/// `TDateTimePicker` provides combined date and time selection with:
/// - Tabbed interface (Date and Time tabs)
/// - Calendar for date selection
/// - Clock for time selection
/// - Formatted date-time display
/// - Min/max date constraints
/// - Validation support
///
/// ## Basic Usage
///
/// ```dart
/// TDateTimePicker(
///   label: 'Appointment',
///   placeholder: 'Select date and time',
///   onValueChanged: (dateTime) => print('Selected: \$dateTime'),
/// )
/// ```
///
/// ## With Custom Format
///
/// ```dart
/// TDateTimePicker(
///   label: 'Event Time',
///   format: DateFormat('dd/MM/yyyy HH:mm'),
///   firstDate: DateTime.now(),
/// )
/// ```
///
/// See also:
/// - [TDatePicker] for date-only selection
/// - [TTimePicker] for time-only selection
class TDateTimePicker extends StatefulWidget
    with TInputFieldMixin, TFocusMixin, TTextFieldMixin, TInputValueMixin<DateTime>, TInputValidationMixin<DateTime>, TPopupMixin {
  @override
  final String? label, tag, helperText, placeholder, info;
  @override
  final bool isRequired, disabled, autoFocus;

  /// Picker only: the text cannot be typed into and a tap anywhere on the field opens the picker. Off by default (the value is typed as
  /// DD/MM/YYYY HH:MM and the icon opens the picker); always on with a custom [format].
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

  /// Custom date-time format for display.
  final DateFormat? format;

  /// Creates a date-time picker.
  const TDateTimePicker({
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
  State<TDateTimePicker> createState() => _TDateTimePickerState();
}

class _TDateTimePickerState extends State<TDateTimePicker>
    with
        TInputFieldStateMixin<TDateTimePicker>,
        TFocusStateMixin<TDateTimePicker>,
        TTextFieldStateMixin<TDateTimePicker>,
        TInputValueStateMixin<DateTime, TDateTimePicker>,
        TInputValidationStateMixin<DateTime, TDateTimePicker>,
        TTypedDateStateMixin<TDateTimePicker>,
        TPopupStateMixin<TDateTimePicker> {
  @override
  TDateTimeFormatType get formatType => TDateTimeFormatType.dateTime;

  @override
  DateTime? get firstTypedDate => widget.firstDate;

  @override
  DateTime? get lastTypedDate => widget.lastDate;

  late DateFormat dateFormat;

  int _currentTabIndex = 0;
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;

  @override
  void initState() {
    dateFormat = widget.format ?? DateFormat('MMM dd, yyyy hh:mm a');
    super.initState();
  }

  @override
  void onExternalValueChanged(DateTime? value) {
    super.onExternalValueChanged(value);
    if (currentValue != null) {
      textController.text = displayText(currentValue, dateFormat.format);
      _selectedDate = DateTime(currentValue!.year, currentValue!.month, currentValue!.day);
      _selectedTime = TimeOfDay.fromDateTime(currentValue!);
    } else {
      textController.text = '';
      _selectedDate = null;
      _selectedTime = null;
    }
  }

  void _onDateSelected(DateTime date) {
    setState(() {
      _selectedDate = date;
      // The clock already shows a time (the current one when there is no value): a date alone means that time, not "no value".
      _selectedTime ??= (currentValue ?? DateTime.now()).toTimeOfDay;
      _currentTabIndex = 1;
      rebuildPopup();
    });

    _composeAndNotifyDateTime();
  }

  void _onTimeSelected(TimeOfDay time) {
    setState(() {
      _selectedTime = time;
    });

    _composeAndNotifyDateTime();
  }

  void _composeAndNotifyDateTime() {
    if (_selectedDate != null && _selectedTime != null) {
      final DateTime composedDateTime = DateTime(
        _selectedDate!.year,
        _selectedDate!.month,
        _selectedDate!.day,
        _selectedTime!.hour,
        _selectedTime!.minute,
      );

      notifyValueChanged(composedDateTime);
      setState(() {
        textController.text = displayText(composedDateTime, dateFormat.format);
        errorsNotifier.value = [];
      });
    } else {
      notifyValueChanged(null);
      setState(() {
        textController.text = "";
      });
    }
  }

  @override
  void onTyped(DateTime? value) {
    _selectedDate = value == null ? null : DateUtils.dateOnly(value);
    _selectedTime = value == null ? null : TimeOfDay.fromDateTime(value);
  }

  void _onTabChanged(int index) {
    setState(() {
      _currentTabIndex = index;
      rebuildPopup();
    });
  }

  Widget _buildDateTab(ColorScheme colors) {
    return TCalendarPicker.single(
      value: currentValue,
      firstDate: widget.firstDate,
      lastDate: widget.lastDate,
      onChanged: _onDateSelected,
    );
  }

  Widget _buildTimeTab() {
    return TClockTimePicker(
      initialTime: _selectedTime ?? (currentValue ?? DateTime.now()).toTimeOfDay,
      onTimeChanged: _onTimeSelected,
    );
  }

  /// Wide enough for the calendar and the clock side by side, without tabs. The content sizes add the padding, the divider and the card border.
  bool get _sideBySide => MediaQuery.sizeOf(context).width >= _sideBySideMinScreenWidth;
  static const double _sideBySideMinScreenWidth = 760;
  static const double _calendarWidth = 320, _clockWidth = 260, _paneHeight = 330;

  @override
  double get contentMaxWidth => _sideBySide ? _calendarWidth + _clockWidth + 53 : 425;

  @override
  double get contentMaxHeight => _sideBySide ? _paneHeight + 28 : 392;

  @override
  Widget getContentWidget(BuildContext context) {
    final colors = context.colors;

    // Wide screens: the calendar on the left and the clock on the right, both always in view, so a date and a time are picked without
    // switching tabs.
    if (_sideBySide) {
      return Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          key: const ValueKey('date-time-picker-side-by-side'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: _calendarWidth, height: _paneHeight, child: _buildDateTab(colors)),
            Container(
              width: 1,
              height: _paneHeight,
              margin: const EdgeInsets.symmetric(horizontal: 12),
              color: colors.outlineVariant.withAlpha(90),
            ),
            SizedBox(
              width: _clockWidth,
              height: _paneHeight,
              child: TClockTimePicker(
                flat: true,
                width: _clockWidth,
                height: _paneHeight,
                initialTime: _selectedTime ?? (currentValue ?? DateTime.now()).toTimeOfDay,
                onTimeChanged: _onTimeSelected,
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
        padding: EdgeInsets.fromLTRB(6, 16, 6, 0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            TTabs(
              tabPadding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              borderColor: colors.outline,
              tabs: [
                TTab(icon: HugeIcons.strokeRoundedCalendar04, text: 'Date', isActive: _selectedDate != null, value: 0),
                TTab(icon: HugeIcons.strokeRoundedClock01, text: 'Time', value: 1),
              ],
              selectedValue: _currentTabIndex,
              onTabChanged: _onTabChanged,
            ),
            Padding(
              padding: EdgeInsets.all(10),
              child: SizedBox(
                height: 300,
                child: IndexedStack(
                  index: _currentTabIndex,
                  alignment: Alignment.center,
                  children: [
                    _buildDateTab(colors),
                    _buildTimeTab(),
                  ],
                ),
              ),
            ),
          ],
        ));
  }

  @override
  Widget build(BuildContext context) {
    return buildWithDropdownTarget(
      child: buildDateField(
        icon: TIcon.raw(HugeIcons.strokeRoundedDateTime,
            size: 16,
            color: colors.onSurfaceVariant,
            onTap: widget.disabled
                ? null
                : () {
                    setState(() => _currentTabIndex = 0);
                    showPopup(context);
                  },
            semanticLabel: 'Open date and time picker',
            semanticIdentifier: 'date-time-picker-open'),
        onClear: () {
          setState(() {
            _selectedDate = null;
            _selectedTime = null;
            _composeAndNotifyDateTime();
          });
          notifyValueChanged(null);
        },
        onOpen: () {
          setState(() {
            _currentTabIndex = 0;
          });

          showPopup(context);
        },
      ),
    );
  }
}
