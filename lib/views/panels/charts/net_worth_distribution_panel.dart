import 'package:money/data/models/account_types_enum.dart';
import 'package:money/data/models/pair_xyz_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/misc_helpers.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/views/panels/charts/breakdown_chart_helper.dart';
import 'package:money/views/panels/charts/donut_chart.dart';
import 'package:money/widgets/pure/center_message_widget.dart';
import 'package:money/widgets/widgets_domain/field_widgets_helper.dart';
import 'package:money/widgets/widgets_domain/widget_from_data.dart';

/// Today's net worth, shown in the middle of a donut grouping the accounts by kind (cash, credit, assets,
/// investment), each split by currency, or by currency, each split by kind, as [groupBy] picks; when all the accounts
/// share one currency, a slice per kind. A slice whose accounts net below zero, such as credit cards, shows in
/// stripes of its color, taking room for its amount without its sign. Clicking a legend row lists what makes it up.
class NetWorthDistributionPanel extends StatelessWidget {
  /// Creates the distribution of the listed accounts' balances, grouped by [groupBy].
  const NetWorthDistributionPanel({super.key, required this.groupBy});

  /// Whether the accounts group by kind or by currency first, when they hold several currencies.
  final DistributionGroupBy groupBy;

  @override
  Widget build(BuildContext context) {
    final List<Account> accounts = _distributionAccounts();
    final bool byCurrency = groupBy == DistributionGroupBy.currency && distributionHasSeveralCurrencies();
    final List<_Group> groups = byCurrency
        ? _groups(accounts, _currencyName, _kindName)
        : _groups(accounts, _kindName, _currencyName);
    if (groups.isEmpty) {
      return CenterMessage.noData();
    }
    // With one currency, splitting by it adds nothing: each kind is a slice of its own
    final bool split = distributionHasSeveralCurrencies();
    final List<PairXYY> slices = <PairXYY>[for (final _Group group in groups) group.slice];
    // What stands for one currency shows its flag; an "Other" folds several, so it has none
    final Set<PairXYY> currencies = Set<PairXYY>.identity()
      ..addAll(<PairXYY>[
        for (final _Group group in groups)
          if (byCurrency && group.names.length == 1) group.slice,
        for (final _Group group in groups)
          if (!byCurrency && split)
            for (int index = 0; index < group.parts.entries.length; index++)
              if (!group.parts.folded || index < group.parts.entries.length - 1) group.parts.entries[index],
      ]);
    // What is on the ring lists its accounts; an "Other" part names none, so it lists none
    final String Function(Account) outerOf = byCurrency ? _currencyName : _kindName;
    final String Function(Account) innerOf = byCurrency ? _kindName : _currencyName;
    final Map<PairXYY, List<PairXYY>> accountsOf = Map<PairXYY, List<PairXYY>>.identity();
    for (final _Group group in groups) {
      if (split) {
        for (final PairXYY part in group.parts.entries) {
          accountsOf[part] = _accountsWhere(
            accounts,
            (Account a) => group.names.contains(outerOf(a)) && innerOf(a) == part.xText,
          );
        }
      } else {
        accountsOf[group.slice] = _accountsWhere(accounts, (Account a) => group.names.contains(outerOf(a)));
      }
    }
    final TextStyle? secondary = getTextTheme(
      context,
    ).bodySmall?.copyWith(color: getColorTheme(context).onSurfaceVariant);
    return Padding(
      padding: const EdgeInsets.all(SizeForPadding.normal),
      child: DonutChart(
        side: (entries: slices, folded: groups.last.names.length > 1),
        parts: split ? <List<PairXYY>>[for (final _Group group in groups) group.parts.entries] : null,
        badgeOf: (PairXYY entry) => currencies.contains(entry) ? buildCurrencyFlag(entry.xText) : null,
        itemsOf: (PairXYY entry) => accountsOf[entry] ?? const <PairXYY>[],
        currency: Constants.defaultCurrency,
        belowZeroHatched: true,
        center: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(AppL10n.tr(AppTranslationKeys.networth), style: secondary),
            buildFieldWidgetForAmount(
              value: breakdownTotal(slices),
              align: TextAlign.center,
              style: getTextTheme(context).titleLarge,
            ),
          ],
        ),
      ),
    );
  }
}

/// Whether the listed accounts with a balance hold more than one currency, so the distribution can split by currency.
bool distributionHasSeveralCurrencies() =>
    <String>{
      for (final Account account in _distributionAccounts())
        if (!isConsideredZero(account.balance)) _currencyName(account),
    }.length >
    1;

