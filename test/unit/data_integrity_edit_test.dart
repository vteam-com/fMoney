import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/data/models/data_access_model.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/mutation_type_enum.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/alias_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/event_entity.dart';
import 'package:money/shared/domain/investment_entity.dart';
import 'package:money/shared/domain/payee_entity.dart';
import 'package:money/shared/domain/rent_building_entity.dart';
import 'package:money/shared/domain/rental_category_role_enum.dart';
import 'package:money/shared/domain/security_entity.dart';
import 'package:money/shared/domain/stock_split_entity.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/domain/transaction_split_entity.dart';
import 'package:money/shared/presentation/dialogs/mutate_shared_dialog.dart';

import '../helpers/test_fixtures_helper.dart';

/// Creates and appends a payee fixture.
Payee _createPayee(String name) => Data().payees.getOrCreate(name, fireNotification: false);

/// Creates and appends a category fixture wired to [Data] so it can resolve its parent.
Category _createCategory(String name, {int parentId = -1}) {
  final Category category = Category(id: -1, name: name, type: CategoryType.expense, parentId: parentId, data: Data());
  return Data().categories.appendNewMoneyObject(category, fireNotification: false);
}

/// Creates and appends a split line under [transaction].
TransactionSplit _createSplit(Transaction transaction, {int categoryId = -1, int payeeId = -1}) {
  final TransactionSplit split = TransactionSplit(
    id: -1,
    transactionId: transaction.uniqueId,
    categoryId: categoryId,
    payeeId: payeeId,
    amount: 1,
    transferId: -1,
    memo: '',
    flags: 0,
    budgetBalanceDate: null,
    data: Data(),
  );
  return Data().splits.appendNewMoneyObject(split, fireNotification: false);
}

/// Puts [items] back to the unmodified state a freshly loaded file has.
void _markLoaded(List<DataObject> items) {
  for (final DataObject item in items) {
    item.mutation = MutationType.none;
    item.valueBeforeEdit = null;
  }
}

