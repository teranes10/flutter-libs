import 'dart:math' as math;
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:te_widgets/te_widgets.dart';

/// A clock-face time picker widget.
///
/// `TClockTimePicker` provides a visual clock interface for selecting hours and minutes.
/// It supports both 12-hour and 24-hour formats (implicitly handled by TimeOfDay) and
/// adjusts layout based on orientation.
class TClockTimePicker extends StatefulWidget {
  /// The initial time to display.
  final TimeOfDay initialTime;

  /// Callback fired when the time changes.
  final ValueChanged<TimeOfDay> onTimeChanged;

  /// Optional width constraint.
  final double? width;

  /// Optional height constraint.
  final double? height;

  /// One flat row above the dial (`HH : MM  AM|PM`) whatever the orientation, sized to [width] / [height]: for the clock sitting beside a
  /// calendar (the date-time picker on a wide screen).
  final bool flat;

  /// Creates a clock time picker.
  const TClockTimePicker({
    super.key,
    required this.initialTime,
    required this.onTimeChanged,
    this.width,
    this.height,
    this.flat = false,
  });

  @override
  State<TClockTimePicker> createState() => _TClockTimePickerState();
}

class _TClockTimePickerState extends State<TClockTimePicker> {
  late TimeOfDay _selectedTime;

  bool get _glass => TGlassStyle.resolve(context) != null;
  _Mode _mode = _Mode.hour;

  @override
  void initState() {
    super.initState();
    _selectedTime = widget.initialTime;
  }

