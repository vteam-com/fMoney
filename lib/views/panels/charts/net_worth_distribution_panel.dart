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
import 'package:money/widgets/widgets_domain/widget_from_data.dart';

/// Today's net worth, shown in the middle of a donut with a slice per kind of account (cash, assets, investment), per
/// currency, or per currency of each kind, grouped by kind, as [groupBy] picks; a slice whose accounts net below
/// zero cannot be drawn, so it is listed under the donut instead.
class NetWorthDistributionPanel extends StatelessWidget {
  /// Creates the distribution of the listed accounts' balances, sliced by [groupBy].
  const NetWorthDistributionPanel({super.key, required this.groupBy});

  /// What one slice stands for: a kind of account or a currency.
  final DistributionGroupBy groupBy;

  @override
  Widget build(BuildContext context) {
    final Iterable<Account> accounts = Data().accounts.iterableList().where(Data().accounts.isListed);
    final List<PairXYY> list = netWorthDistribution(accounts, groupBy);
    final List<_KindGroup> kinds = groupBy == DistributionGroupBy.both
        ? _kindsAboveZero(accounts)
        : const <_KindGroup>[];
    final BreakdownSide side = groupBy == DistributionGroupBy.both
        ? (entries: <PairXYY>[for (final _KindGroup group in kinds) group.kind], folded: false)
        : breakdownSide(list, 1);
    if (side.entries.isEmpty) {
      return CenterMessage.noData();
    }
    // A kind's "Other" folds several currencies, so it has no flag
    final Set<PairXYY> others = <PairXYY>{
      for (final _KindGroup group in kinds)
        if (group.currencies.folded) group.currencies.entries.last,
    };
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
              parts: kinds.isEmpty
                  ? null
                  : <List<PairXYY>>[for (final _KindGroup group in kinds) group.currencies.entries],
              partBadge: (PairXYY part) => others.contains(part) ? null : buildCurrencyFlag(part.xText),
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
/// investment), by currency, or by both (named like "Cash · CAD"), as [groupBy] picks; each sum nets its accounts, so
/// the sums add up to the net worth: a credit card lowers the cash and a loan the assets. Category funds are left
/// out, and so are sums of zero.
List<PairXYY> netWorthDistribution(Iterable<Account> accounts, DistributionGroupBy groupBy) {
  final Map<String, double> sums = <String, double>{};
  for (final Account account in accounts.where((Account a) => !a.isFakeAccount())) {
    final double amount = account.toNormalized(account.balance);
    final String name = switch (groupBy) {
      DistributionGroupBy.type => AppL10n.tr(_kindOf(account.fieldType.value)),
      DistributionGroupBy.currency => account.getAccountCurrencyAsText(),
      DistributionGroupBy.both =>
        '${AppL10n.tr(_kindOf(account.fieldType.value))} · ${account.getAccountCurrencyAsText()}',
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

/// A kind of account, summed, with the sums of its currencies that make it up.
typedef _KindGroup = ({PairXYY kind, BreakdownSide currencies});

/// Each kind of account among [accounts] with its currencies whose sums are above zero, largest first; a kind's
/// amount is the sum of those currencies, so it is the total of its slices on the ring. Kinds with no currency
/// above zero are left out: their sums show in the below-zero list.
List<_KindGroup> _kindsAboveZero(Iterable<Account> accounts) {
  final Map<String, List<Account>> byKind = <String, List<Account>>{};
  for (final Account account in accounts) {
    byKind.putIfAbsent(AppL10n.tr(_kindOf(account.fieldType.value)), () => <Account>[]).add(account);
  }
  return <_KindGroup>[
    for (final MapEntry<String, List<Account>> e in byKind.entries)
      if (breakdownSide(netWorthDistribution(e.value, DistributionGroupBy.currency), 1)
          case final BreakdownSide currencies when currencies.entries.isNotEmpty)
        (kind: PairXYY(e.key, breakdownTotal(currencies.entries)), currencies: currencies),
  ]..sort((_KindGroup a, _KindGroup b) => b.kind.yValue1.compareTo(a.kind.yValue1));
}
