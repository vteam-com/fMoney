import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/data/models/field_filter_model.dart';
import 'package:money/data/models/field_filters_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/payee_entity.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/presentation/dialogs/mutate_money_object_dialog.dart';
import 'package:money/widgets/components/popup_menu_icon_button.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';
import 'package:money/widgets/state/navigation_controller.dart';
import 'package:money/widgets/state/preferences_controller.dart';
import 'package:url_launcher/url_launcher.dart';

/// Represents menu entry.
class MenuEntry {
  MenuEntry({required this.icon, required this.title, required this.onPressed});

  factory MenuEntry.customAction({
    required IconData icon,
    required String text,
    required void Function() onPressed,
  }) {
    return MenuEntry(icon: icon, title: text, onPressed: onPressed);
  }

  factory MenuEntry.editCategory({
    required Category category,
    Function? onApplyChange,
  }) {
    return MenuEntry(
      icon: CupertinoIcons.pencil,
      title: '${AppL10n.tr(AppTranslationKeys.edit)} ${AppL10n.tr(AppTranslationKeys.category)}',
      onPressed: () async {
        myShowDialogAndActionsForMoneyObject(
          title: '${AppL10n.tr(AppTranslationKeys.edit)} ${category.name}',
          moneyObject: category,
          onApplyChange: () {
            onApplyChange?.call();
          },
        );
      },
    );
  }

  factory MenuEntry.toAccounts({required int accountId}) {
    return MenuEntry(
      icon: ViewId.viewAccounts.getIconData(),
      title: AppL10n.tr(AppTranslationKeys.navAccounts),
      onPressed: () {
        // Prepare the Account view to show only the selected account
        final Account? accountInstance = Data().accounts.get(accountId);
        if (accountInstance != null) {
          NavigationController.to.jumpToView(
            viewId: ViewId.viewAccounts,
            selectedId: accountId,
            textFilter: '',
            columnFilters: null,
          );

          if (accountInstance.isClosed()) {
            // we must show closed account in order to reveal this requested account selection
            if (PreferenceController.to.includeClosedAccounts == false) {
              PreferenceController.to.includeClosedAccounts = true;
            }
          }
        }
      },
    );
  }

  /// Jumps to the Accounts view on the account of [transaction], its side panel open on its transactions with
  /// [transaction] selected, which the list scrolls into view.
  factory MenuEntry.toAccountTransaction({required Transaction transaction}) {
    final MenuEntry toAccount = MenuEntry.toAccounts(accountId: transaction.fieldAccountId.value);
    return MenuEntry(
      icon: toAccount.icon,
      title: toAccount.title,
      onPressed: () {
        final PreferenceController preferences = PreferenceController.to;
        unawaited(
          preferences.setInt(
            ViewId.viewAccounts.getViewPreferenceId(settingKeySidePanel + settingKeySelectedListItemId),
            transaction.uniqueId,
          ),
        );
        preferences.selectedSidePanelTabId = SidePanelSubViewEnum.transactions;
        preferences.isSidePanelExpanded = true;
        toAccount.onPressed();
      },
    );
  }

  factory MenuEntry.toCategory({required Category category}) => MenuEntry.toCategoryId(category.uniqueId);

  /// Jumps to the Categories view, selecting the category of id [categoryId].
  factory MenuEntry.toCategoryId(int categoryId) {
    return MenuEntry(
      icon: ViewId.viewCategories.getIconData(),
      title: AppL10n.tr(AppTranslationKeys.navCategories),
      onPressed: () {
        NavigationController.to.jumpToView(
          viewId: ViewId.viewCategories,
          selectedId: categoryId,
        );
      },
    );
  }

  factory MenuEntry.toInvestments({
    String symbol = '',
    String accountName = '',
  }) {
    final List<FieldFilter> filters = <FieldFilter>[];

    if (symbol.isNotEmpty) {
      filters.add(
        FieldFilter(
          fieldName: SharedStrings.investmentFieldSymbol,
          strings: <String>[symbol],
        ),
      );
    }
    if (accountName.isNotEmpty) {
      filters.add(
        FieldFilter(
          fieldName: SharedStrings.investmentFieldAccount,
          strings: <String>[accountName],
        ),
      );
    }

    // Jump to Stock view
    return MenuEntry(
      icon: ViewId.viewInvestments.getIconData(),
      title: AppL10n.tr(AppTranslationKeys.navInvestments),
      onPressed: () {
        NavigationController.to.jumpToView(
          viewId: ViewId.viewInvestments,
          selectedId: -1,
          textFilter: '',
          columnFilters: FieldFilters(filters),
        );
      },
    );
  }

  /// Jumps to the Payees view with the payee [payeeId] selected.
  factory MenuEntry.toPayee({required int payeeId}) {
    return MenuEntry(
      icon: ViewId.viewPayees.getIconData(),
      title: AppL10n.tr(AppTranslationKeys.navPayees),
      onPressed: () {
        NavigationController.to.jumpToView(
          viewId: ViewId.viewPayees,
          selectedId: payeeId,
          textFilter: '',
          columnFilters: null,
        );
      },
    );
  }