/// The listed accounts the distribution sums; category funds are left out.
List<Account> _distributionAccounts() => <Account>[
  for (final Account account in Data().accounts.iterableList().where(Data().accounts.isListed))
    if (!account.isFakeAccount()) account,
];

/// Sums today's balance of each of [accounts], in the default currency, by the name [nameOf] gives it; each sum nets
/// its accounts. Sums of zero are left out.
List<PairXYY> _sums(Iterable<Account> accounts, String Function(Account) nameOf) {
  final Map<String, double> sums = <String, double>{};
  for (final Account account in accounts) {
    final double amount = account.toNormalized(account.balance);
    sums.update(nameOf(account), (double sum) => sum + amount, ifAbsent: () => amount);
  }
  return <PairXYY>[
    for (final MapEntry<String, double> e in sums.entries)
      if (e.value != 0) PairXYY(e.key, e.value),
  ];
}

/// Name of the kind of money [account] holds.
String _kindName(Account account) => AppL10n.tr(_kindOf(account.fieldType.value));

/// Three-letter code of the currency of [account].
String _currencyName(Account account) => account.getAccountCurrencyAsText();

/// Each of [accounts] that [belongs], with its balance in the default currency, the largest amount without its sign
/// first; balances of zero are left out.
List<PairXYY> _accountsWhere(Iterable<Account> accounts, bool Function(Account) belongs) => <PairXYY>[
  for (final Account account in accounts)
    if (!isConsideredZero(account.balance) && belongs(account))
      PairXYY(account.fieldName.value, account.toNormalized(account.balance)),
]..sort((PairXYY a, PairXYY b) => b.yValue1.abs().compareTo(a.yValue1.abs()));

/// Translation key of the kind of money an account of [type] holds: investment, assets, credit or cash.
String _kindOf(AccountType type) => switch (type) {
  AccountType.investment || AccountType.retirement => AppTranslationKeys.investment,
  AccountType.asset || AccountType.loan => AppTranslationKeys.assets,
  AccountType.credit || AccountType.creditLine => AppTranslationKeys.credit,
  _ => AppTranslationKeys.cash,
};

/// A slice of the ring, netting its parts, with the parts' sums, and the names of the outer groups it stands for:
/// one, or several for an "Other".
typedef _Group = ({PairXYY slice, BreakdownSide parts, Set<String> names});

/// [accounts] grouped by the name [outerOf] gives them, each split by the name [innerOf] gives them, above or below
/// zero, the group taking the most room on the ring first; a group whose parts all net to zero is left out, and the
/// smallest fold into one "Other (n)" so that at most [breakdownMaxEntries] remain.
List<_Group> _groups(
  List<Account> accounts,
  String Function(Account) outerOf,
  String Function(Account) innerOf,
) {
  final Map<String, List<Account>> byOuter = <String, List<Account>>{};
  for (final Account account in accounts) {
    byOuter.putIfAbsent(outerOf(account), () => <Account>[]).add(account);
  }
  final List<_Group> groups = <_Group>[
    for (final MapEntry<String, List<Account>> e in byOuter.entries)
      if (breakdownAll(_sums(e.value, innerOf)) case final BreakdownSide parts when parts.entries.isNotEmpty)
        (slice: PairXYY(e.key, breakdownTotal(parts.entries)), parts: parts, names: <String>{e.key}),
  ]..sort((_Group a, _Group b) => _room(b).compareTo(_room(a)));
  if (groups.length <= breakdownMaxEntries) {
    return groups;
  }
  final List<_Group> rest = groups.sublist(breakdownMaxEntries - 1);
  final Set<String> names = <String>{for (final _Group group in rest) ...group.names};
  final BreakdownSide parts = breakdownAll(
    _sums(accounts.where((Account a) => names.contains(outerOf(a))), innerOf),
  );
  final String other = AppL10n.tr(AppTranslationKeys.sankeyOther, params: <String, String>{'count': '${rest.length}'});
  return <_Group>[
    ...groups.take(breakdownMaxEntries - 1),
    (slice: PairXYY(other, breakdownTotal(parts.entries)), parts: parts, names: names),
  ];
}

/// Room [group] takes on the ring: the sum of its parts' amounts without their signs.
double _room(_Group group) =>
    group.parts.entries.fold(0.0, (double sum, PairXYY e) => sum + e.yValue1.abs().toDouble());