void main() {
  late Account checking;
  late Account savings;
  late Account brokerage;

  setUp(() {
    resetTestData();
    checking = createTestAccount('Checking');
    savings = createTestAccount('Savings');
    brokerage = createTestAccount('Brokerage');
  });

  group('transfer creation does not hijack existing rows', () {
    test('skips deleted, transfer and split-parent candidates', () {
      final Transaction deleted = createTestTransaction(savings, null, amount: 40);
      Data().deleteItems(<DataObject>[deleted]);
      final Transaction alreadyTransfer = createTestTransaction(savings, null, amount: 40);
      Data().makeTransferLinkage(transactionSource: alreadyTransfer, destinationAccount: brokerage);
      final Transaction splitParent = createTestTransaction(savings, null, amount: 40);
      _createSplit(splitParent);
      final int alreadyTransferLink = alreadyTransfer.fieldTransfer.value;

      final Transaction source = createTestTransaction(checking, null, amount: -40);
      final Transaction related = Data().makeTransferLinkage(transactionSource: source, destinationAccount: savings);

      expect(<Transaction>[deleted, alreadyTransfer, splitParent], isNot(contains(related)));
      expect(related.mutation, MutationType.inserted);
      expect(alreadyTransfer.fieldTransfer.value, alreadyTransferLink);
      expect(splitParent.isTransfer, isFalse);
    });
  });

  group('breaking a transfer', () {
    test('choosing a payee unlinks the counterpart', () {
      final Transaction source = createTestTransaction(checking, null, amount: -10);
      final Transaction related = Data().makeTransferLinkage(transactionSource: source, destinationAccount: savings);
      _markLoaded(<DataObject>[source, related]);
      // Payee ids equal to the Transfer category id are read as "transfer" by the Payee setter; avoid id 0.
      _createPayee('Placeholder');
      final Payee payee = _createPayee('Grocer');

      source.mutateField('Payee', payee.uniqueId, false);

      expect(source.fieldPayee.value, payee.uniqueId);
      expect(source.isTransfer, isFalse);
      expect(related.isTransfer, isFalse);
      expect(related.instanceOfTransfer, isNull);
      expect(related.mutation, MutationType.changed);
    });

    test('verifyApplyTransfer without account unlinks a counterpart left pointing back', () {
      final Transaction source = createTestTransaction(checking, null, amount: -10);
      final Transaction related = Data().makeTransferLinkage(transactionSource: source, destinationAccount: savings);
      _markLoaded(<DataObject>[source, related]);
      source.stashValueBeforeEditing();
      // What the payee picker does: the row is no longer a transfer, the counterpart is untouched.
      source.fieldTransfer.value = -1;

      Data().verifyApplyTransfer(transaction: source, relatedAccount: null);

      expect(related.fieldTransfer.value, -1);
      expect(related.mutation, MutationType.changed);
    });
  });

  group('changing a transfer destination', () {
    test('moves the counterpart to the new account and restores the link', () {
      final Transaction source = createTestTransaction(checking, null, amount: -10);
      final Transaction related = Data().makeTransferLinkage(transactionSource: source, destinationAccount: savings);
      _markLoaded(<DataObject>[source, related]);
      source.fieldTransfer.value = -1; // what the transfer picker does

      Data().verifyApplyTransfer(transaction: source, relatedAccount: brokerage);

      expect(related.fieldAccountId.value, brokerage.uniqueId);
      expect(related.instanceOfAccount, brokerage);
      expect(related.mutation, MutationType.changed);
      expect(source.fieldTransfer.value, related.uniqueId);
    });

    test('restores the link when the same account is picked again', () {
      final Transaction source = createTestTransaction(checking, null, amount: 10);
      final Transaction related = Data().makeTransferLinkage(transactionSource: source, destinationAccount: savings);
      source.fieldTransfer.value = -1;

      Data().verifyApplyTransfer(transaction: source, relatedAccount: savings);

      expect(source.fieldTransfer.value, related.uniqueId);
      expect(related.fieldAccountId.value, savings.uniqueId);
    });
  });

  test('createDuplicate copies values but not the transfer link', () {
    final Transaction source = createTestTransaction(checking, null, amount: -12.5);
    source.fieldMemo.value = 'memo';
    Data().makeTransferLinkage(transactionSource: source, destinationAccount: savings);

    final Transaction duplicate = source.createDuplicate();
    duplicate.fieldAmount.value.setAmount(99);

    expect(duplicate.uniqueId, -1);
    expect(duplicate.isTransfer, isFalse);
    expect(duplicate.cachedTransfer, isNull);
    expect(duplicate.fieldPayee.value, -1);
    expect(duplicate.fieldMemo.value, 'memo');
    expect(duplicate.fieldAccountId.value, checking.uniqueId);
    expect(source.fieldAmount.value.asDouble(), -12.5);
  });

  group('abandoned edit', () {
    test('restores a transaction and drops the changed mark', () {
      final Category category = _createCategory('Food');
      final Transaction transaction = createTestTransaction(checking, null, amount: -5, date: DateTime(2024, 5, 1, 10));
      _markLoaded(<DataObject>[transaction]);
      final EditSnapshot snapshot = EditSnapshot(transaction);
      transaction.stashValueBeforeEditing();

      Data().changeCategory(transaction, category.uniqueId);
      transaction.fieldMemo.value = 'typed';
      transaction.fieldDateTime.value = DateTime(2030);
      snapshot.restore();

      expect(transaction.fieldCategoryId.value, -1);
      expect(transaction.fieldMemo.value, '');
      expect(transaction.fieldDateTime.value, DateTime(2024, 5, 1, 10));
      expect(transaction.mutation, MutationType.none);
      expect(transaction.valueBeforeEdit, isNull);
    });

    test('restores a non-transaction object through its setters', () {
      final Payee payee = _createPayee('Original');
      _markLoaded(<DataObject>[payee]);
      final EditSnapshot snapshot = EditSnapshot(payee);
      payee.stashValueBeforeEditing();

      payee.fieldName.value = 'Typed';
      snapshot.restore();

      expect(payee.fieldName.value, 'Original');
      expect(payee.mutation, MutationType.none);
    });
  });

  group('deleting a transaction', () {
    test('also deletes its investment and splits and unlinks its counterpart', () {
      final Transaction source = createTestTransaction(checking, null, amount: -10);
      final Transaction related = Data().makeTransferLinkage(transactionSource: source, destinationAccount: savings);
      final Investment investment = Investment(
        id: source.uniqueId,
        security: -1,
        unitPrice: 0,
        units: 0,
        investmentType: 0,
        tradeType: 0,
        data: Data(),
      );
      Data().investments.appendMoneyObject(investment);
      final TransactionSplit split = _createSplit(source);

      expect(Data().deleteItems(<DataObject>[source]), 0);

      expect(source.isDeleted, isTrue);
      expect(investment.isDeleted, isTrue);
      expect(split.isDeleted, isTrue);
      expect(related.isDeleted, isFalse);
      expect(related.isTransfer, isFalse);
    });

    test('a deleted split leaves its parent list', () {
      final Transaction parent = createTestTransaction(checking, null, amount: -10);
      final TransactionSplit first = _createSplit(parent);
      final TransactionSplit second = _createSplit(parent);

      Data().deleteItems(<DataObject>[first]);

      expect(parent.splits, <TransactionSplit>[second]);
    });
  });

  group('deleting a referenced item is blocked', () {
    test('account with transactions', () {
      createTestTransaction(checking, null, amount: 1);

      expect(Data().deleteItems(<DataObject>[checking]), 1);
      expect(checking.isDeleted, isFalse);
      expect(Data().deleteItems(<DataObject>[brokerage]), 0);
      expect(brokerage.isDeleted, isTrue);
    });

    test('category used by a split and a child category', () {
      final Category parent = _createCategory('Home');
      _createCategory('Home:Repairs', parentId: parent.uniqueId);
      final Transaction t = createTestTransaction(checking, null, amount: 1);
      _createSplit(t, categoryId: parent.uniqueId);

      expect(Data().deleteItems(<DataObject>[parent]), 2);
      expect(parent.isDeleted, isFalse);
    });

    test('category used by an event', () {
      final Category category = _createCategory('Travel');
      Data().events.appendNewMoneyObject(
        Event(
          id: -1,
          name: 'Trip',
          categoryId: category.uniqueId,
          dateBegin: null,
          dateEnd: null,
          people: '',
          memo: '',
          data: Data(),
        ),
        fireNotification: false,
      );

      expect(Data().deleteItems(<DataObject>[category]), 1);
      expect(category.isDeleted, isFalse);
    });

    test('payee used by an alias, security used by an investment and a stock split', () {
      final Payee payee = _createPayee('Store');
      Data().aliases.appendNewMoneyObject(
        Alias(id: -1, pattern: 'STORE*', flags: 0, payeeId: payee.uniqueId, data: Data()),
        fireNotification: false,
      );
      final Security security = Data().securities.appendNewMoneyObject(
        Security(
          id: -1,
          name: 'Acme',
          symbol: 'ACME',
          price: 1,
          lastPrice: 1,
          cuspid: '',
          securityType: 0,
          taxable: 0,
          priceDate: null,
        ),
        fireNotification: false,
      );
      final Transaction t = createTestTransaction(brokerage, null, amount: -1);
      Data().investments.appendMoneyObject(
        Investment(
          id: t.uniqueId,
          security: security.uniqueId,
          unitPrice: 1,
          units: 1,
          investmentType: 0,
          tradeType: 0,
          data: Data(),
        ),
      );
      Data().stockSplits.appendNewMoneyObject(
        StockSplit(date: DateTime(2024), security: security.uniqueId, numerator: 2, denominator: 1, data: Data()),
        fireNotification: false,
      );

      expect(Data().deleteItems(<DataObject>[payee]), 1);
      expect(Data().deleteItems(<DataObject>[security]), 2);
    });
  });

  group('merging', () {
    test('payee merge marks transactions changed and moves splits and aliases', () {
      final Payee from = _createPayee('From');
      final Payee to = _createPayee('To');
      final Transaction t = createTestTransaction(checking, null, amount: -3);
      t.fieldPayee.value = from.uniqueId;
      final TransactionSplit split = _createSplit(t, payeeId: from.uniqueId);
      final Alias alias = Data().aliases.appendNewMoneyObject(
        Alias(id: -1, pattern: 'FROM', flags: 0, payeeId: from.uniqueId, data: Data()),
        fireNotification: false,
      );
      _markLoaded(<DataObject>[from, to, t, split, alias]);

      Data().moveTransactionsToPayee(<Transaction>[t], to.uniqueId);

      expect(t.fieldPayee.value, to.uniqueId);
      expect(t.mutation, MutationType.changed);
      expect(split.fieldPayeeId.value, to.uniqueId);
      expect(split.mutation, MutationType.changed);
      expect(alias.fieldPayeeId.value, to.uniqueId);
      expect(from.isDeleted, isTrue);
    });

    test('payee merge fills blank categories only when the target uses a single category', () {
      final Payee from = _createPayee('From');
      final Payee to = _createPayee('To');
      final Category groceries = _createCategory('Groceries');
      final Category dining = _createCategory('Dining');
      final Transaction existing = createTestTransaction(checking, null, amount: -1);
      existing.fieldPayee.value = to.uniqueId;
      existing.fieldCategoryId.value = groceries.uniqueId;
      final Transaction blank = createTestTransaction(checking, null, amount: -2);
      blank.fieldPayee.value = from.uniqueId;
      blank.fieldCategoryId.value = -1;
      final Transaction categorized = createTestTransaction(checking, null, amount: -3);
      categorized.fieldPayee.value = from.uniqueId;
      categorized.fieldCategoryId.value = dining.uniqueId;
      _markLoaded(<DataObject>[from, to, groceries, dining, existing, blank, categorized]);
      Data().updateAll();

      Data().moveTransactionsToPayee(<Transaction>[blank, categorized], to.uniqueId);

      expect(blank.fieldCategoryId.value, groceries.uniqueId);
      expect(categorized.fieldCategoryId.value, dining.uniqueId);
      expect(from.isDeleted, isTrue);
      expect(from.fieldCount.value, 0);
    });

    test('payee merge ignores the target\'s blank transactions when picking the category to fill', () {
      final Payee from = _createPayee('From');
      final Payee to = _createPayee('To');
      final Category groceries = _createCategory('Groceries');
      final Transaction existing = createTestTransaction(checking, null, amount: -1);
      existing.fieldPayee.value = to.uniqueId;
      existing.fieldCategoryId.value = groceries.uniqueId;
      final Transaction existingBlank = createTestTransaction(checking, null, amount: -4);
      existingBlank.fieldPayee.value = to.uniqueId;
      existingBlank.fieldCategoryId.value = -1;
      final Transaction blank = createTestTransaction(checking, null, amount: -2);
      blank.fieldPayee.value = from.uniqueId;
      blank.fieldCategoryId.value = -1;
      _markLoaded(<DataObject>[from, to, groceries, existing, existingBlank, blank]);
      Data().updateAll();

      Data().moveTransactionsToPayee(<Transaction>[blank], to.uniqueId);

      expect(blank.fieldCategoryId.value, groceries.uniqueId);
    });

    test('moving transactions to a payee with a category gives them all that category', () {
      final Payee from = _createPayee('From');
      final Payee to = _createPayee('To');
      final Category dining = _createCategory('Dining');
      final Transaction t = createTestTransaction(checking, null, amount: -2);
      t.fieldPayee.value = from.uniqueId;
      _markLoaded(<DataObject>[from, to, dining, t]);

      Data().moveTransactionsToPayee(<Transaction>[t], to.uniqueId, categoryId: dining.uniqueId);

      expect(t.fieldPayee.value, to.uniqueId);
      expect(t.fieldCategoryId.value, dining.uniqueId);
      expect(from.isDeleted, isTrue);
    });

    test('merging payees also removes the payees left with only an alias', () {
      final Payee from = _createPayee('From');
      final Payee aliasOnly = _createPayee('Alias only');
      final Payee to = _createPayee('To');
      final Transaction t = createTestTransaction(checking, null, amount: -2);
      t.fieldPayee.value = from.uniqueId;
      final Alias alias = Data().aliases.appendNewMoneyObject(
        Alias(id: -1, pattern: 'ALIAS', flags: 0, payeeId: aliasOnly.uniqueId, data: Data()),
        fireNotification: false,
      );
      _markLoaded(<DataObject>[from, aliasOnly, to, t, alias]);

      expect(Data().mergePayeesInto(<int>[from.uniqueId, aliasOnly.uniqueId], to.uniqueId), 1);

      expect(t.fieldPayee.value, to.uniqueId);
      expect(alias.fieldPayeeId.value, to.uniqueId);
      expect(from.isDeleted, isTrue);
      expect(aliasOnly.isDeleted, isTrue);
    });

    test('category merge moves splits and child categories', () {
      final Category from = _createCategory('Auto');
      final Category child = _createCategory('Auto:Fuel', parentId: from.uniqueId);
      final Category to = _createCategory('Car');
      final Transaction t = createTestTransaction(checking, null, amount: -3);
      final TransactionSplit split = _createSplit(t, categoryId: from.uniqueId);
      _markLoaded(<DataObject>[from, child, to, t, split]);

      expect(Data().mergeCategoryInto(from, to), isTrue);

      expect(split.fieldCategoryId.value, to.uniqueId);
      expect(split.mutation, MutationType.changed);
      expect(child.fieldParentId.value, to.uniqueId);
      expect(child.fieldName.value, 'Car:Fuel');
      expect(child.mutation, MutationType.changed);
      expect(from.isDeleted, isTrue);
    });

    test('category merge re-points loan accounts, events and rental buildings', () {
      final Category from = _createCategory('Mortgage');
      final Category to = _createCategory('Home loan');
      final Account loan = createTestAccount('Loan')..fieldType.value = AccountType.loan;
      loan.fieldCategoryIdForInterest.value = from.uniqueId;
      final Event event = Data().events.appendNewMoneyObject(
        Event(
          id: -1,
          name: 'Move',
          categoryId: from.uniqueId,
          dateBegin: null,
          dateEnd: null,
          people: '',
          memo: '',
          data: Data(),
        ),
        fireNotification: false,
      );
      final RentBuilding building = Data().rentBuildings.appendNewMoneyObject(
        RentBuilding()..data = Data(),
        fireNotification: false,
      );
      building.categoryFieldOf(RentalCategoryRole.interest).value = from.uniqueId;
      _markLoaded(<DataObject>[from, to, loan, event, building]);

      expect(Data().mergeCategoryInto(from, to), isTrue);

      expect(loan.fieldCategoryIdForInterest.value, to.uniqueId);
      expect(loan.mutation, MutationType.changed);
      expect(event.fieldCategoryId.value, to.uniqueId);
      expect(building.categoryFieldOf(RentalCategoryRole.interest).value, to.uniqueId);
      expect(Data().countBlockingReferences(<DataObject>[from]), 0);
    });

    test('category merge into its own subcategory is rejected', () {
      final Category from = _createCategory('Auto');
      final Category child = _createCategory('Auto:Fuel', parentId: from.uniqueId);

      expect(Data().mergeCategoryInto(from, child), isFalse);
      expect(from.isDeleted, isFalse);
    });
  });

  test('discarding a new item drops it without a pending change; an item already saved is deleted instead', () {
    DataAccess.trackMutations.reset();
    final Account unsaved = Data().accounts.addNewAccount('Draft');
    expect(DataAccess.trackMutations.added, 1);

    Data().discardNewItem(unsaved);

    expect(Data().accounts.get(unsaved.uniqueId), isNull);
    expect(DataAccess.trackMutations.isMutated(), isFalse);

    final Account saved = Data().accounts.addNewAccount('Saved')..mutation = MutationType.none;
    Data().discardNewItem(saved);

    expect(saved.isDeleted, isTrue);
    expect(DataAccess.trackMutations.deleted, 1);
  });

  test('reparenting a category under itself or a descendant is rejected', () {
    final Category root = _createCategory('A');
    final Category child = _createCategory('A:B', parentId: root.uniqueId);
    final Category grandChild = _createCategory('A:B:C', parentId: child.uniqueId);

    expect(Data().categories.reparentCategory(root, root), isFalse);
    expect(Data().categories.reparentCategory(root, grandChild), isFalse);
    expect(root.fieldParentId.value, -1);
  });

  test('clearing categories forgets the cached Split category', () {
    Data().categories.split; // caches the Split category of the first "file"
    Data().clearExistingData();
    _createCategory('Something');

    expect(Data().categories.get(Data().categories.split.uniqueId), same(Data().categories.split));
  });

  test('new split ids are unique within their transaction', () {
    final Transaction a = createTestTransaction(checking, null, amount: -1);
    final Transaction b = createTestTransaction(checking, null, amount: -1);
    _createSplit(a);
    _createSplit(a);

    expect(_createSplit(b).uniqueId, 0);
    expect(_createSplit(a).uniqueId, 2);
  });
}