  factory MenuEntry.toStocks({String symbol = ''}) {
    final List<FieldFilter> filters = <FieldFilter>[
      if (symbol.isNotEmpty)
        FieldFilter(
          fieldName: SharedDomainStrings.domainString131,
          strings: <String>[symbol],
        ),
    ];

    // Jump to Stock view
    return MenuEntry(
      icon: ViewId.viewStocks.getIconData(),
      title: AppL10n.tr(AppTranslationKeys.navStocks),
      onPressed: () {
        NavigationController.to.jumpToView(
          viewId: ViewId.viewStocks,
          selectedId: -1,
          columnFilters: FieldFilters(filters),
          textFilter: '',
        );
      },
    );
  }

  factory MenuEntry.toTransactions({
    required int transactionId,
    FieldFilters? filters,
    String filterText = '',
  }) {
    return MenuEntry(
      icon: ViewId.viewTransactions.getIconData(),
      title: AppL10n.tr(AppTranslationKeys.navTransactions),
      onPressed: () {
        // Prepare the Transaction view Filter to show only the selected account
        NavigationController.to.jumpToView(
          viewId: ViewId.viewTransactions,
          selectedId: transactionId,
          columnFilters: filters,
          textFilter: filterText,
        );
      },
    );
  }

  /// Jumps to the Transactions view listing only the transactions of [account].
  factory MenuEntry.toTransactionsOfAccount({required Account account}) {
    return MenuEntry._toTransactionsMatching(<FieldFilter>[
      FieldFilter(fieldName: columnIdAccount, strings: <String>[account.fieldName.value]),
    ]);
  }

  /// Jumps to the Transactions view listing only the transactions of [category], also within [dates] when given.
  factory MenuEntry.toTransactionsOfCategory({required Category category, FieldFilter? dates}) {
    return MenuEntry._toTransactionsMatching(<FieldFilter>[
      transactionsOfCategoriesFilter(<String>[category.name]),
      ?dates,
    ]);
  }

  /// Jumps to the Transactions view listing only the transactions of [payee];
  /// the Payee column filters on the payee name it shows.
  factory MenuEntry.toTransactionsOfPayee({required Payee payee}) {
    return MenuEntry._toTransactionsMatching(<FieldFilter>[
      FieldFilter(fieldName: columnIdPayee, strings: <String>[payee.fieldName.value]),
    ]);
  }

  factory MenuEntry.toWeb({required String url}) {
    return MenuEntry(
      icon: CupertinoIcons.globe,
      title: SharedStrings.labelYahooFinance,
      onPressed: () async {
        final Uri urlWebSite = Uri.parse(url);
        if (await canLaunchUrl(urlWebSite)) {
          await launchUrl(urlWebSite);
        } else {
          SnackBarService.displayError(
            message: AppL10n.tr(
              AppTranslationKeys.couldNotOpenUrl,
              params: <String, String>{'url': urlWebSite.toString()},
            ),
          );
        }
      },
    );
  }

  /// Jumps to the Transactions view listing only the transactions matching all [filters], with no text filter.
  factory MenuEntry._toTransactionsMatching(List<FieldFilter> filters) {
    return MenuEntry.toTransactions(transactionId: -1, filters: FieldFilters(filters));
  }

  final IconData? icon;
  final void Function() onPressed;
  final String title;
}

/// Returns the Transactions view column filter keeping the transactions of the categories named [categoryNames].
FieldFilter transactionsOfCategoriesFilter(List<String> categoryNames) {
  return FieldFilter(fieldName: columnIdCategory, strings: categoryNames);
}

/// Builds a menu button with a dropdown of menu items; [tooltip] defaults to the localized "Switch view".
Widget buildMenuButton(
  List<MenuEntry> menuItems, {
  IconData icon = CupertinoIcons.ellipsis,
  String? tooltip,
}) {
  final List<PopupMenuItem<int>> list = <PopupMenuItem<int>>[];
  for (int i = 0; i < menuItems.length; i++) {
    list.add(
      PopupMenuItem<int>(
        value: i,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: <Widget>[
            Icon(menuItems[i].icon),
            gapHuge(),
            Expanded(child: Text(menuItems[i].title)),
          ],
        ),
      ),
    );
  }
  return myPopupMenuIconButton(
    icon: icon,
    tooltip: tooltip ?? AppL10n.tr(AppTranslationKeys.switchView),
    list: list,
    onSelected: (int index) {
      menuItems[index].onPressed();
    },
  );
}

/// Builds a button for jumping between different views.
Widget buildJumpToButton(
  List<MenuEntry> listOfViewToJumpTo,
) {
  return buildMenuButton(
    listOfViewToJumpTo,
    icon: CupertinoIcons.arrow_up_right_square,
    tooltip: AppL10n.tr(AppTranslationKeys.switchView),
  );
}
