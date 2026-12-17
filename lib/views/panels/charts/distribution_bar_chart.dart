import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/helpers/amount_model.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/helpers/string_helper.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/presentation/entity_widgets/category_widgets_helper.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/widgets_domain/widget_from_data.dart';

const int _zeroInt = 0;
const int _percentageScale = 100;
const double _zeroDouble = 0.0;
const double _fullOpacity = 1.0;
const double _emptyOpacity = 0.0;
const double _barHeight = 20.0;
const double _segmentGap = 1.0;
const int _detailFlex = 2;

/// Represents distribution.
class Distribution {
  Distribution({required this.category, required this.amount});

  final double amount;
  final Category category;

  double percentage = 0;
}

/// A stateful widget for distribution bar.
class DistributionBar extends StatefulWidget {
  const DistributionBar({required this.segments, super.key});

  final List<Distribution> segments;

  /// Creates state for the distribution bar.
  @override
  State<DistributionBar> createState() => _DistributionBarState();
}

class _DistributionBarState extends State<DistributionBar> {
  final List<Widget> detailRowWidgets = <Widget>[];
  final List<Widget> segmentWidgets = <Widget>[];

  /// Builds the distribution bar and details list.
  @override
  Widget build(BuildContext context) {
    detailRowWidgets.clear();
    segmentWidgets.clear();

    final double sum = widget.segments.fold(
      _zeroDouble,
      (double previousValue, Distribution element) => previousValue + element.amount.abs(),
    );
    if (sum > _zeroDouble) {
      for (final Distribution segment in widget.segments) {
        segment.percentage = segment.amount.abs() / sum;
      }
    }
    // Sort descending by percentage
    widget.segments.sort(
      (Distribution a, Distribution b) => b.percentage.compareTo(a.percentage),
    );

    _buildWidgets(context);

    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        _buildHorizontalBar(),
        gapMedium(),
        _buildRowOfDetails(),
      ],
    );
  }

  /// Builds a single detail row showing category name, amount, and recurring toggle.
  Widget _buildDetailRow(
    BuildContext _,
    Category category,
    double value,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        gapMedium(),
        Expanded(flex: _detailFlex, child: buildCategoryColorAndNameWidget(category)),
        Expanded(
          child: WidgetFromData(amountModel: AmountModel(amount: value)),
        ),
        Opacity(
          opacity: category.isExpense ? _fullOpacity : _emptyOpacity,
          child: CupertinoCheckbox(
            value: category.isRecurring,
            activeColor: Theme.of(context).colorScheme.primary,
            checkColor: Theme.of(context).colorScheme.onPrimary,
            onChanged: (bool? value) {
              if (category.isExpense) {
                setState(() {
                  category.mutateField(
                    SharedStrings.fieldType,
                    value == true ? CategoryType.recurringExpense.index : CategoryType.expense.index,
                    true,
                  );
                });
              }
            },
          ),
        ),
      ],
    );
  }

  /// Builds the horizontal stacked bar representing category percentages.
  Widget _buildHorizontalBar() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(SizeForRadius.small), // Radius for rounded ends
      child: SizedBox(
        height: _barHeight,
        child: Row(children: segmentWidgets),
      ),
    );
  }

  /// Builds the list of detail rows under the horizontal bar.
  Widget _buildRowOfDetails() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: detailRowWidgets,
    );
  }

  /// Builds the segment widgets and detail rows for the current segments.
  void _buildWidgets(BuildContext context) {
    for (final Distribution segment in widget.segments) {
      Color backgroundColorOfSegment = segment.category.getColorOrAncestorsColor();
      Color foregroundColorOfSegment = contrastColor(backgroundColorOfSegment);

      if (backgroundColorOfSegment.a == 0) {
        backgroundColorOfSegment = getColorTheme(context).surfaceContainerHighest;
        foregroundColorOfSegment = getColorTheme(context).onSurfaceVariant;
      }

      segmentWidgets.add(
        Expanded(
          // use the percentage to determine the relative width
          flex: (segment.percentage * _percentageScale).toInt().abs(),
          child: Tooltip(
            message: segment.category.fieldName.value,
            child: Container(
              alignment: Alignment.center,
              color: backgroundColorOfSegment,
              margin: EdgeInsets.only(
                right: segment == widget.segments.last ? _zeroDouble : _segmentGap,
              ),
              child: _builtSegmentOverlayText(
                segment.percentage,
                foregroundColorOfSegment,
              ),
            ),
          ),
        ),
      );

      detailRowWidgets.add(
        _buildDetailRow(context, segment.category, segment.amount),
      );
    }
  }

  /// Builds the percentage overlay text for a segment.
  Widget _builtSegmentOverlayText(double percentage, Color color) {
    final int value = (percentage * _percentageScale).toInt();
    if (value <= _zeroInt) {
      return const SizedBox();
    }
    return Text(
      formatPercent(percentage),
      softWrap: false,
      overflow: TextOverflow.clip,
      style: TextStyle(color: color, fontSize: SizeForText.tiny),
    );
  }
}