  /// The host may change the time while the clock is shown (a new value from outside, another date picked): follow it.
  @override
  void didUpdateWidget(covariant TClockTimePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTime != oldWidget.initialTime && widget.initialTime != _selectedTime) {
      _selectedTime = widget.initialTime;
    }
  }

  void _handleTimeChanged(TimeOfDay time) {
    setState(() {
      _selectedTime = time;
    });
    widget.onTimeChanged(time);
  }

  void _togglePeriod() {
    final int newHour = _selectedTime.hour < 12 ? _selectedTime.hour + 12 : _selectedTime.hour - 12;
    _handleTimeChanged(_selectedTime.replacing(hour: newHour));
  }

  /// Hour, minute and AM/PM in one compact row; AM/PM is one button that flips on a tap.
  Widget _buildFlatTimeDisplay(ColorScheme colors) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildModeButton(colors, _selectedTime.hourOfPeriod.toString().padLeft(2, '0'), _Mode.hour, fontSize: 22),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4),
          child: Text(':', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w500)),
        ),
        _buildModeButton(colors, _selectedTime.minute.toString().padLeft(2, '0'), _Mode.minute, fontSize: 22),
        const SizedBox(width: 10),
        _buildPeriodButton(colors, fontSize: 15),
      ],
    );
  }

  Widget _buildModeButton(ColorScheme colors, String text, _Mode mode, {double fontSize = 30}) {
    final bool isSelected = _mode == mode;
    return InkWell(
      onTap: () {
        setState(() => _mode = mode);
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: fontSize < 30 ? 10 : 16, vertical: 4),
        // Glass: an unselected box is a light tint over the glass pane, not an opaque surface slab.
        decoration: BoxDecoration(
            color: isSelected ? colors.primary : (_glass ? colors.onSurface.withAlpha(18) : colors.surface),
            borderRadius: BorderRadius.circular(8)),
        child: Text(text,
            style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w500, color: isSelected ? colors.onPrimary : colors.onSurface)),
      ),
    );
  }

  Widget _buildPeriodButton(ColorScheme colors, {double fontSize = 20}) {
    return InkWell(
      key: const ValueKey('clock-period'),
      onTap: _togglePeriod,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: fontSize < 20 ? 10 : 16, vertical: 8),
        decoration: BoxDecoration(border: Border.all(color: colors.outline), borderRadius: BorderRadius.circular(8)),
        child: Text(
          _selectedTime.period == DayPeriod.am ? 'AM' : 'PM',
          style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.bold, color: colors.onSurface),
        ),
      ),
    );
  }

  bool _shouldUseLandscapeLayout() {
    if (widget.flat) return false;
    // If width and height are provided, use them to determine orientation
    if (widget.width != null && widget.height != null) {
      return widget.width! > widget.height!;
    }

    // Fall back to MediaQuery orientation
    final Size screenSize = MediaQuery.of(context).size;
    return screenSize.width > screenSize.height;
  }

  double _calculateDialSize() {
    final Size screenSize = MediaQuery.of(context).size;
    final bool useLandscapeLayout = _shouldUseLandscapeLayout();

    double availableWidth = widget.width ?? screenSize.width;
    double availableHeight = widget.height ?? screenSize.height;

    double dialSize;

    if (widget.flat) {
      dialSize = math.min(availableWidth - 16, availableHeight - 72); // the flat row + gap above
      return dialSize.clamp(160.0, 220.0); // beside a calendar: kept compact
    } else if (useLandscapeLayout) {
      // In landscape: account for time display width (~200px) + padding
      double timeDisplayWidth = 200;
      double maxDialWidth = availableWidth - timeDisplayWidth - 64; // 64 for padding
      double maxDialHeight = availableHeight - 40; // 40 for top/bottom padding
      dialSize = math.min(maxDialWidth, maxDialHeight);
    } else {
      // In portrait: account for time display height (~60px) + padding
      double timeDisplayHeight = 60;
      double maxDialWidth = availableWidth - 40; // 40 for left/right padding
      double maxDialHeight = availableHeight - timeDisplayHeight - 64; // 64 for padding
      dialSize = math.min(maxDialWidth, maxDialHeight);
    }

    // Ensure reasonable bounds
    dialSize = math.max(dialSize, 180); // Minimum size
    dialSize = math.min(dialSize, 320); // Maximum size

    return dialSize;
  }

  Widget _buildLandscapeTimeDisplay(ColorScheme colors) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Hour and minute in one row
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildModeButton(colors, _selectedTime.hourOfPeriod.toString().padLeft(2, '0'), _Mode.hour),
            const SizedBox(width: 8),
            const Text(':', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w500)),
            const SizedBox(width: 8),
            _buildModeButton(colors, _selectedTime.minute.toString().padLeft(2, '0'), _Mode.minute),
          ],
        ),
        const SizedBox(height: 16),
        // AM/PM centered below
        _buildPeriodButton(colors),
      ],
    );
  }

  Widget _buildPortraitTimeDisplay(ColorScheme colors) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double availableWidth = constraints.maxWidth > 0 ? constraints.maxWidth : (widget.width ?? MediaQuery.of(context).size.width);

        // Check if we need to wrap - be more conservative with space
        // Full row needs ~280px, hour:minute needs ~180px
        final bool shouldWrapAll = availableWidth < 280;
        final bool shouldWrapTime = availableWidth < 180;

        if (shouldWrapTime) {
          // Very small screen - stack everything vertically
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildModeButton(colors, _selectedTime.hourOfPeriod.toString().padLeft(2, '0'), _Mode.hour),
              const SizedBox(height: 8),
              const Text(':', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              _buildModeButton(colors, _selectedTime.minute.toString().padLeft(2, '0'), _Mode.minute),
              const SizedBox(height: 12),
              _buildPeriodButton(colors),
            ],
          );
        } else if (shouldWrapAll) {
          // Medium space - hour:minute together, AM/PM below
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildModeButton(colors, _selectedTime.hourOfPeriod.toString().padLeft(2, '0'), _Mode.hour),
                  const SizedBox(width: 8),
                  const Text(':', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  const SizedBox(width: 8),
                  _buildModeButton(colors, _selectedTime.minute.toString().padLeft(2, '0'), _Mode.minute),
                ],
              ),
              const SizedBox(height: 12),
              _buildPeriodButton(colors),
            ],
          );
        } else {
          // Enough space - everything in one row
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildModeButton(colors, _selectedTime.hourOfPeriod.toString().padLeft(2, '0'), _Mode.hour),
              const SizedBox(width: 8),
              const Text(':', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(width: 8),
              _buildModeButton(colors, _selectedTime.minute.toString().padLeft(2, '0'), _Mode.minute),
              const SizedBox(width: 8),
              _buildPeriodButton(colors),
            ],
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bool useLandscapeLayout = _shouldUseLandscapeLayout();
    final double dialSize = _calculateDialSize();
    final Widget timeDisplay = widget.flat
        ? _buildFlatTimeDisplay(colors)
        : useLandscapeLayout
            ? _buildLandscapeTimeDisplay(colors)
            : _buildPortraitTimeDisplay(colors);

    final Widget dial = SizedBox(
      width: dialSize,
      height: dialSize,
      child: _Dial(
        selectedTime: _selectedTime,
        mode: _mode,
        onChanged: _handleTimeChanged,
        onModeChanged: (mode) => setState(() => _mode = mode),
      ),
    );

    if (useLandscapeLayout) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          timeDisplay,
          const SizedBox(width: 32),
          Flexible(child: dial),
        ],
      );
    } else {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          timeDisplay,
          SizedBox(height: widget.flat ? 16 : 32),
          Flexible(child: dial),
        ],
      );
    }
  }
}

