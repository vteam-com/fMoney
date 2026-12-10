// ignore: fcheck_dead_code
// Dead code: isSell, the counterpart of isBuy, kept for parity and covered by tests.
import 'package:material_ui/material_ui.dart';
import 'package:money/data/models/ranges_model.dart';
import 'package:money/widgets/pure/theme_custom_model.dart';

/// Represents chart event.
class ChartEvent {
  ChartEvent({
    required this.dates,
    required this.amount,
    required this.quantity,
    required this.description,
    required this.colorBasedOnQuantity,
    this.color,
  });

  final double amount;
  final Color? color;
  final bool colorBasedOnQuantity;
  final DateRange dates;
  final String description;
  final double quantity;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! ChartEvent) {
      return false;
    }

    return dates == other.dates &&
        amount == other.amount &&
        quantity == other.quantity &&
        description == other.description;
  }

  @override
  int get hashCode => Object.hash(dates, amount, quantity, description);

  /// Returns the display color based on buy/sell or amount sign.
  ///
  /// Uses [theme]'s quantity colors, as the quantity widget does: a buy
  /// (positive quantity) or a positive amount uses quantityPositive, a sell or
  /// a negative amount uses quantityNegative, and zero uses disabled.
  Color colorToUse(MoneyThemeData theme) {
    if (this.color == null) {
      return colorBasedOnQuantity
          ? (quantity == 0 ? theme.disabled : (isBuy ? theme.quantityPositive : theme.quantityNegative))
          : (amount == 0 ? theme.disabled : (amount.isNegative ? theme.quantityNegative : theme.quantityPositive));
    }
    return this.color!;
  }

  /// True if this event represents a buy (positive quantity).
  bool get isBuy => quantity > 0;

  /// True if this event represents a sell (negative quantity).
  bool get isSell => quantity < 0;
}
