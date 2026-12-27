// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get about => 'About';

  @override
  String get aboutMenuItem => 'About...';

  @override
  String get account => 'Account';

  @override
  String get accountNames => 'Account names';

  @override
  String get accounts => 'Accounts';

  @override
  String get accountsDescription => 'Your main assets.';

  @override
  String get activeLabel => 'Active';

  @override
  String get actualPerMonth => 'Actual/M';

  @override
  String get actualPerYear => 'Actual/Y';

  @override
  String get add => 'Add';

  @override
  String get addInvestment => 'Add investment';

  @override
  String get addInvestmentTransaction => 'Add Investment Transaction';

  @override
  String get addNewAccount => 'Add new account';

  @override
  String get addNewAlias => 'Add name rule';

  @override
  String get addNewCategory => 'Add new category';

  @override
  String get addNewEvent => 'Add new event';

  @override
  String get addNewTransactions => 'Add transactions';

  @override
  String get addTransactionBetweenTwoAccounts => 'A transfer from one of your accounts to another.';

  @override
  String get addTransactionsMenuItem => 'Add transactions...';

  @override
  String aiChangeAddAccount(String name) {
    return 'Add the account \"$name\":';
  }

  @override
  String aiChangeAddEvent(String name) {
    return 'Add the event \"$name\":';
  }

  @override
  String aiChangeCreateAlias(String pattern, String payee, String count) {
    return 'Create the name rule \"$pattern\" for the payee \"$payee\". Transactions it renames ($count):';
  }

  @override
  String get aiChangeLinkTransfer => 'Link these two transactions as one transfer:';

  @override
  String aiChangeMakeTransfer(String account, String count) {
    return 'Make these transactions ($count) transfers to \"$account\":';
  }

  @override
  String aiChangeMergePayees(String payee, String count) {
    return 'Merge these payees into \"$payee\" ($count transactions move):';
  }

  @override
  String aiChangeSetCategory(String category, String count) {
    return 'Set the category to \"$category\" on these transactions ($count):';
  }

  @override
  String aiChangeUpdateEvent(String name) {
    return 'Change the event \"$name\":';
  }

  @override
  String get aiConfirmChangePendingNote =>
      'Nothing is saved: the change stays pending until you save, and you can still discard it.';

  @override
  String get aiConfirmChangeTitle => 'Apply the AI\'s change?';

  @override
  String aiListCaption(String label) {
    return 'AI: $label';
  }

  @override
  String get aiNoMatchingAccountFound => 'No matching account found. Select an account to continue.';

  @override
  String get aiNoOpenAccountsAvailableForImport => 'No open accounts are available for import.';

  @override
  String get aiPdfNotBankStatement => 'No bank statement transactions were detected in this PDF.';

  @override
  String get aiReadingPdfStatement => 'Reading PDF statement...';

  @override
  String aiShowFoundTransactions(String count) {
    return 'Show the $count transactions found';
  }

  @override
  String get aiStatementAccountFoundLabel => 'Account found';

  @override
  String get aiStatementAccountNotFoundSelectDestinationAccount =>
      'was not found in your accounts. Please select the destination account.';

  @override
  String get aiStatementBalance => 'Statement balance';

  @override
  String get aiUnableToReadPdf => 'Unable to read this PDF file.';

  @override
  String get alias => 'Name rule';

  @override
  String get aliases => 'Name rules';

  @override
  String get aliasPatternAnyCharacter => 'Any character';

  @override
  String get aliasPatternAnyText => 'Any text';

  @override
  String get aliasPatternAnyTextOrNothing => 'Any text, or nothing';

  @override
  String aliasPatternAtLeast(String item, String min) {
    return '$item, $min or more times';
  }

  @override
  String aliasPatternBetween(String item, String min, String max) {
    return '$item, $min to $max times';
  }

  @override
  String aliasPatternCharacterSet(String set) {
    return 'One of the characters “$set”';
  }

  @override
  String aliasPatternChoice(String number) {
    return 'Choice $number';
  }

  @override
  String aliasPatternChoices(String count) {
    return 'One of these $count choices';
  }

  @override
  String get aliasPatternDigit => 'A digit';

  @override
  String get aliasPatternEnd => 'The end of the text';

  @override
  String aliasPatternExactly(String item, String min) {
    return '$item, $min times';
  }

  @override
  String aliasPatternExactText(String text) {
    return 'Matches a bank text or payee name equal to “$text”, ignoring case';
  }

  @override
  String get aliasPatternGroup => 'This group';

  @override
  String get aliasPatternIgnoreCase => 'Upper and lower case are treated the same';

  @override
  String get aliasPatternInvalid => 'This is not a valid regular expression';

  @override
  String get aliasPatternMatchCase => 'Upper and lower case must match';

  @override
  String aliasPatternNoBetter(String count) {
    return 'No better pattern found. This one matches $count transactions.';
  }

  @override
  String aliasPatternNotCharacterSet(String set) {
    return 'One character other than “$set”';
  }

  @override
  String get aliasPatternNumber => 'A number (one or more digits)';

  @override
  String aliasPatternOneOrMore(String item) {
    return '$item, one or more times';
  }

  @override
  String get aliasPatternOptimize => 'Optimize';

  @override
  String aliasPatternOptional(String item) {
    return '$item, optional';
  }

  @override
  String aliasPatternOther(String part) {
    return 'The pattern “$part”';
  }

  @override
  String get aliasPatternSpace => 'A space';

  @override
  String get aliasPatternStart => 'The start of the text';

  @override
  String aliasPatternSuggested(String count, String current) {
    return 'Suggested pattern, matches $count transactions (now $current):';
  }

  @override
  String aliasPatternText(String text) {
    return 'The text “$text”';
  }

  @override
  String get aliasPatternUseSuggestion => 'Use';

  @override
  String get aliasPatternWholeText => 'It must match the whole bank text or payee name';

  @override
  String get aliasPatternWordCharacter => 'A letter, digit or underscore';

  @override
  String aliasPatternZeroOrMore(String item) {
    return '$item, any number of times, or none';
  }

  @override
  String get allLabel => 'All';

  @override
  String get allowClaudeDesktop => 'Allow Claude Desktop to use fMoney';

  @override
  String get allowClaudeDesktopDetails =>
      'While fMoney is open, Claude Desktop can look up your accounts, transactions and events, and propose changes you confirm in fMoney. What it reads is sent to Anthropic through your Claude account.';

  @override
  String get allTime => 'All time';

  @override
  String get allYourMajorLifeEventsDescription => 'All your major life events';

  @override
  String get amount => 'Amount';

  @override
  String get amountIsMatching => 'Amount is matching';

  @override
  String get amountIsOffBy => 'Amount is off by';

  @override
  String get amountPerUnit => 'Amount per unit';

  @override
  String get analyzeSpending => 'Analyze spending';

  @override
  String get appCopyright => '© 2024 fMoney Team. All rights reserved.';

  @override
  String get appDescription => 'Free open-source Flutter Personal Finance Management Application';

  @override
  String get appearance => 'Appearance';

  @override
  String get append => 'Append';

  @override
  String appIsUpToDate(String version) {
    return 'fMoney is up to date (version $version).';
  }

  @override
  String get appLongDescription =>
      'A comprehensive money management solution for tracking expenses, managing budgets, and monitoring investments.';

  @override
  String get apply => 'Apply';

  @override
  String get applyAliasToTransactions => 'Apply the rule to existing transactions';

  @override
  String get appName => 'fMoney';

  @override
  String get approveCategory => 'Approve category';

  @override
  String get appTitle => 'fMoney by VTeam';

  @override
  String get assets => 'Assets';

  @override
  String get assistantApplyCategory => 'Apply category';

  @override
  String assistantApplyCategoryQuestion(String count) {
    return 'Give these $count transactions the category below. Pick another one if the suggestion is wrong. The changes stay pending until you save.';
  }

  @override
  String assistantApplyFixQuestion(String fix, String count) {
    return '$fix: $count items will change. The changes stay pending until you save.';
  }

  @override
  String assistantAssetsAndLoansTab(String count) {
    return 'Assets & loans ($count)';
  }

  @override
  String get assistantAttachOne => 'Attach';

  @override
  String get assistantAttachToParent => 'Attach to parent';

  @override
  String get assistantCardBalanceTransferExplanation =>
      'This card still owes a balance after its last transaction, and the first payment of the card that replaced it pays that card\'s own charges plus exactly this balance: the balance moved to the new card, but no transfer records it. Recording the transfer pays off the old card and completes the new card\'s first statement.';

  @override
  String get assistantCardBalanceTransferSummary => 'Balance left on a replaced card';

  @override
  String get assistantCardPaymentExplanation =>
      'Each of these payments equals this card\'s balance shortly before it, as an automatic payment of the statement does, but it was recorded as a regular transaction. The card never shows it as paid, so its balance keeps growing. Recorded as transfers to the card, each statement is paid off again.';

  @override
  String get assistantCardPaymentSummary => 'Card payments recorded as regular transactions';

  @override
  String assistantCategoriesTab(String count) {
    return 'Categories ($count)';
  }

  @override
  String assistantCategoryTransactionCount(String count) {
    return '$count transactions';
  }

  @override
  String get assistantChangeTransferAccountOne => 'Change account';

  @override
  String get assistantChangeTransferAccounts => 'Change to the right account';

  @override
  String get assistantChatDesktopOnlyMessage =>
      'Ask questions about your finances to an AI that runs on your own computer, so your data never leaves it. The chat is available in the fMoney desktop app for macOS and Windows.';

  @override
  String get assistantChatDesktopOnlyTitle => 'Chat with an AI on your computer';

  @override
  String get assistantChatTab => 'Chat';

  @override
  String get assistantDanglingTransferExplanation =>
      'Each points to a transfer that no longer exists, or that points elsewhere, so the two accounts no longer agree. Making them regular transactions keeps their amounts; you can then categorize them, or link them again.';

  @override
  String get assistantDanglingTransferSummary => 'Transfers missing their other half';

  @override
  String get assistantDeleteCopies => 'Delete the copies';

  @override
  String get assistantDismiss => 'Dismiss';

  @override
  String get assistantDuplicateImportExplanation =>
      'Each of these transactions has the same bank id and amount as one imported a few days earlier in the same account: the same download was imported twice. The copies throw the balance off, so the statements no longer match the payments. Deleting the copies keeps the originals.';

  @override
  String get assistantDuplicateImportSummary => 'Transactions imported twice';

  @override
  String get assistantGapNotPaidOff => 'Card balance not paid off';

  @override
  String get assistantGapNoTransactions => 'No transactions downloaded';

  @override
  String get assistantGapNotReconciled => 'Not reconciled';

  @override
  String assistantGapPeriod(String from, String to) {
    return 'From $from to $to';
  }

  @override
  String assistantGapStatements(String count) {
    return 'Missing statements: $count';
  }

  @override
  String assistantGapUnpaidStatements(String count) {
    return 'Statements not paid off: $count';
  }

  @override
  String assistantInstallOnPlatform(String platform) {
    return 'Install on $platform';
  }

  @override
  String get assistantLinkAsTransfers => 'Link all as transfers';

  @override
  String assistantLinkAsTransfersQuestion(String count) {
    return 'Link these $count pairs as transfers? The changes stay pending until you save.';
  }

  @override
  String get assistantLinkPair => 'Link';

  @override
  String get assistantMakeRegular => 'Make regular transactions';

  @override
  String get assistantMakeRegularOne => 'Make regular';

  @override
  String assistantMisdirectedTransferExplanation(String from, String payee, String to) {
    return 'A card\'s statement is paid once, but on each of these days $from received two $payee payments while $to, usually paid the same day, received none. The payment that matches $from\'s charges stays. The other one matches none of them, so it most likely paid $to: change its account and both balances come out right.';
  }

  @override
  String assistantMisdirectedTransferKept(String amount) {
    return '$amount matches its charges: stays';
  }

  @override
  String assistantMisdirectedTransferMoved(String amount, String account) {
    return '$amount matches none of its charges: belongs to $account';
  }

  @override
  String get assistantMisdirectedTransferSummary => 'Card paid twice on the same day';

  @override
  String assistantMisdirectedTransferTwoPayments(String account) {
    return 'Two payments to $account';
  }

  @override
  String assistantMoreRows(String count) {
    return 'And $count more';
  }

  @override
  String get assistantMoveOne => 'Convert to transfer…';

  @override
  String get assistantMoveOneQuestion =>
      'Convert this transaction into a transfer to this account. The changes stay pending until you save.';

  @override
  String get assistantMoveToAccount => 'Convert to transfers…';

  @override
  String assistantMoveToAccountQuestion(String count) {
    return 'Convert these $count transactions into transfers to this account. The changes stay pending until you save.';
  }

  @override
  String get assistantMoveToAccountTitle => 'Convert to transfers';

  @override
  String get assistantNewAccount => 'New account';

  @override
  String get assistantNewAccountName => 'Account name';

  @override
  String get assistantNoStatementGaps => 'No missing statements: every account\'s statements are up to date.';

  @override
  String get assistantNoSuggestions => 'No suggestions: your bookkeeping looks tidy.';

  @override
  String get assistantParentlessCategoryExplanation =>
      'Their names say where they belong, for example House:Bills, but they have no parent, so reports count each as a separate top-level category. Attaching them creates any missing parent.';

  @override
  String get assistantParentlessCategorySummary => 'Categories not attached to their parent';

  @override
  String get assistantRecordBalanceTransfer => 'Record the transfer';

  @override
  String get assistantRecordCardPaymentOne => 'Record';

  @override
  String get assistantRecordCardPayments => 'Record as card payments';

  @override
  String get assistantSetTypeOne => 'Set type';

  @override
  String get assistantSetTypes => 'Set the suggested types';

  @override
  String get assistantShowInAccount => 'Show in account';

  @override
  String get assistantStatementsIntro =>
      'What keeps your accounts from balancing with their statements. First the errors the Assistant can fix, such as transactions imported twice; then the stretches no bank statement covers, where a statement was never downloaded or reconciled: download the missing ones, then reconcile.';

  @override
  String assistantStatementsTab(String count) {
    return 'Statements ($count)';
  }

  @override
  String get assistantSuggestionsIntro =>
      'The Assistant checks your bookkeeping for things that distort your reports. Fixes are pending changes: nothing is saved until you save.';

  @override
  String assistantTransferSideAdded(String account, String amount) {
    return 'No matching transaction in $account: $amount will be added there';
  }

  @override
  String assistantTransfersTab(String count) {
    return 'Transfers ($count)';
  }

  @override
  String get assistantUncategorizedExplanation =>
      'These transactions have no category, but their payee usually has this one. Uncategorized money is missing from your reports by category and from your budget.';

  @override
  String get assistantUncategorizedSummary => 'Uncategorized transactions whose payee usually has this category';

  @override
  String get assistantUnlinkedTransferExplanation =>
      'The same amount leaves one account and arrives in the other within a few days, recorded as two separate transactions. Linked as one transfer, it stays out of your income and expenses.';

  @override
  String get assistantUnlinkedTransferSummary => 'Pairs that look like one transfer recorded twice';

  @override
  String get assistantUntypedCategoryExplanation =>
      'Transactions in these categories are left out of income and expense totals and budgets. The suggested type comes from the parent category, or else from whether the money mostly comes in or goes out.';

  @override
  String get assistantUntypedCategorySummary => 'Categories that are neither income nor expense';

  @override
  String get assistantUsualTransferExplanation =>
      'The same payee or memo was recorded before as a transfer to this account, but these transactions are not. Those that already have a category also repeat the amount of the earlier transfers. Recorded as transfers, they keep the balances of both accounts right. When it went to more than one account, pick the right one for each transaction.';

  @override
  String get assistantUsualTransferSummary => 'Transactions that were transfers before';

  @override
  String get assistantWealthMovementExplanation =>
      'Buying or selling a house, a car or investments, or borrowing and repaying a loan, moves wealth between what you own and what you owe; it is not income or spending. Recorded in income and expense categories it inflates both and hides your real cash flow. Record these as transfers to an asset or loan account.';

  @override
  String get assistantWealthMovementSummary => 'Large amounts that look like buying, selling or borrowing';

  @override
  String get availableOn => 'Available on';

  @override
  String get averageCost => 'Average cost';

  @override
  String get averages => 'Averages';

  @override
  String get avgLabel => 'Avg: ';

  @override
  String get badDateFormat => 'Bad Date Format';

  @override
  String get banks => 'Banks';

  @override
  String browserFileMissing(String fileName) {
    return '$fileName no longer exists.';
  }

  @override
  String browserOpenDenied(String fileName) {
    return 'The browser did not allow fMoney to open $fileName.';
  }

  @override
  String browserWriteDenied(String fileName) {
    return 'The browser did not allow fMoney to save to $fileName.';
  }

  @override
  String get budget => 'Budget';

  @override
  String get budgetAccuracyActualZero => 'Actual amount is zero. Cannot calculate percentages.';

  @override
  String get budgetAccuracyBothZero => 'Both budgeted and actual amounts are zero. Accuracy is undefined.';

  @override
  String budgetAccuracyPercent(String value) {
    return 'Accuracy:    $value%';
  }

  @override
  String get budgetedPerMonth => 'Budgeted/M';

  @override
  String get budgetedPerYear => 'Budgeted/Y';

  @override
  String budgetVariancePercent(String value) {
    return 'Variance:    $value%';
  }

  @override
  String get budgetVarianceUndefined => 'Budgeted amount is zero. Variance is undefined.';

  @override
  String get buildNumberLabel => 'Build Number:';

  @override
  String get buySellDividend => 'Record a trade or a dividend in an investment account.';

  @override
  String get cancel => 'Cancel';

  @override
  String get cannotMoveCategoryUnderItself => 'Cannot move a category under itself or one of its subcategories.';

  @override
  String cardStatementMismatchSummary(
    String from,
    String to,
    String charges,
    String balance,
    String paid,
    String date,
    String difference,
  ) {
    return 'Statement from $from to $to: charges $charges, balance $balance. The payment of $paid on $date is off by $difference: transactions are missing or extra.';
  }

  @override
  String cardStatementPaidSummary(String from, String to, String charges, String balance, String paid, String date) {
    return 'Statement from $from to $to: charges $charges, balance $balance. Paid $paid on $date.';
  }

  @override
  String cardStatementUnpaidSummary(String from, String to, String charges, String balance) {
    return 'Not paid since $from: charges $charges, $balance owed on $to.';
  }

  @override
  String get cash => 'Cash';

  @override
  String get cashFlow => 'Cash flow';

  @override
  String get categories => 'Categories';

  @override
  String categoriesCount(String count) {
    return '$count categories';
  }

  @override
  String get categoriesDescription => 'Classification of your money transactions.';

  @override
  String get category => 'Category';

  @override
  String get changeCategory => 'Change category';

  @override
  String get changePayee => 'Change payee';

  @override
  String get chart => 'Chart';

  @override
  String get chartNet => 'Net';

  @override
  String get chartUpperSpacer => 'CHART ';

  @override
  String get chartViewBar => 'Bar';

  @override
  String get chartViewPie => 'Pie';

  @override
  String get chatTruncatedSuffix => '\n...';

  @override
  String get checkForUpdatesMenuItem => 'Check for updates...';

  @override
  String get checkingOllamaStatus => 'Checking Ollama status...';

  @override
  String get chooseColumns => 'Choose Columns';

  @override
  String get claudeDesktop => 'Claude Desktop access';

  @override
  String get claudeDesktopConnected => 'Connected. Restart Claude Desktop if it is open.';

  @override
  String get claudeDesktopSetupFailed => 'Could not update Claude Desktop\'s settings file; it was left unchanged.';

  @override
  String get clearConversation => 'Clear conversation';

  @override
  String get clearConversationQuestion => 'Clear the whole conversation? This cannot be undone.';

  @override
  String get clearedBalance => 'Cleared balance';

  @override
  String get clearFilters => 'Clear Filters';

  @override
  String get close => 'Close';

  @override
  String get closedLabel => 'Closed';

  @override
  String get closeFile => 'Close file';

  @override
  String get closePosition => 'Close Position';

  @override
  String get collectionAccountAliases => 'Account aliases';

  @override
  String get collectionCurrencies => 'Currencies';

  @override
  String get collectionLoanPayments => 'Loan payments';

  @override
  String get collectionOnlineAccounts => 'Online accounts';

  @override
  String get collectionRentBuildings => 'Rental buildings';

  @override
  String get collectionRentUnits => 'Rental units';

  @override
  String get collectionSecurities => 'Securities';

  @override
  String get collectionStockSplits => 'Stock splits';

  @override
  String get collectionTransactionExtras => 'Transaction extras';

  @override
  String columnFilterName(String name) {
    return 'Column Filter ($name)';
  }

  @override
  String columnIndex(String index) {
    return 'Column $index';
  }

  @override
  String get confirm => 'Confirm';

  @override
  String get connectClaudeDesktop => 'Connect';

  @override
  String get connectClaudeDesktopDetails =>
      'Adds fMoney to Claude Desktop and turns on access. Restart Claude Desktop afterward.';

  @override
  String get content => 'Content:';

  @override
  String get contentGoesHere => 'Content goes here';

  @override
  String get continueLabel => 'Continue';

  @override
  String get copiedToClipboard => 'Copied to clipboard';

  @override
  String get copyChangesToClipboard => 'Copy list of changes to clipboard as text';

  @override
  String get copyConversation => 'Copy the whole conversation as plain text';

  @override
  String get copyListToClipboard => 'Copy list to clipboard';

  @override
  String get copyToClipboard => 'Copy to clipboard';

  @override
  String couldNotOpenUrl(String url) {
    return 'Could not open $url';
  }

  @override
  String countSelected(String count) {
    return '$count selected';
  }

  @override
  String countYears(String count) {
    return '$count years';
  }

  @override
  String get createAlias => 'Create name rule';

  @override
  String get credit => 'Credit';

  @override
  String get csvFileEmpty => 'CSV file is empty.';

  @override
  String get csvHeadersAreMissingOrEmpty => 'CSV headers are missing or empty.';

  @override
  String get csvImportCancelled => 'CSV import cancelled.';

  @override
  String get danglingTransfers => 'Dangling transfers';

  @override
  String danglingTransfersFound(String count) {
    return '$count dangling transfers have been found';
  }

  @override
  String get darkMode => 'Dark mode';

  @override
  String get dataPreviewFirst5Rows => 'Data Preview (First 5 rows):';

  @override
  String get date => 'Date';

  @override
  String get day => 'Day';

  @override
  String get debit => 'Debit';

  @override
  String get delete => 'Delete';

  @override
  String deleteBlockedByReferences(String count) {
    return 'Cannot delete: still used by $count record(s).';
  }

  @override
  String get deleteSelectedItems => 'Delete selected item(s)';

  @override
  String deleteSelectedItemsQuestion(String count, String items) {
    return 'Are you sure you want to delete the $count selected $items?';
  }

  @override
  String deleteThisItemQuestion(String item) {
    return 'Are you sure you want to delete this $item?';
  }

  @override
  String get description => 'Description';

  @override
  String get descriptionPayee => 'Description/Payee';

  @override
  String get details => 'Details';

  @override
  String get difference => 'Difference';

  @override
  String get discardChanges => 'Don\'t Save';

  @override
  String get distribution => 'Distribution';

  @override
  String get dividend => 'Dividend';

  @override
  String get done => 'Done';

  @override
  String get download => 'Download';

  @override
  String get downloadAsCsvZip => 'Download as CSV-ZIP';

  @override
  String get downloadAsSqlite => 'Download as SQLite';

  @override
  String downloadingUpdate(String version) {
    return 'Downloading fMoney $version...';
  }

  @override
  String get dropFilesHere => 'Drop files here';

  @override
  String get duplicate => 'Duplicate';

  @override
  String get edit => 'Edit';

  @override
  String editedElapsed(String elapsed) {
    return 'Edited $elapsed';
  }

  @override
  String get editSelectedItems => 'Edit selected item(s)';

  @override
  String elapsedElapsed(String elapsed) {
    return 'Elapsed: $elapsed';
  }

  @override
  String emptyListDueToFilters(String items) {
    return 'Nothing in $items matches these filters:';
  }

  @override
  String emptyListMessage(String items) {
    return 'Nothing to show in $items';
  }

  @override
  String get emptyStateHintNoMatch => 'Try other words, or clear the filters.';

  @override
  String get emptyStateHintNoSelection => 'Select an item in the list to see it here.';

  @override
  String get emptyStateHintNoTransactions => 'Import a bank file or type them in.';

  @override
  String get enableBankingApplicationId => 'Application ID';

  @override
  String get enableBankingBankName => 'Bank name, as Enable Banking lists it (for example Activo Bank)';

  @override
  String get enableBankingChoosePrivateKey => 'Choose the private key file (.pem)';

  @override
  String get enableBankingConnecting => 'Connecting to your bank...';

  @override
  String get enableBankingCountry => 'Bank country code (for example PT)';

  @override
  String get enableBankingDownloading => 'Downloading transactions from your bank...';

  @override
  String enableBankingError(String error) {
    return 'Enable Banking could not complete the request: $error';
  }

  @override
  String get enableBankingNoAccounts =>
      'The bank gave access to no account. Link your accounts to the application in the Enable Banking control panel, then try again.';

  @override
  String get enableBankingNoAuthorizationCode =>
      'That address has no authorization code. Copy the full address the bank sent you to.';

  @override
  String get enableBankingNoTransactions => 'The bank returned no booked transaction for the last 90 days.';

  @override
  String get enableBankingPasteAddress => 'Address after approval';

  @override
  String get enableBankingPasteAddressHelp =>
      'Approve the access in the bank page that just opened in your browser. The bank then sends you to your redirect URL: the page may not load, but copy the full address from the browser address bar and paste it here.';

  @override
  String get enableBankingPickAccount => 'Pick the bank account to download';

  @override
  String get enableBankingPrivateKeyLoaded => 'Private key loaded (choose again to replace it)';

  @override
  String get enableBankingRedirectUrl => 'Redirect URL registered for the application';

  @override
  String get enableBankingSettings => 'Enable Banking connection';

  @override
  String get enableBankingSettingsHelp =>
      '1. Sign up at [enablebanking.com](https://enablebanking.com/sign-in/) and register a **Production** application. Save the private key file (`.pem`) it downloads.\n2. Add a redirect URL to the application, for example `https://localhost/`.\n3. Activate the application by linking your own bank accounts to it.\n4. Fill in the fields below with the same values.';

  @override
  String get enableBankingSettingsIncomplete =>
      'Fill in every field and choose the private key to connect to your bank.';

  @override
  String enterValueFor(String name) {
    return 'Enter $name';
  }

  @override
  String entriesCount(String count) {
    return '$count entries';
  }

  @override
  String get error => 'Error';

  @override
  String errorImportingCsvError(String error) {
    return 'Error importing CSV: $error';
  }

  @override
  String errorImportingXlsxError(String error) {
    return 'Error importing XLSX: $error';
  }

  @override
  String get errorInvalidResponseFromOllama => 'Error: Invalid response from Ollama';

  @override
  String errorWithReason(String reason) {
    return 'Error: $reason';
  }

  @override
  String get event => 'Event';

  @override
  String get events => 'Events';

  @override
  String get eventTolerances => 'Event Tolerances';

  @override
  String get expenseLabel => 'Expense';

  @override
  String get expensePredictions => 'Expense predictions';

  @override
  String get expenses => 'Expenses';

  @override
  String get failedToExtractTextFromImage => 'Failed to extract text from image.';

  @override
  String get fieldAccount => 'Account';

  @override
  String get fieldAccountId => 'Account ID';

  @override
  String get fieldAccountIdentifier => 'Account ID';

  @override
  String get fieldAccountIsOpen => 'Account is open';

  @override
  String get fieldActivity => 'Activity';

  @override
  String get fieldActivityAmount => 'Activity Amount';

  @override
  String get fieldActivityProfit => 'Activity Profit';

  @override
  String get fieldAddress => 'Address';

  @override
  String get fieldAmount => 'Amount';

  @override
  String get fieldAmountNormalized => 'Amount(USD)';

  @override
  String get fieldBalance => 'Balance';

  @override
  String get fieldBalanceNative => 'Native Balance';

  @override
  String get fieldBalanceNormalized => 'Balance(USD)';

  @override
  String get fieldBegins => 'Begins';

  @override
  String get fieldBudget => 'Budget';

  @override
  String get fieldBudgetBalance => 'Budget Balance';

  @override
  String get fieldBudgetBalanceDate => 'Budget Balance Date';

  @override
  String get fieldBudgetedDate => 'Budgeted Date';

  @override
  String get fieldBuilding => 'Building';

  @override
  String get fieldCategories => 'Categories';

  @override
  String get fieldCategory => 'Category';

  @override
  String get fieldCategoryForInterest => 'Category for Interest';

  @override
  String get fieldCategoryForPrincipal => 'Category for Principal';

  @override
  String get fieldColor => 'Color';

  @override
  String get fieldCommission => 'Commission';

  @override
  String get fieldCultureCode => 'Culture Code';

  @override
  String get fieldCurrency => 'Currency';

  @override
  String get fieldCuspid => 'CUSPID';

  @override
  String get fieldDate => 'Date';

  @override
  String get fieldDateReceived => 'Date Received';

  @override
  String get fieldDates => 'Dates';

  @override
  String get fieldDenominator => 'Denominator';

  @override
  String get fieldDescription => 'Description';

  @override
  String get fieldDividend => 'Dividend';

  @override
  String get fieldDuration => 'Duration';

  @override
  String get fieldEnds => 'Ends';

  @override
  String get fieldEstimatedValue => 'Estimated Value';

  @override
  String get fieldExpenseInterest => '  Expense-Interest';

  @override
  String get fieldExpenseMaintenance => '  Expense-Maintenance';

  @override
  String get fieldExpenseManagement => '  Expense-Management';

  @override
  String get fieldExpenseRepair => '  Expense-Repair';

  @override
  String get fieldExpenses => 'Expenses';

  @override
  String get fieldExpenseTaxes => '  Expense-Taxes';

  @override
  String get fieldExpenseTransactionCount => 'E#';

  @override
  String get fieldFees => 'Fees';

  @override
  String get fieldFitid => 'FITID';

  @override
  String get fieldFlags => 'Flags';

  @override
  String get fieldFrequency => 'Frequency';

  @override
  String get fieldHolding => 'Holding';

  @override
  String get fieldHoldingsValue => 'Holdings Value';

  @override
  String get fieldHoldingValue => 'Holding Value';

  @override
  String get fieldIncomeTransactionCount => 'I#';

  @override
  String get fieldInterest => 'Interest';

  @override
  String get fieldLandValue => 'Land Value';

  @override
  String get fieldLastBalance => 'Last Balance';

  @override
  String get fieldLastPrice => 'Last Price';

  @override
  String get fieldLastRatio => 'Last Ratio';

  @override
  String get fieldLastSync => 'Last Sync';

  @override
  String get fieldLatestPrice => 'Latest Price';

  @override
  String get fieldLevel => 'Level';

  @override
  String get fieldLoad => 'Load';

  @override
  String get fieldMarkUpDown => 'Markup/Markdown';

  @override
  String get fieldMemo => 'Memo';

  @override
  String get fieldMergeDate => 'Merge Date';

  @override
  String get fieldName => 'Name';

  @override
  String get fieldNetValue => 'Net Value';

  @override
  String get fieldNote => 'Note';

  @override
  String get fieldNumerator => 'Numerator';

  @override
  String get fieldOfxAccountId => 'OFX Account ID';

  @override
  String get fieldOnlineAccount => 'Online Account';

  @override
  String get fieldOpeningBalance => 'Opening Balance';

  @override
  String get fieldOriginalPayee => 'Original Payee';

  @override
  String get fieldOwnershipName1 => 'Owner 1';

  @override
  String get fieldOwnershipName2 => 'Owner 2';

  @override
  String get fieldOwnershipPercentage1 => 'Owner 1 Share';

  @override
  String get fieldOwnershipPercentage2 => 'Owner 2 Share';

  @override
  String get fieldPaidOn => 'Paid On';

  @override
  String get fieldParentId => 'Parent ID';

  @override
  String get fieldPattern => 'Pattern';

  @override
  String get fieldPatterns => 'Patterns';

  @override
  String get fieldPayee => 'Payee';

  @override
  String get fieldPayeeOrTransfer => 'Payee/Transfer';

  @override
  String get fieldPayment => 'Payment';

  @override
  String get fieldPeople => 'People';

  @override
  String get fieldPrice => 'Price';

  @override
  String get fieldPriceAdjusted => 'Price A.S.';

  @override
  String get fieldPrincipal => 'Principal';

  @override
  String get fieldProfit => 'Profit';

  @override
  String get fieldPurchasedDate => 'Purchased Date';

  @override
  String get fieldPurchasedPrice => 'Purchased Price';

  @override
  String get fieldRatePercent => 'Rate %';

  @override
  String get fieldRatio => 'Ratio';

  @override
  String get fieldReceiverStatus => 'RS';

  @override
  String get fieldRecipientAccount => 'Recipient account';

  @override
  String get fieldRecipientMemo => 'Recipient memo';

  @override
  String get fieldReconciledDate => 'Reconciled Date';

  @override
  String get fieldReconcileWarning => 'Reconcile Warning';

  @override
  String get fieldRef => 'Ref';

  @override
  String get fieldReference => 'Reference';

  @override
  String get fieldRentalCategoryForIncome => 'Income Category';

  @override
  String get fieldRentalCategoryForInterest => 'Interest Category';

  @override
  String get fieldRentalCategoryForMaintenance => 'Maintenance Category';

  @override
  String get fieldRentalCategoryForManagement => 'Management Category';

  @override
  String get fieldRentalCategoryForRepairs => 'Repairs Category';

  @override
  String get fieldRentalCategoryForTaxes => 'Taxes Category';

  @override
  String get fieldRenter => 'Renter';

  @override
  String get fieldRevenue => 'Revenue';

  @override
  String get fieldSalesTax => 'Sales Tax';

  @override
  String get fieldSecurity => 'Security';

  @override
  String get fieldSender => 'Sender';

  @override
  String get fieldSenderMemo => 'Sender memo';

  @override
  String get fieldSenderStatus => 'SS';

  @override
  String get fieldSentOn => 'Sent on';

  @override
  String get fieldSplit => 'Split';

  @override
  String get fieldStatus => 'Status';

  @override
  String get fieldStockValue => 'Stock Value';

  @override
  String get fieldSum => 'Sum';

  @override
  String get fieldSumRollup => 'Sum~';

  @override
  String get fieldSymbol => 'Symbol';

  @override
  String get fieldSyncGuid => 'Sync GUID';

  @override
  String get fieldTaxable => 'Taxable';

  @override
  String get fieldTaxableUpper => 'TAXABLE';

  @override
  String get fieldTaxDate => 'Tax Date';

  @override
  String get fieldTaxes => 'Taxes';

  @override
  String get fieldTaxRefNum => 'Tax Reference';

  @override
  String get fieldTaxYear => 'Tax Year';

  @override
  String get fieldTrades => 'Trades';

  @override
  String get fieldTradeType => 'Trade Type';

  @override
  String get fieldTransaction => 'Transaction';

  @override
  String get fieldTransactionCount => '#T';

  @override
  String get fieldTransactionCountRollup => '#T~';

  @override
  String get fieldTransactions => 'Transactions';

  @override
  String get fieldTransfer => 'Transfer';

  @override
  String get fieldTransferSplit => 'Transfer Split';

  @override
  String get fieldTroubleshoot => 'Troubleshoot';

  @override
  String get fieldType => 'Type';

  @override
  String get fieldUnits => 'Units';

  @override
  String get fieldUnitsAdjusted => 'Units A.S.';

  @override
  String get fieldUpdated => 'Updated';

  @override
  String get fieldWebSite => 'Website';

  @override
  String get fieldWithholding => 'Withholding';

  @override
  String fileChangedOnDisk(String fileName) {
    return '$fileName was changed by another app since it was opened. Use Save As to save your changes to a new file.';
  }

  @override
  String get fileLocationMenuItem => 'File location...';

  @override
  String get fileLocationNotSupportedOnMobile => 'Opening the file location is only supported on desktop platforms.';

  @override
  String get fileMenuTooltip => 'File menu';

  @override
  String fileNoLongerExists(String fileName) {
    return '$fileName no longer exists. Use Save As to save your changes to a new file.';
  }

  @override
  String get filter => 'filter';

  @override
  String get findMissingTransfers => 'Find missing transfers';

  @override
  String get findSimilarPayees => 'Find similar payees';

  @override
  String get finish => 'Finish';

  @override
  String get fmoney => 'fMoney';

  @override
  String get forAccessingTwelveData => 'for accessing https://twelvedata.com';

  @override
  String get forSpacer => ' for ';

  @override
  String get freeStyle => 'Free style';

  @override
  String get fromAccount => 'From Account';

  @override
  String get fromCategory => 'From category';

  @override
  String get fromPayee => 'From payee';

  @override
  String get fullPromptSentToAi => 'Full Prompt Sent to AI';

  @override
  String get general => 'General';

  @override
  String get getLatestPrice => 'Get latest price';

  @override
  String get hideClosedAccounts => 'Hide closed accounts';

  @override
  String importedTransactionsIntoAccount(String count, String account) {
    return 'Imported - $count transactions into \"$account\"';
  }

  @override
  String importFileHasMultipleAccounts(String fileType, String count) {
    return 'This $fileType file contains transactions for $count accounts. Export one file per account and import each one separately.';
  }

  @override
  String importFileType(String fileType) {
    return 'Import $fileType';
  }

  @override
  String get importFromBank => 'Download from my bank';

  @override
  String get importFromBankDescription =>
      'Download the last 90 days of transactions from a European bank, through your own free Enable Banking application.';

  @override
  String get importFromQfxQifXlsxCsvDescription =>
      'A statement or export from your bank. CSV, Excel, OFX, QFX, QIF and PDF are recognized automatically.';

  @override
  String get importFromQfxQifXlsxCsvFile => 'Import a file';

  @override
  String get importInvalidNumberEntered => 'Enter valid numbers before recording.';

  @override
  String importNoMatchingAccountsWithId(String fileType, String id) {
    return 'Import - No matching \"$fileType\" accounts with ID \"$id\"';
  }

  @override
  String importRowsParsedAndSkipped(String fileType, String imported, String skipped) {
    return '$fileType import parsed $imported entries and skipped $skipped unreadable rows.';
  }

  @override
  String get importTransactions => 'Add transactions';

  @override
  String get importTransactionToAccount => 'Import transaction to account';

  @override
  String importUnableToReadFile(String error) {
    return 'Unable to read the file: $error';
  }

  @override
  String get importWord => 'Import';

  @override
  String get includeAssetAccounts => 'Include Asset Accounts';

  @override
  String get includeClosedAccountsInFinder => 'Include closed accounts';

  @override
  String get incomeLabel => 'Income';

  @override
  String get incomes => 'Incomes';

  @override
  String get info => 'Info';

  @override
  String get installAndRestart => 'Install and Restart';

  @override
  String get installAppMenuItem => 'Install App...';

  @override
  String get installOllamaNow => 'Install Ollama now';

  @override
  String get interest => 'Interest';

  @override
  String get investment => 'Investment';

  @override
  String get investments => 'Investments';

  @override
  String get investmentTransaction => 'Buy, sell or dividend';

  @override
  String get investmentType => 'Investment Type';

  @override
  String get item => 'Item';

  @override
  String get keepAllTransactionsToTheirCurrentCategories => 'Keep all transactions to their current categories';

  @override
  String get language => 'Language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageFrench => 'Français';

  @override
  String get languagePortuguese => 'Português';

  @override
  String get languageSpanish => 'Español';

  @override
  String get largestTransactions => 'Largest transactions';

  @override
  String get lastReconciled => 'Last reconciled';

  @override
  String get later => 'Later';

  @override
  String get licenses => 'Licenses';

  @override
  String get licensesDescription =>
      'fMoney is built using open-source software. View the licenses for all packages used in this application.';

  @override
  String get lifeTimePnl => 'Lifetime profit & loss';

  @override
  String get list => 'List';

  @override
  String get loanPayment => 'Loan Payment';

  @override
  String get loss => 'Loss';

  @override
  String get maintenance => 'Maintenance';

  @override
  String get management => 'Management';

  @override
  String get manualBulkTextInput => 'Paste or type transactions';

  @override
  String get manualBulkTextInputDescription =>
      'Copy the dates, descriptions and amounts from your online statement, then paste them.';

  @override
  String get marketPrice => 'Market price';

  @override
  String get matchingTransaction => 'Found matching transactions';

  @override
  String get maxLabel => 'Max: ';

  @override
  String get memo => 'Memo';

  @override
  String get menuFile => 'File';

  @override
  String get menuView => 'View';

  @override
  String get menuWindow => 'Window';

  @override
  String get merge => 'Merge';

  @override
  String get mergeItems => 'Merge item(s)';

  @override
  String mergeTransactionsCount(String count) {
    return 'Merge $count transactions';
  }

  @override
  String mergeTransactionsIntoCategory(String from, String to) {
    return 'Use this option to merge transactions from \"$from\" into \"$to\".';
  }

  @override
  String get messageDetails => 'Message Details';

  @override
  String get minLabel => 'Min: ';

  @override
  String get missingTransfer => 'Missing Transfer';

  @override
  String get month => 'Month';

  @override
  String get monthlyActual => 'Monthly Actual';

  @override
  String get monthlyBudgeted => 'Monthly Budgeted';

  @override
  String get moveCategory => 'Move Category';

  @override
  String moveCategoryAsChild(String from, String to) {
    return 'Use this option to move \"$from\" as a child category of \"$to\".';
  }

  @override
  String multipleSelectionCount(String count) {
    return 'Multiple selection.($count)';
  }

  @override
  String get mutationAdded => 'added';

  @override
  String get mutationDeleted => 'deleted';

  @override
  String get mutationModified => 'modified';

  @override
  String get navAccounts => 'Accounts';

  @override
  String get navAccountsTooltip => 'Your bank, credit card, loan and investment accounts';

  @override
  String get navAliases => 'Name rules';

  @override
  String get navAliasesTooltip => 'Rules that turn bank text into a payee name';

  @override
  String get navAssistant => 'Assistant';

  @override
  String get navAssistantTooltip => 'Checks your bookkeeping and suggests fixes';

  @override
  String get navCashflow => 'Cash flow';

  @override
  String get navCashflowTooltip => 'Where your money comes from and where it goes';

  @override
  String get navCategories => 'Categories';

  @override
  String get navCategoriesTooltip => 'Groups such as Groceries or Salary that sort your money';

  @override
  String get navEvents => 'Events';

  @override
  String get navEventsTooltip => 'Your life events';

  @override
  String get navInvestments => 'Investments';

  @override
  String get navInvestmentsTooltip => 'Buys, sells and dividends';

  @override
  String get navPayees => 'Payees';

  @override
  String get navPayeesTooltip => 'The people and businesses you pay or get paid by';

  @override
  String get navRentals => 'Rentals';

  @override
  String get navRentalsDetails =>
      'Show the Rentals view, to track the income and expenses of the properties you rent out.';

  @override
  String get navRentalsTooltip => 'Income and expenses of your rental properties';

  @override
  String get navStocks => 'Stocks';

  @override
  String get navStocksTooltip => 'Your stocks and funds, with their prices';

  @override
  String get navTransactions => 'Transactions';

  @override
  String get navTransactionsTooltip => 'Every transaction, from all your accounts';

  @override
  String get navTransfers => 'Transfers';

  @override
  String get navTransfersTooltip => 'Money moved between your own accounts';

  @override
  String get networth => 'Net worth';

  @override
  String get never => 'Never';

  @override
  String get newBankAccount => 'New Bank Account';

  @override
  String get newFile => 'New File...';

  @override
  String newItemLabel(String item) {
    return 'New $item';
  }

  @override
  String get newMenuItem => 'New';

  @override
  String get noAccounts => 'No accounts';

  @override
  String get noAccountSelected => 'No account selected';

  @override
  String get noBudgetIncomeCategoryFound => 'No budget income category found';

  @override
  String get noDataRowsToPreview => 'No data rows to preview.';

  @override
  String get noDataToDisplay => 'No data to display';

  @override
  String get noDateRangeYet => 'No date range yet';

  @override
  String noFieldsFoundForItem(String item) {
    return 'No fields found for $item';
  }

  @override
  String get noImageFoundInClipboard => 'No image found in clipboard.';

  @override
  String get noItems => 'No items';

  @override
  String get noItemSelected => 'No item selected';

  @override
  String get noItemsToDelete => 'No items to delete';

  @override
  String noItemsWereTitle(String title) {
    return 'No items were $title';
  }

  @override
  String get noMatchingAliases => 'No name rule matches the selected transactions';

  @override
  String get noMatchingTransactions => 'No matching transactions';

  @override
  String get noneLabel => 'None';

  @override
  String noneWithTitle(String title) {
    return 'None $title';
  }

  @override
  String get noPicker => 'no picker';

  @override
  String get noRelatedTransactions => 'No related transactions';

  @override
  String get noRowsFoundWith3OrMoreColumns => 'No rows found with 3 or more columns.';

  @override
  String get noSecuritySelected => 'No security selected';

  @override
  String get noSheetXmlFoundInXlsxFile => 'No sheet XML found in XLSX file.';

  @override
  String get noSimilarPayeesFound => 'No similar payees found';

  @override
  String get noStockSelected => 'No stock selected';

  @override
  String get notFound => '- not found -';

  @override
  String get nothingToImport => 'Nothing to import';

  @override
  String get noTransactions => 'No transactions';

  @override
  String get noValidEntriesFoundInCsvToImport => 'No valid entries found in CSV to import.';

  @override
  String get noValidEntriesFoundInXlsxToImport => 'No valid entries found in XLSX to import.';

  @override
  String get ocr => 'OCR';

  @override
  String get ollamaAiAssistant => 'Ollama AI Assistant';

  @override
  String get ollamaIsRequiredToUseTheAiAssistantClickBelowToInstallIt =>
      'Ollama is required to use the AI assistant. Click below to install it.';

  @override
  String get openFile => 'Open File...';

  @override
  String get openMenuItem => 'Open...';

  @override
  String get optional => 'optional';

  @override
  String get orChangeToCategory => 'or change to category';

  @override
  String get packageNameLabel => 'Package Name:';

  @override
  String get payee => 'Payee';

  @override
  String get payeeAliasesDescription => 'Rules that turn bank text into a payee name.';

  @override
  String get payeeMatch => 'Payee Match';

  @override
  String get payees => 'Payees';

  @override
  String payeesSimilarTo(String payee) {
    return 'Payees similar to \"$payee\"';
  }

  @override
  String get pendingChanges => 'Unsaved changes';

  @override
  String get pickAccountToImportTo => 'Pick account to import to';

  @override
  String pickDifferentCategoryThan(String category) {
    return 'Pick a different category than \"$category\".';
  }

  @override
  String get platformAndroid => 'Android';

  @override
  String get platformDesktop64bitSoftware => 'Desktop 64bit Software.';

  @override
  String get platformDesktopIntelSiliconSoftware => 'Desktop Intel & Silicon Software.';

  @override
  String get platformDesktopSoftware => 'Desktop Software.';

  @override
  String get platformIos => 'iOS';

  @override
  String get platformLinux => 'Linux';

  @override
  String get platformMacos => 'macOS';

  @override
  String get platformMobileComingSoon => 'Coming soon. Developers can build it from the source code on GitHub.';

  @override
  String get platformRunOnAnyOsWithMostBrowsers => 'Run on any OS with most browsers.';

  @override
  String get platformWebBrowser => 'Web Browser';

  @override
  String get platformWindows => 'Windows';

  @override
  String get pleaseMapAllFieldsDateDescriptionAmount => 'Please map all fields (Date, Description, Amount).';

  @override
  String get pleaseSelectDifferentAccounts => 'Please select different accounts';

  @override
  String get pnl => 'Profit & loss';

  @override
  String get policy => 'Policy';

  @override
  String get possibleTransferMatches => 'Possible transfer matches';

  @override
  String get preview => 'Preview';

  @override
  String get price => 'Price';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get privacyPolicyMarkdown =>
      '# Privacy Policy for fMoney App\n\n## 1. No Information Collected:\nfMoney does not collect any personal information from its users. We do not require users to provide any personal data such as name, email address, or any other identifying information.\n\n## 2. Information Usage:\nSince we do not collect any personal information, we do not use or share any information about our users.\n\n## 3. No Data Logged:\nfMoney does not log any data from its users.\n\n## 4. Contact Us:\nIf you have any questions or suggestions about our Privacy Policy, do not hesitate to contact us at questions@vteam.com.\n\n_________________\n\n\nBy using fMoney, you signify your acceptance of this Privacy Policy. If you do not agree to this policy, please do not use our application. Your continued use of the application following the posting of changes to this policy will be deemed your acceptance of those changes.\n';

  @override
  String get profit => 'Profit';

  @override
  String get propertiesToRentDescription => 'Properties to rent.';

  @override
  String get quantity => 'Quantity';

  @override
  String questionsQuestioncountTokensTokencount(String questionCount, String tokenCount) {
    return 'Questions: $questionCount | Tokens: $tokenCount';
  }

  @override
  String get range => 'Range';

  @override
  String get readLess => 'Read Less';

  @override
  String get readMore => 'Read More';

  @override
  String get rebalanceMenuItem => 'Recalculate balances';

  @override
  String get receiver => 'Receiver';

  @override
  String get reconcileAllMatches => 'Everything up to the statement date matches its balance: clear all, then finish.';

  @override
  String get reconcileAllToDate => 'Everything to date';

  @override
  String get reconcileClearAll => 'Clear all';

  @override
  String get reconciledBalance => 'Reconciled balance';

  @override
  String get reconciledStatusLocked => 'Reconciled transactions cannot change status.';

  @override
  String reconciledTransactionsCount(String count) {
    return '$count transactions reconciled';
  }

  @override
  String get reconcileFinishAndNext => 'Finish and next';

  @override
  String get reconcileInstructions => 'Set each transaction on the statement to C until the difference is zero.';

  @override
  String get reconcileNextStatement => 'Next statement';

  @override
  String get reconcileUndoClearAll => 'Undo clear all';

  @override
  String get reconcileWithStatement => 'Reconcile with a statement';

  @override
  String get recordATransferBetweenTwoAccounts => 'Convert as Transfer';

  @override
  String get recordTransfer => 'Move money between accounts';

  @override
  String get recurring => 'Recurring';

  @override
  String get refreshList => 'Refresh list';

  @override
  String get refreshPrice => 'Refresh price';

  @override
  String get rental => 'Rental';

  @override
  String get rentalPropertyNotFound => 'Rental property not found';

  @override
  String get rentals => 'Rentals';

  @override
  String get renters => 'Renters';

  @override
  String get repairs => 'Repairs';

  @override
  String get requestWasCancelled => 'Request was cancelled.';

  @override
  String rowIndex(String index) {
    return 'Row $index';
  }

  @override
  String get runOllama => 'Run Ollama';

  @override
  String get sankey => 'Money flow';

  @override
  String get sankeyAllCategories => 'All categories';

  @override
  String get sankeyAveragePerMonth => 'Per month';

  @override
  String get sankeyAveragePerYear => 'Per year';

  @override
  String get sankeyBankAndCash => 'Bank & cash';

  @override
  String get sankeyChangeVsPrevious => 'vs previous period';

  @override
  String sankeyCoverage(String percent) {
    return '$percent of money moved is categorized';
  }

  @override
  String get sankeyDebtPaydown => 'Debt paydown';

  @override
  String get sankeyEarnedIncome => 'Earned income';

  @override
  String get sankeyHint => 'Click a category to see its subcategories, double-click to view its transactions';

  @override
  String get sankeyInvestmentIncome => 'Investment income';

  @override
  String get sankeyMoneyIn => 'Money in';

  @override
  String get sankeyMoneyOut => 'Money out';

  @override
  String sankeyOfIncome(String percent) {
    return '$percent of income';
  }

  @override
  String sankeyOther(String count) {
    return 'Other ($count)';
  }

  @override
  String get sankeyOverspent => 'Overspent';

  @override
  String get sankeySaved => 'Saved';

  @override
  String get sankeyShare => 'Share';

  @override
  String get sankeyUncategorized => 'Uncategorized';

  @override
  String get sankeyUntrackedTransfers => 'Untracked transfers';

  @override
  String get save => 'Save';

  @override
  String get saveAs => 'Save As...';

  @override
  String get saveAsCsvZip => 'Save As CSV-ZIP...';

  @override
  String get saveAsSqlite => 'Save As SQLite...';

  @override
  String get savingFile => 'Saving…';

  @override
  String get savingLabel => 'Saving';

  @override
  String get searchForPayee => 'Search for Payee';

  @override
  String securitySymbolInvalid(String symbol) {
    return 'Security \"$symbol\" is not valid';
  }

  @override
  String selectAllCount(String count) {
    return 'Select all $count';
  }

  @override
  String get selectARentalPropertyToSeeItsPL => 'Select a rental property to see its profit & loss';

  @override
  String get selectCategory => 'Select a category';

  @override
  String get selectColumn => 'Select column';

  @override
  String get selectDate => 'Select date';

  @override
  String get selectHeaderRow => 'Select Header Row';

  @override
  String get selectTheRowThatContainsTheColumnHeadersAutomaticallySelectedBasedOnContent =>
      'Select the row that contains the column headers (automatically selected based on content):';

  @override
  String get selectValidAccounts => 'Select valid accounts.';

  @override
  String get send => 'Send';

  @override
  String get sender => 'Sender';

  @override
  String get setApiKey => 'Set API Key';

  @override
  String get settings => 'Settings';

  @override
  String get settingsMenuItem => 'Settings...';

  @override
  String get setUpClaudeDesktop => 'Set up Claude Desktop';

  @override
  String get shares => 'Shares';

  @override
  String get shortcutZoomDecrease => 'Cmd/Ctrl -';

  @override
  String get shortcutZoomIncrease => 'Cmd/Ctrl +';

  @override
  String get shortcutZoomReset => 'Cmd/Ctrl 0';

  @override
  String get showEveryPattern => 'Show every pattern';

  @override
  String showingFirstMaxrowsOfRowcountEligibleRows(String maxRows, String rowCount) {
    return 'Showing first $maxRows of $rowCount eligible rows';
  }

  @override
  String showingRowcountEligibleRowsExcludedRowsWith3Columns(String rowCount) {
    return 'Showing $rowCount eligible rows (excluded rows with < 3 columns)';
  }

  @override
  String get showList => 'Show list';

  @override
  String get showOneRowPerPayee => 'Show one row per payee';

  @override
  String get showPayeeTransactions => 'Show transactions for this payee';

  @override
  String get sidePanelExpandCollapseTooltip => 'Expand/collapse panel';

  @override
  String get skippingDuplicate => ' Skipping Duplicate ';

  @override
  String get smallScreenContentGoesHere => 'Small screen content goes here';

  @override
  String get split => 'Split';

  @override
  String splitRatio(String numerator, String denominator) {
    return '$numerator for $denominator';
  }

  @override
  String get splits => 'Splits';

  @override
  String get start => 'Start';

  @override
  String get statementDate => 'Statement date';

  @override
  String get stock => 'Stock';

  @override
  String get stocks => 'Stocks';

  @override
  String get stocksTrackingDescription => 'Stocks tracking.';

  @override
  String get stop => 'Stop';

  @override
  String get success => 'Success';

  @override
  String get suggestion => 'Suggestion';

  @override
  String get switchView => 'Switch view';

  @override
  String get symbol => 'Symbol';

  @override
  String get taxes => 'Taxes';

  @override
  String get themeColor => 'Theme color';

  @override
  String get themeColorBlue => 'Blue';

  @override
  String get themeColorGreen => 'Green';

  @override
  String get themeColorOrange => 'Orange';

  @override
  String get themeColorPink => 'Pink';

  @override
  String get themeColorPurple => 'Purple';

  @override
  String get themeColorTeal => 'Teal';

  @override
  String get themeColorYellow => 'Yellow';

  @override
  String get thinking => 'Thinking...';

  @override
  String get timeline => 'Timeline';

  @override
  String timestampTimestamp(String timestamp) {
    return 'Timestamp: $timestamp';
  }

  @override
  String get toAccount => 'To Account';

  @override
  String get toCategory => 'To category';

  @override
  String get toggleBrightness => 'Toggle brightness';

  @override
  String get toPayee => 'To payee';

  @override
  String get total => 'Total';

  @override
  String get totalTransactionAmount => 'Total Transaction Amount';

  @override
  String get trackYourStockPortfolioDescription => 'Track your stock portfolio.';

  @override
  String get transaction => 'Transaction';

  @override
  String get transactions => 'Transactions';

  @override
  String transactionsAddedCount(String count) {
    return '$count transactions added';
  }

  @override
  String transactionsAveraging(String count) {
    return '$count transactions averaging';
  }

  @override
  String get transactionsDescription => 'Details actions of your accounts.';

  @override
  String transactionsFoundInFileToImport(String count, String fileType, String account) {
    return '$count transactions found in $fileType file, to be imported into \"$account\"';
  }

  @override
  String get transactionSplit => 'Transaction split';

  @override
  String transactionsUpdatedCount(String count) {
    return '$count transactions updated';
  }

  @override
  String get transfer => 'Transfer';

  @override
  String get transfers => 'Transfers';

  @override
  String get transfersBetweenAccountsDescription => 'Transfers between accounts.';

  @override
  String transferScanSummary(String candidates, String accounts) {
    return 'Found $candidates possible transfer in $accounts transactions';
  }

  @override
  String get trend => 'Trend';

  @override
  String unableToOpenFile(String fileName) {
    return 'Unable to open $fileName';
  }

  @override
  String get units => 'Units';

  @override
  String get unknown => 'Unknown';

  @override
  String get unsavedChanges => 'Unsaved changes';

  @override
  String unsavedChangesDownloadMessage(String count) {
    return 'You have $count unsaved changes. Download a copy of the file with them before continuing?';
  }

  @override
  String unsavedChangesMessage(String count) {
    return 'You have $count unsaved changes. Save them before continuing?';
  }

  @override
  String unselectAllCount(String count) {
    return 'Unselect all $count';
  }

  @override
  String unsupportedFileType(String fileType) {
    return 'Unsupported file type $fileType';
  }

  @override
  String unsupportedImportFile(String fileName) {
    return 'fMoney can\'t import \"$fileName\". Use a CSV, Excel, OFX, QFX, QIF or PDF file.';
  }

  @override
  String updateAvailableMessage(String version, String currentVersion) {
    return 'fMoney $version is available (current version: $currentVersion).';
  }

  @override
  String get updateCannotInstallHere =>
      'This copy of fMoney can\'t replace itself where it is installed. Download the new version and replace this one.';

  @override
  String get updateCheckFailed => 'Could not check for updates. Check your internet connection and try again.';

  @override
  String updateFailed(String error) {
    return 'Could not install the update: $error';
  }

  @override
  String get useDemoData => 'Use Demo Data';

  @override
  String get value => 'Value';

  @override
  String get versionInformation => 'Version Information';

  @override
  String get versionLabel => 'Version:';

  @override
  String get viewClosedAccounts => 'View closed accounts';

  @override
  String get viewLicenses => 'View Licenses';

  @override
  String get viewMessageDetails => 'View message details';

  @override
  String get viewPromptDetails => 'View prompt details';

  @override
  String get warning => 'Warning';

  @override
  String get welcomeTagline => 'Your money, private and on your device.';

  @override
  String get welcomeToFmoney => 'Welcome to fMoney';

  @override
  String get welcomeToYourAiAccountant => 'Welcome to your AI Accountant';

  @override
  String get whoIsGettingYourMoney => 'Who is getting your money.';

  @override
  String get xlsxFileContainsNoDataRows => 'XLSX file contains no data rows.';

  @override
  String get xlsxFileContainsNoValidData => 'XLSX file contains no valid data.';

  @override
  String get xlsxImportCancelled => 'XLSX import cancelled.';

  @override
  String get year => 'Year';

  @override
  String get yearsUnit => 'years';

  @override
  String get yearUnit => 'year';

  @override
  String get zoom => 'Zoom';

  @override
  String get zoomActualSize => 'Actual Size';

  @override
  String get zoomIn => 'Zoom In';

  @override
  String get zoomOut => 'Zoom Out';
}