const double _kTwoPi = 2 * math.pi;
const double _kDialPadding = 28;

enum _Mode { hour, minute }

class _TappableLabel {
  _TappableLabel({
    required this.value,
    required this.painter,
    required this.onTap,
  });

  final int value;
  final TextPainter painter;
  final VoidCallback onTap;
}

class _DialPainter extends CustomPainter {
  _DialPainter({
    required this.labels,
    required this.selectedLabels,
    required this.background,
    required this.handColor,
    required this.dotColor,
    required this.theta,
    required this.mode,
    required this.selectedTime,
  });

  final List<_TappableLabel> labels;
  final List<_TappableLabel> selectedLabels;
  final Color handColor;
  final Color dotColor;
  final Color background;
  final double theta;
  final _Mode mode;
  final TimeOfDay selectedTime;

  @override
  void paint(Canvas canvas, Size size) {
    final double dialRadius = size.shortestSide / 2;
    final double labelRadius = dialRadius - _kDialPadding;
    final Offset center = Offset(size.width / 2, size.height / 2);

    // Draw background circle
    canvas.drawCircle(center, dialRadius, Paint()..color = background);

    // Paint labels
    if (labels.isNotEmpty) {
      final double labelThetaIncrement = -_kTwoPi / labels.length;
      double labelTheta = math.pi / 2;

      for (final label in labels) {
        final Offset labelOffset = Offset(-label.painter.width / 2, -label.painter.height / 2);
        final Offset labelPosition = center +
            Offset(
              labelRadius * math.cos(labelTheta),
              -labelRadius * math.sin(labelTheta),
            );
        label.painter.paint(canvas, labelPosition + labelOffset);
        labelTheta += labelThetaIncrement;
      }
    }

    // Draw hand and main dot
    final Paint selectorPaint = Paint()..color = handColor;
    final Offset handEnd = center +
        Offset(
          labelRadius * math.cos(theta),
          -labelRadius * math.sin(theta),
        );

    canvas.drawCircle(center, 6, selectorPaint);
    canvas.drawCircle(handEnd, 16, selectorPaint);
    selectorPaint.strokeWidth = 3;
    canvas.drawLine(center, handEnd, selectorPaint);

    // Draw intermediate dots for minute mode
    if (mode == _Mode.minute) {
      _drawIntermediateDots(canvas, center, labelRadius, selectorPaint);
    }

    // Draw selected labels
    final Rect focusedRect = Rect.fromCircle(center: handEnd, radius: 16);
    canvas.save();
    canvas.clipPath(Path()..addOval(focusedRect));

    if (selectedLabels.isNotEmpty) {
      final double labelThetaIncrement = -_kTwoPi / selectedLabels.length;
      double labelTheta = math.pi / 2;

      for (final label in selectedLabels) {
        final Offset labelOffset = Offset(-label.painter.width / 2, -label.painter.height / 2);
        final Offset labelPosition = center +
            Offset(
              labelRadius * math.cos(labelTheta),
              -labelRadius * math.sin(labelTheta),
            );
        label.painter.paint(canvas, labelPosition + labelOffset);
        labelTheta += labelThetaIncrement;
      }
    }
    canvas.restore();
  }

