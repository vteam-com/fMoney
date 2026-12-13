import 'package:money/data/models/account_type_helper.dart';
import 'package:money/data/models/pair_xyz_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/currency_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/views/panels/charts/breakdown_chart_helper.dart';
import 'package:money/views/panels/charts/donut_chart.dart';
import 'package:money/widgets/pure/center_message_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';

/// Today's net worth as one donut with a slice per account type or per currency, as [groupBy] picks; a slice whose
/// accounts net below zero cannot be drawn, so it is listed under the donut instead.
class NetWorthDistributionPanel extends StatelessWidget {
  /// Creates the distribution of the listed accounts' balances, sliced by [groupBy].
  const NetWorthDistributionPanel({super.key, required this.groupBy});

  /// What one slice stands for: an account type or a currency.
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
          Text(
            '${AppL10n.tr(AppTranslationKeys.networth)}  ${_amount(breakdownTotal(list))}',
            style: getTextTheme(context).titleSmall,
          ),
          gapNormal(),
          Expanded(
            child: DonutChart(side: side, currency: Constants.defaultCurrency),
          ),
          if (belowZero.isNotEmpty) ...<Widget>[
            gapNormal(),
            Text(AppL10n.tr(AppTranslationKeys.distributionBelowZero), style: secondary),
            for (final PairXYY entry in belowZero)
              Text('${entry.xText}  ${_amount(entry.yValue1.toDouble())}', overflow: TextOverflow.ellipsis),
          ],
        ],
      ),
    );
  }

  /// [amount] formatted in the default currency.
  String _amount(double amount) => getAmountAsStringUsingCurrency(amount, iso4217code: Constants.defaultCurrency);
}

/// Sums today's balance of each of [accounts], in the default currency, by account type or by currency, as [groupBy]
/// picks; each sum nets its accounts, so the sums add up to the net worth. Category funds are left out, and so are
/// sums of zero.
List<PairXYY> netWorthDistribution(Iterable<Account> accounts, DistributionGroupBy groupBy) {
  final Map<String, double> sums = <String, double>{};
  for (final Account account in accounts.where((Account a) => !a.isFakeAccount())) {
    final double amount = account.toNormalized(account.balance);
    final String name = switch (groupBy) {
      DistributionGroupBy.type => getTypeAsText(account.fieldType.value),
      DistributionGroupBy.currency => account.getAccountCurrencyAsText(),
    };
    sums.update(name, (double sum) => sum + amount, ifAbsent: () => amount);
  }
  return <PairXYY>[
    for (final MapEntry<String, double> e in sums.entries)
      if (e.value != 0) PairXYY(e.key, e.value),
  ];
}
