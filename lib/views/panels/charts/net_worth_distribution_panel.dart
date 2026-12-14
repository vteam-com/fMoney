import 'package:money/data/models/account_types_enum.dart';
import 'package:money/data/models/pair_xyz_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/views/panels/charts/breakdown_chart_helper.dart';
import 'package:money/views/panels/charts/donut_chart.dart';
import 'package:money/widgets/pure/center_message_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/widgets_domain/field_widgets_helper.dart';

/// Today's net worth, shown in the middle of a donut with a slice per kind of account (cash, assets, investment) or
/// per currency, as [groupBy] picks; a slice whose accounts net below zero cannot be drawn, so it is listed under the
/// donut instead.
class NetWorthDistributionPanel extends StatelessWidget {
  /// Creates the distribution of the listed accounts' balances, sliced by [groupBy].
  const NetWorthDistributionPanel({super.key, required this.groupBy});

  /// What one slice stands for: a kind of account or a currency.
  final DistributionGroupBy groupBy;

  @override
  Widget build(BuildContext context) {
    final List<PairXYY> list = netWorthDistribution(
      Data().accounts.iterableList().where(Data().accounts.isListed),
      groupBy,
    );
    final BreakdownSide side = breakdownSide(list, 1);
    if (side.entries.isEmpty) {
      return CenterMessage.noData();
    }
    final List<PairXYY> belowZero = breakdownSide(list, -1).entries;
    final TextStyle? secondary = getTextTheme(
      context,
    ).bodySmall?.copyWith(color: getColorTheme(context).onSurfaceVariant);
    return Padding(
      padding: const EdgeInsets.all(SizeForPadding.normal),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: DonutChart(
              side: side,
              currency: Constants.defaultCurrency,
              center: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(AppL10n.tr(AppTranslationKeys.networth), style: secondary),
                  buildFieldWidgetForAmount(
                    value: breakdownTotal(list),
                    align: TextAlign.center,
                    style: getTextTheme(context).titleLarge,
                  ),
                ],
              ),
            ),
          ),
          if (belowZero.isNotEmpty) ...<Widget>[
            gapNormal(),
            Text(AppL10n.tr(AppTranslationKeys.distributionBelowZero), style: secondary),
            for (final PairXYY entry in belowZero)
              Row(
                children: <Widget>[
                  Flexible(child: Text(entry.xText, overflow: TextOverflow.ellipsis)),
                  gapNormal(),
                  buildFieldWidgetForAmount(value: entry.yValue1, currency: Constants.defaultCurrency),
                ],
              ),
          ],
        ],
      ),
    );
  }
}

/// Sums today's balance of each of [accounts], in the default currency, by kind of account (cash, assets,
/// investment) or by currency, as [groupBy] picks; each sum nets its accounts, so the sums add up to the net worth: a
/// credit card lowers the cash and a loan the assets. Category funds are left out, and so are sums of zero.
List<PairXYY> netWorthDistribution(Iterable<Account> accounts, DistributionGroupBy groupBy) {
  final Map<String, double> sums = <String, double>{};
  for (final Account account in accounts.where((Account a) => !a.isFakeAccount())) {
    final double amount = account.toNormalized(account.balance);
    final String name = switch (groupBy) {
      DistributionGroupBy.type => AppL10n.tr(_kindOf(account.fieldType.value)),
      DistributionGroupBy.currency => account.getAccountCurrencyAsText(),
    };
    sums.update(name, (double sum) => sum + amount, ifAbsent: () => amount);
  }
  return <PairXYY>[
    for (final MapEntry<String, double> e in sums.entries)
      if (e.value != 0) PairXYY(e.key, e.value),
  ];
}

/// Translation key of the kind of money an account of [type] holds: investment, assets or cash.
String _kindOf(AccountType type) => switch (type) {
  AccountType.investment || AccountType.retirement => AppTranslationKeys.investment,
  AccountType.asset || AccountType.loan => AppTranslationKeys.assets,
  _ => AppTranslationKeys.cash,
};