  void _drawIntermediateDots(Canvas canvas, Offset center, double labelRadius, Paint paint) {
    // Only draw dots for the currently selected minute if it's not on a 5-minute mark
    if (selectedTime.minute % 5 != 0) {
      final Paint dotPaint = Paint()..color = dotColor;
      final double selectedMinuteTheta = math.pi / 2 - (selectedTime.minute / 60) * _kTwoPi;
      final Offset selectedDotPosition = center +
          Offset(
            labelRadius * math.cos(selectedMinuteTheta),
            -labelRadius * math.sin(selectedMinuteTheta),
          );
      canvas.drawCircle(selectedDotPosition, 2, dotPaint);
    }
  }

  @override
  bool shouldRepaint(_DialPainter oldPainter) {
    return oldPainter.theta != theta || oldPainter.labels != labels || oldPainter.mode != mode || oldPainter.selectedTime != selectedTime;
  }
}

class _Dial extends StatefulWidget {
  const _Dial({
    required this.selectedTime,
    required this.mode,
    required this.onChanged,
    this.onModeChanged,
  });

  final TimeOfDay selectedTime;
  final _Mode mode;
  final ValueChanged<TimeOfDay> onChanged;
  final ValueChanged<_Mode>? onModeChanged;

  @override
  _DialState createState() => _DialState();
}

class _DialState extends State<_Dial> {
  double _getThetaForTime(TimeOfDay time) {
    final double fraction = switch (widget.mode) {
      _Mode.hour => (time.hourOfPeriod / 12) % 1,
      _Mode.minute => (time.minute / 60) % 1,
    };
    return (math.pi / 2 - fraction * _kTwoPi) % _kTwoPi;
  }

  TimeOfDay _getTimeForTheta(double theta, {bool roundMinutes = false}) {
    final double fraction = (0.25 - (theta % _kTwoPi) / _kTwoPi) % 1;
    switch (widget.mode) {
      case _Mode.hour:
        int newHour = (fraction * 12).round() % 12;
        if (newHour == 0) newHour = 12;
        newHour = newHour + (widget.selectedTime.period == DayPeriod.pm ? 12 : 0);
        if (newHour == 24) newHour = 12;
        if (newHour > 12 && widget.selectedTime.period == DayPeriod.am) newHour -= 12;
        return widget.selectedTime.replacing(hour: newHour);
      case _Mode.minute:
        int minute = (fraction * 60).round() % 60;
        if (roundMinutes) {
          minute = ((minute + 2) ~/ 5) * 5 % 60; // Round to nearest 5 minutes
        }
        return widget.selectedTime.replacing(minute: minute);
    }
  }

  void _updateFromPan(Offset position, Size size, {bool roundMinutes = false}) {
    final Offset center = size.center(Offset.zero);
    final Offset offset = position - center;
    final double angle = (math.atan2(offset.dx, offset.dy) - math.pi / 2) % _kTwoPi;

    final TimeOfDay newTime = _getTimeForTheta(angle, roundMinutes: roundMinutes);
    if (newTime != widget.selectedTime) {
      widget.onChanged(newTime);
    }
  }

  void _handlePanStart(DragStartDetails details) {
    final RenderBox box = context.findRenderObject() as RenderBox;
    final Offset position = box.globalToLocal(details.globalPosition);
    _updateFromPan(position, box.size);
  }

