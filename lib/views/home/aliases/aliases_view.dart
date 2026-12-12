import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/alias_entity.dart';
import 'package:money/shared/domain/aliases_collection.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/presentation/helpers/alias_apply_helper.dart';
import 'package:money/views/panels/layout/side_panel_support_model.dart';
import 'package:money/views/panels/list/add_new_item_button_mixin.dart';
import 'package:money/views/panels/list/money_objects_view.dart';
import 'package:money/views/panels/list/side_panel_lists_helper.dart';
import 'package:money/views/panels/list/transactions_list_view.dart';
import 'package:money/widgets/dialogs/button_helpers.dart';
import 'package:money/widgets/pure/icon_button.dart';

/// Represents view aliases.
class ViewAliases extends ViewForMoneyObjects {
  const ViewAliases({super.key});

  @override
  State<ViewForMoneyObjects> createState() => _ViewAliasesState();
}

class _ViewAliasesState extends ViewForMoneyObjectsState<Alias> with AddNewItemButtonMixin<Alias> {
  _ViewAliasesState() {
    viewId = ViewId.viewAliases;
    // A saved alias re-assigns the transactions it matches to its payee, as MyMoney.Net does on save
    onEditApplied = (List<Alias> edited) => applyAliasesAndReport(edited);
  }

  @override
  String get addNewItemTooltip => AppL10n.tr(AppTranslationKeys.addNewAlias);

  @override
  Alias createNewItem() => Data().aliases.addNewAlias();

  /// True while each payee shows as a single row, its other patterns collapsed.
  bool _showOneRowPerPayee = false;

  /// Adds the collapse/expand toggle, and "apply to existing transactions" when an alias is selected.
  @override
  List<Widget> getActionsButtons(bool forSidePanelTransactions) {
    final List<Widget> buttons = super.getActionsButtons(forSidePanelTransactions);
    if (forSidePanelTransactions) {
      return buttons;
    }
    buttons.add(
      MyIconButton(
        key: const Key('key_toggle_alias_rows'),
        icon: _showOneRowPerPayee
            ? CupertinoIcons.rectangle_expand_vertical
            : CupertinoIcons.rectangle_compress_vertical,
        tooltip: AppL10n.tr(
          _showOneRowPerPayee ? AppTranslationKeys.showEveryPattern : AppTranslationKeys.showOneRowPerPayee,
        ),
        onPressed: () => setState(() {
          _showOneRowPerPayee = !_showOneRowPerPayee;
          list = getList();
        }),
      ),
    );
    final Alias? alias = getFirstSelectedItem();
    if (alias != null) {
      buttons.add(buildApplyAliasButton(() => applyAliasesAndReport(<Alias>[alias])));
    }
    return buttons;
  }

  @override
  List<String> get sidePanelTransactionsColumns => sidePanelTransactionsColumnNamesWithoutPayee;

  @override
  String getClassNamePlural() {
    return AppL10n.tr(AppTranslationKeys.aliases);
  }

  @override
  String getClassNameSingular() {
    return AppL10n.tr(AppTranslationKeys.alias);
  }

  @override
  String getDescription() {
    return AppL10n.tr(AppTranslationKeys.payeeAliasesDescription);
  }

  @override
  Fields<Alias> getFieldsForTable() {
    return Alias.fieldsForColumnView;
  }

  /// Returns the aliases to list, one per payee while the patterns are collapsed.
  @override
  List<Alias> getList({bool includeDeleted = false, bool applyFilter = true}) {
    Data().aliases.updatePatternCounts();
    final List<Alias> aliases = filterList(
      Data().aliases.iterableList(includeDeleted: includeDeleted),
      applyFilter: applyFilter,
    );
    return _showOneRowPerPayee ? Aliases.firstPerPayee(aliases) : aliases;
  }

  @override
  /// Returns a SidePanelSupport configured for aliases view.
  SidePanelSupport getSidePanelSupport() {
    return SidePanelSupport(
      onDetails: getSidePanelViewDetails,
      onTransactions: getSidePanelViewTransactions,
    );
  }

  @override
  List<DataObject> getSidePanelTransactions() {
    final Alias? alias = getFirstSelectedItem();
    if (alias != null && alias.fieldId.value > -1) {
      return getTransactions(
        flattenSplits: true,
        filter: (Transaction transaction) => transaction.isForPayee(alias.fieldPayeeId.value),
      );
    }
    return <DataObject>[];
  }
}
