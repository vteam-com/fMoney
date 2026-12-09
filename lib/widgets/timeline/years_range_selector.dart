// ignore_for_file: unnecessary_this
import 'dart:math';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/data/models/ranges_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';

const double _sliderHeight = 58;
const double _dragHandleOpacity = 0.5;
const double _dragHandleHiddenOpacity = 0;
const double _dragThresholdDivisor = 4;
const double _minimumDragButtonWidth = 162;

/// A widget that allows users to select a range of years using a slider.
class YearRangeSlider extends StatefulWidget {
  /// Creates a [YearRangeSlider].
  ///
  /// [initialRange] specifies the initial range of years.
  /// [yearRange] specifies the range of years the slider can select.
  /// [onChanged] is a callback that returns the selected range of years whenever it changes.
  const YearRangeSlider({
    super.key,
    required this.initialRange,
    required this.yearRange,
    required this.onChanged,
  });

  /// The initial range of years.
  final NumRange initialRange;

  /// A callback that returns the selected range of years whenever it changes.
  final void Function(NumRange range) onChanged;

  /// The full range of years.
  final NumRange yearRange;

  @override
  State<YearRangeSlider> createState() => _YearRangeSliderState();
}

/// State for year range slider.
class _YearRangeSliderState extends State<YearRangeSlider> {
  double _dragBottomWidth = 0;

  double _dragGesturePosition = 0;

  double _leftMarginOfBottomText = 0;

  /// The currently selected year range.
  late final NumRange _selectedYearRange = NumRange(
    min: widget.initialRange.min,
    max: widget.initialRange.max,
  );

  final double sliderEdgePadding = SizeForPadding.huge;

  @override
  Widget build(BuildContext context) {
    // If the year range is invalid, display a message.
    if (!widget.yearRange.isValid()) {
      return Text(AppL10n.tr(AppTranslationKeys.noDateRangeYet));
    }

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double visualWidthOfSlider = constraints.maxWidth - (sliderEdgePadding * 2);
        final double eachYearInPixel = visualWidthOfSlider / widget.yearRange.span;

        _updateDragBottomWidth(eachYearInPixel);
        _updateLeftMarginOfBottomText(visualWidthOfSlider, eachYearInPixel);

        return SizedBox(
          height: _sliderHeight,
          child: Stack(
            alignment: AlignmentDirectional.bottomStart,
            children: <Widget>[
              RangeSlider(
                min: widget.yearRange.min.toDouble(),
                max: widget.yearRange.max.toDouble(),
                values: RangeValues(
                  _selectedYearRange.min.toDouble(),
                  _selectedYearRange.max.toDouble(),
                ),
                labels: RangeLabels(
                  _selectedYearRange.min.toString(),
                  _selectedYearRange.max.toString(),
                ),
                // One stop per year: a range of n years has n - 1 steps.
                divisions: widget.yearRange.span > 1 ? widget.yearRange.span.toInt() - 1 : null,
                onChanged: (RangeValues values) {
                  setState(() {
                    _selectedYearRange.update(
                      values.start.round(),
                      values.end.round(),
                    );
                    widget.onChanged(_selectedYearRange);
                  });
                },
              ),
              GestureDetector(
                onHorizontalDragUpdate: (DragUpdateDetails details) {
                  setState(() {
                    _handleDragUpdate(details, constraints.maxWidth);
                    widget.onChanged(_selectedYearRange);
                  });
                },
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: sliderEdgePadding),
                  child: _buildDragButton(context),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Builds the drag button that displays the selected year range and allows dragging.
  ///
  /// [context] is the build context used to retrieve theme information.
  Widget _buildDragButton(BuildContext context) {
    final String spanAsText = getSingularPluralText(
      _selectedYearRange.span.toString(),
      _selectedYearRange.span.toInt(),
      AppL10n.tr(AppTranslationKeys.yearUnit),
      AppL10n.tr(AppTranslationKeys.yearsUnit),
    );
    final bool canBeDragged =
        _selectedYearRange.min != widget.yearRange.min || _selectedYearRange.max != widget.yearRange.max;
    final Color textColor = getColorTheme(context).primary;

    return Container(
      width: _dragBottomWidth,
      margin: EdgeInsets.only(left: _leftMarginOfBottomText),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Text(
            _selectedYearRange.min.toString(),
            style: TextStyle(fontSize: SizeForText.small, color: textColor),
          ),
          Opacity(
            opacity: canBeDragged ? _dragHandleOpacity : _dragHandleHiddenOpacity,
            child: Icon(CupertinoIcons.line_horizontal_3, color: textColor),
          ),
          Text(
            spanAsText,
            style: TextStyle(fontSize: SizeForText.small, color: textColor),
          ),
          Opacity(
            opacity: canBeDragged ? _dragHandleOpacity : _dragHandleHiddenOpacity,
            child: Icon(CupertinoIcons.line_horizontal_3, color: textColor),
          ),
          Text(
            _selectedYearRange.max.toString(),
            style: TextStyle(fontSize: SizeForText.small, color: textColor),
          ),
        ],
      ),
    );
  }

  /// Updates the selected range when the drag gesture exceeds a movement threshold.
  void _handleDragUpdate(DragUpdateDetails details, double maxWidth) {
    _dragGesturePosition += details.primaryDelta!;
    final double thresholdForMovingToNextPosition = maxWidth / widget.yearRange.span / _dragThresholdDivisor;

    if (_dragGesturePosition >= thresholdForMovingToNextPosition) {
      _dragGesturePosition = 0;
      _selectedYearRange.increment(widget.yearRange.max.toInt());
    } else if (_dragGesturePosition <= -thresholdForMovingToNextPosition) {
      _dragGesturePosition = 0;
      _selectedYearRange.decrement(widget.yearRange.min.toInt());
    }
  }

  void _updateDragBottomWidth(double eachYearInPixel) {
    _dragBottomWidth = max(
      _selectedYearRange.span * eachYearInPixel,
      _minimumDragButtonWidth,
    );
  }

  /// Updates the left margin so the drag label stays within the visible slider width.
  void _updateLeftMarginOfBottomText(
    double visualWidthOfSlider,
    double eachYearInPixel,
  ) {
    final double selectedYearPositionInPixel = (_selectedYearRange.min - widget.yearRange.min) * eachYearInPixel;
    _leftMarginOfBottomText = min(
      selectedYearPositionInPixel,
      visualWidthOfSlider - _dragBottomWidth,
    );
    _leftMarginOfBottomText = max(0, _leftMarginOfBottomText);
  }
}