  void _handlePanUpdate(DragUpdateDetails details) {
    final RenderBox box = context.findRenderObject() as RenderBox;
    final Offset position = box.globalToLocal(details.globalPosition);
    _updateFromPan(position, box.size); // Allow precise dragging during pan
  }

  void _handlePanEnd(DragEndDetails details) {
    // Auto-switch to next mode after selection
    if (widget.mode == _Mode.hour) {
      widget.onModeChanged?.call(_Mode.minute);
    }
  }

  void _handleTapUp(TapUpDetails details) {
    // An accessibility "tap" (e.g. a click on the web with semantics on) reports the dial's CENTRE, which has no angle: it would always pick
    // 6 o'clock / :30. Only a real pointer position means anything here.
    if (details.kind == PointerDeviceKind.unknown) return;
    final RenderBox box = context.findRenderObject() as RenderBox;
    final Offset position = box.globalToLocal(details.globalPosition);
    _updateFromPan(position, box.size, roundMinutes: true); // Round to nearest increment on tap

    // Auto-switch to next mode after selection
    if (widget.mode == _Mode.hour) {
      widget.onModeChanged?.call(_Mode.minute);
    }
  }

  _TappableLabel _buildLabel(ColorScheme colors, int value, String text, bool selected) {
    return _TappableLabel(
      value: value,
      painter: TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontSize: 16,
            color: selected ? colors.onPrimary : colors.onSurface,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(),
      onTap: () {
        TimeOfDay newTime;
        if (widget.mode == _Mode.hour) {
          int hourValue = value;
          if (hourValue == 12) hourValue = 0;
          hourValue += (widget.selectedTime.period == DayPeriod.pm ? 12 : 0);
          if (hourValue == 12 && widget.selectedTime.period == DayPeriod.am) hourValue = 0;
          if (hourValue == 24) hourValue = 12;
          newTime = widget.selectedTime.replacing(hour: hourValue == 0 ? 12 : hourValue);
        } else {
          newTime = widget.selectedTime.replacing(minute: value);
        }
        widget.onChanged(newTime);

        // Auto-switch to next mode after selection
        if (widget.mode == _Mode.hour) {
          widget.onModeChanged?.call(_Mode.minute);
        }
      },
    );
  }

  List<_TappableLabel> _buildHourLabels(ColorScheme colors, bool selected) {
    return List.generate(12, (i) {
      final int hour = i == 0 ? 12 : i;
      return _buildLabel(colors, hour, hour.toString(), selected);
    });
  }

  List<_TappableLabel> _buildMinuteLabels(ColorScheme colors, bool selected) {
    return List.generate(12, (i) {
      final int minute = i * 5;
      return _buildLabel(colors, minute, minute.toString().padLeft(2, '0'), selected);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final List<_TappableLabel> labels = widget.mode == _Mode.hour ? _buildHourLabels(colors, false) : _buildMinuteLabels(colors, false);
    final List<_TappableLabel> selectedLabels =
        widget.mode == _Mode.hour ? _buildHourLabels(colors, true) : _buildMinuteLabels(colors, true);

    final bool glass = TGlassStyle.resolve(context) != null;
    return GestureDetector(
      // The dial reads WHERE it was touched. Kept out of the semantics tree so a click with semantics on (the web) reaches it as a pointer
      // event with its position, not as a semantic tap at the centre.
      excludeFromSemantics: true,
      onPanStart: _handlePanStart,
      onPanUpdate: _handlePanUpdate,
      onPanEnd: _handlePanEnd,
      onTapUp: _handleTapUp,
      child: CustomPaint(
        painter: _DialPainter(
          labels: labels,
          selectedLabels: selectedLabels,
          // Glass: a light tint so the pane shows through, like the rest of the popup.
          background: glass ? colors.onSurface.withAlpha(18) : colors.surface,
          handColor: colors.primary,
          dotColor: colors.onPrimary,
          theta: _getThetaForTime(widget.selectedTime),
          mode: widget.mode,
          selectedTime: widget.selectedTime,
        ),
        child: Container(),
      ),
    );
  }
}
