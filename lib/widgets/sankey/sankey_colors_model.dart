import 'dart:ui';

const Color _sankeyDarkTextColor = Color(0xFFFFFFFF);
const Color _sankeyDarkIncomeColor = Color(0xFF4B6735);
const Color _sankeyDarkExpenseColor = Color(0xFF813E3E);
const Color _sankeyDarkNetColor = Color(0xFF214F72);
const Color _sankeyLightExpenseColor = Color(0xFFC08282);
const Color _sankeyLightIncomeColor = Color(0xFF8BA16A);
const Color _sankeyLightNetColor = Color(0xFF869AAD);
const Color _sankeyLightTextColor = Color(0xFF000000);
const Color _sankeyDarkInvestmentColor = Color(0xFF2F6B66);
const Color _sankeyLightInvestmentColor = Color(0xFF7FB3AC);
const Color _sankeyDarkUncategorizedColor = Color(0xFF5C5C5C);
const Color _sankeyLightUncategorizedColor = Color(0xFFB0B0B0);

/// Represents sankey colors.
class SankeyColors {
  SankeyColors({required bool darkTheme}) {
    if (darkTheme) {
      textColor = _sankeyDarkTextColor;

      colorIncome = _sankeyDarkIncomeColor;
      colorExpense = _sankeyDarkExpenseColor;
      colorNet = _sankeyDarkNetColor;
      colorInvestment = _sankeyDarkInvestmentColor;
      colorUncategorized = _sankeyDarkUncategorizedColor;
    }
  }

  Color colorExpense = _sankeyLightExpenseColor;
  Color colorIncome = _sankeyLightIncomeColor;

  /// Color of income that comes mostly from investment or saving categories.
  Color colorInvestment = _sankeyLightInvestmentColor;
  Color colorNet = _sankeyLightNetColor;

  /// Color of the transactions that have no category.
  Color colorUncategorized = _sankeyLightUncategorizedColor;
  // default light theme color
  Color textColor = _sankeyLightTextColor;
}
