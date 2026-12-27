import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/models/mutation_type_enum.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/shared/presentation/services/money_data_io_service.dart';
import 'package:money/views/panels/dialogs/pending_change_card.dart';
import 'package:money/views/panels/dialogs/pending_changes_dialog.dart';
import 'package:money/widgets/components/my_segmented_control_widget.dart';
import 'package:money/widgets/dialogs/mutation_type_display_helper.dart';

import '../helpers/test_fixtures_helper.dart';

/// A window too narrow to set field names beside their values.
const Size _narrowWindow = Size(360, 800);

/// A window wide enough for the dialog at its full width.
const Size _wideWindow = Size(1100, 1000);

void main() {
  late AppServices services;

  setUp(() {
    resetTestData();
    services = createTestServices();
  });

  tearDown(() => disposeTestServices(services));

  /// Saves a checking account with a groceries and a rent transaction, then leaves one change of each kind
  /// pending: a new transaction to "Bakery" (with its new payee), the groceries memo edited and the rent deleted.
  void makeOneChangeOfEachKind() {
    final Account checking = createTestAccount();
    final Transaction groceries = createTestTransaction(checking, 'Grocer', amount: -12.5);
    groceries.fieldMemo.value = 'old memo';
    final Transaction rent = createTestTransaction(checking, 'Landlord', amount: -900);
    MoneyDataIO().capturePendingChanges(Data()).markSaved();

    createTestTransaction(checking, 'Bakery', amount: -4.25, date: DateTime(2026, 12, 18));
    groceries.recordEdit(() => groceries.fieldMemo.value = 'new memo');
    Data().transactions.deleteItem(rent);
  }

  /// Opens the dialog in a window of [size].
  Future<void> openDialog(WidgetTester tester, Size size) async {
    await pumpTestApp(tester, services, const SizedBox(), size: size);
    PendingChangesDialog.show(AppRouterContext.of(tester));
    await tester.pumpAndSettle();
  }

  /// Picks the segment reading [label], or, in a narrow window, the one with [label] as its tooltip.
  Future<void> pick(WidgetTester tester, String label) async {
    final Finder caption = find.text(label);
    await tester.tap(caption.evaluate().isEmpty ? find.byTooltip(label) : caption);
    await tester.pumpAndSettle();
  }

  /// Returns the color of the chip behind the value reading [text].
  Color tintBehind(WidgetTester tester, String text) {
    final Finder chip = find.ancestor(of: find.text(text), matching: find.byType(Container)).first;
    return (tester.widget<Container>(chip).decoration! as BoxDecoration).color!;
  }

  for (final Size size in <Size>[_wideWindow, _narrowWindow]) {
    testWidgets('each change reads as field names and values, ${size.width} wide', (WidgetTester tester) async {
      makeOneChangeOfEachKind();
      await openDialog(tester, size);
      expect(tester.takeException(), isNull);

      // starts on the first kind with changes: the transaction and the payee added, one table at a time
      final String added = '2 ${AppL10n.tr(AppTranslationKeys.mutationAdded)}';
      expect(size == _narrowWindow ? find.text('+2') : find.text(added), findsOneWidget);
      if (size == _narrowWindow) {
        expect(find.byTooltip(added), findsOneWidget);
      }
      expect(find.text(Data().payees.displayName), findsOneWidget);
      await pick(tester, Data().transactions.displayName);
      expect(find.text('2026-12-18'), findsOneWidget);
      expect(find.text('Bakery'), findsOneWidget);
      expect(find.text('-\$4.25'), findsOneWidget);
      final Color addedTint = tintBehind(tester, '-\$4.25');
      // the id titles the card, not one of its fields, and the rows are not repeated above them
      final Transaction bakery = Data().transactions.iterableList().last;
      expect(find.text('Id'), findsNothing);
      expect(find.text('#${bakery.uniqueId}'), findsOneWidget);
      expect(find.text(bakery.getRepresentation()), findsNothing);
      expect(tester.takeException(), isNull);

      // a modified field shows its old value, an arrow and its new value
      await pick(tester, '1 ${AppL10n.tr(AppTranslationKeys.mutationModified)}');
      // under a title telling which transaction it is
      final Transaction groceries = Data().transactions.iterableList().first;
      expect(find.text(groceries.getRepresentation()), findsOneWidget);
      expect(find.text('#${groceries.uniqueId}'), findsOneWidget);
      expect(find.text('Memo'), findsOneWidget);
      expect(find.text('old memo'), findsOneWidget);
      expect(find.text('new memo'), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.arrow_right), findsOneWidget);
      // an added value has the tint of a modified field's new value
      expect(addedTint, tintBehind(tester, 'new memo'));
      expect(addedTint, isNot(tintBehind(tester, 'old memo')));
      expect(tester.widget<Text>(find.text('old memo')).style?.decoration, TextDecoration.lineThrough);

      // a deleted object lists the values it had, struck through
      await pick(tester, '1 ${AppL10n.tr(AppTranslationKeys.mutationDeleted)}');
      expect(tester.widget<Text>(find.text('-\$900.00')).style?.decoration, TextDecoration.lineThrough);
      expect(find.textContaining(' | '), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  for (final Size size in <Size>[_wideWindow, _narrowWindow]) {
    testWidgets('copies the changes of every kind and table as text, ${size.width} wide', (WidgetTester tester) async {
      final List<String> copied = recordClipboard(tester);
      makeOneChangeOfEachKind();
      await openDialog(tester, size);
      // at the bottom, on one line with Close and Save, before them
      final Finder copy = find.byTooltip(AppL10n.tr(AppTranslationKeys.copyChangesToClipboard));
      final Offset close = tester.getCenter(find.byKey(Constants.keyButtonCancel));
      expect(tester.getCenter(copy).dy, closeTo(close.dy, 1));
      expect(tester.getCenter(copy).dx, lessThan(close.dx));
      expect(tester.getCenter(find.text(AppL10n.tr(AppTranslationKeys.save))).dy, closeTo(close.dy, 1));
      await tester.tap(copy);
      await tester.pump();

      final String text = copied.single;
      final Transaction added = Data().transactions.iterableList().last;
      expect(text, startsWith('2 ${AppL10n.tr(AppTranslationKeys.mutationAdded)}\n'));
      expect(text, contains('${Data().payees.displayName} 1\n'));
      expect(text, contains('#${added.uniqueId} ${added.getRepresentation()}\n  Date: 2026-12-18\n'));
      expect(text, contains('1 ${AppL10n.tr(AppTranslationKeys.mutationModified)}\n'));
      expect(text, contains('  Memo: old memo → new memo\n'));
      expect(text, contains('1 ${AppL10n.tr(AppTranslationKeys.mutationDeleted)}\n'));
      expect(text, contains('  Amount: -\$900.00\n'));
      expect(tester.takeException(), isNull);
      await dismissSnackBars(tester);
    });
  }

  testWidgets('Close closes the review and keeps the changes pending', (WidgetTester tester) async {
    makeOneChangeOfEachKind();
    await openDialog(tester, _wideWindow);
    await tester.tap(find.byKey(Constants.keyButtonCancel));
    await tester.pumpAndSettle();
    expect(find.byType(PendingChangesDialog), findsNothing);
    // reviewed again, they are all still there
    await openDialog(tester, _wideWindow);
    expect(find.text('2 ${AppL10n.tr(AppTranslationKeys.mutationAdded)}'), findsOneWidget);
  });

  testWidgets('field names sit beside their values when wide', (WidgetTester tester) async {
    makeOneChangeOfEachKind();
    await openDialog(tester, _wideWindow);
    await pick(tester, '1 ${AppL10n.tr(AppTranslationKeys.mutationModified)}');
    expect(tester.widget<PendingChangeCard>(find.byType(PendingChangeCard)).isNarrow, isFalse);
    expect(tester.getTopLeft(find.text('Memo')).dy, closeTo(tester.getTopLeft(find.text('old memo')).dy, 4));
  });

  testWidgets('field names sit above their values when narrow', (WidgetTester tester) async {
    makeOneChangeOfEachKind();
    await openDialog(tester, _narrowWindow);
    await pick(tester, '1 ${AppL10n.tr(AppTranslationKeys.mutationModified)}');
    expect(tester.widget<PendingChangeCard>(find.byType(PendingChangeCard)).isNarrow, isTrue);
    expect(tester.getTopLeft(find.text('old memo')).dy, greaterThan(tester.getBottomLeft(find.text('Memo')).dy));
  });

  testWidgets('the tables flow onto more lines when they do not fit on one', (WidgetTester tester) async {
    // one change in each of many tables
    final Account checking = createTestAccount();
    createTestTransaction(checking, 'Grocer', category: createTestCategory('Food'));
    createTestSecurity('ACME');
    await openDialog(tester, _narrowWindow);

    final MySegmentedControl tables = tester.widget<MySegmentedControl>(find.byType(MySegmentedControl).last);
    expect(tables.wraps, isTrue);
    final Set<double> lineTops = <String>[
      Data().accounts.displayName,
      Data().categories.displayName,
      Data().payees.displayName,
      Data().securities.displayName,
      Data().transactions.displayName,
    ].map((String table) => tester.getTopLeft(find.text(table)).dy).toSet();
    expect(lineTops.length, greaterThan(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('each changed object of the table picked has its own card', (WidgetTester tester) async {
    createTestAccount('Checking');
    createTestAccount('Savings');
    await openDialog(tester, _wideWindow);

    expect(find.byType(PendingChangeCard), findsNWidgets(2));
  });

  testWidgets('each kind keeps its color, but the selected one takes the selection\'s', (WidgetTester tester) async {
    makeOneChangeOfEachKind();
    await openDialog(tester, _wideWindow);
    final BuildContext context = tester.element(find.byType(PendingChangesDialog));

    final Map<String, MutationType> kinds = <String, MutationType>{
      '2 ${AppL10n.tr(AppTranslationKeys.mutationAdded)}': MutationType.inserted,
      '1 ${AppL10n.tr(AppTranslationKeys.mutationModified)}': MutationType.changed,
      '1 ${AppL10n.tr(AppTranslationKeys.mutationDeleted)}': MutationType.deleted,
    };
    for (final String selected in kinds.keys) {
      await pick(tester, selected);
      kinds.forEach((String label, MutationType kind) {
        expect(
          tester.widget<Text>(find.text(label)).style?.color,
          label == selected ? isNull : kind.getColor(context),
          reason: '$label, on $selected',
        );
      });
    }
  });

  testWidgets('with nothing pending each kind says there is none', (WidgetTester tester) async {
    await openDialog(tester, _wideWindow);
    expect(find.byType(PendingChangeCard), findsNothing);
    expect(find.byTooltip(AppL10n.tr(AppTranslationKeys.copyChangesToClipboard)), findsNothing);
    expect(
      find.text(
        AppL10n.tr(
          AppTranslationKeys.noItemsWereTitle,
          params: <String, String>{'title': AppL10n.tr(AppTranslationKeys.mutationAdded)},
        ),
      ),
      findsOneWidget,
    );
  });
}

/// Finds a context under the app's navigator, to open dialogs with.
extension AppRouterContext on BuildContext {
  /// Returns the context of the page [tester] shows.
  static BuildContext of(WidgetTester tester) => tester.element(find.byType(Scaffold).first);
}
