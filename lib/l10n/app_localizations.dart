// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en'), Locale('es'), Locale('fr'), Locale('pt')];

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @aboutMenuItem.
  ///
  /// In en, this message translates to:
  /// **'About...'**
  String get aboutMenuItem;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @accountNames.
  ///
  /// In en, this message translates to:
  /// **'Account names'**
  String get accountNames;

  /// No description provided for @accounts.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get accounts;

  /// No description provided for @accountsDescription.
  ///
  /// In en, this message translates to:
  /// **'Your main assets.'**
  String get accountsDescription;

  /// No description provided for @activeLabel.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get activeLabel;

  /// No description provided for @actualPerMonth.
  ///
  /// In en, this message translates to:
  /// **'Actual/M'**
  String get actualPerMonth;

  /// No description provided for @actualPerYear.
  ///
  /// In en, this message translates to:
  /// **'Actual/Y'**
  String get actualPerYear;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @addInvestment.
  ///
  /// In en, this message translates to:
  /// **'Add investment'**
  String get addInvestment;

  /// No description provided for @addInvestmentTransaction.
  ///
  /// In en, this message translates to:
  /// **'Add Investment Transaction'**
  String get addInvestmentTransaction;

  /// No description provided for @addNewAccount.
  ///
  /// In en, this message translates to:
  /// **'Add new account'**
  String get addNewAccount;

  /// No description provided for @addNewAlias.
  ///
  /// In en, this message translates to:
  /// **'Add name rule'**
  String get addNewAlias;

  /// No description provided for @addNewCategory.
  ///
  /// In en, this message translates to:
  /// **'Add new category'**
  String get addNewCategory;

  /// No description provided for @addNewEvent.
  ///
  /// In en, this message translates to:
  /// **'Add new event'**
  String get addNewEvent;

  /// No description provided for @addNewTransactions.
  ///
  /// In en, this message translates to:
  /// **'Add transactions'**
  String get addNewTransactions;

  /// No description provided for @addTransactionBetweenTwoAccounts.
  ///
  /// In en, this message translates to:
  /// **'A transfer from one of your accounts to another.'**
  String get addTransactionBetweenTwoAccounts;

  /// No description provided for @addTransactionsMenuItem.
  ///
  /// In en, this message translates to:
  /// **'Add transactions...'**
  String get addTransactionsMenuItem;

  /// No description provided for @aiChangeAddAccount.
  ///
  /// In en, this message translates to:
  /// **'Add the account \"{name}\":'**
  String aiChangeAddAccount(String name);

  /// No description provided for @aiChangeAddEvent.
  ///
  /// In en, this message translates to:
  /// **'Add the event \"{name}\":'**
  String aiChangeAddEvent(String name);

  /// No description provided for @aiChangeCreateAlias.
  ///
  /// In en, this message translates to:
  /// **'Create the name rule \"{pattern}\" for the payee \"{payee}\". Transactions it renames ({count}):'**
  String aiChangeCreateAlias(String pattern, String payee, String count);

  /// No description provided for @aiChangeLinkTransfer.
  ///
  /// In en, this message translates to:
  /// **'Link these two transactions as one transfer:'**
  String get aiChangeLinkTransfer;

  /// No description provided for @aiChangeMakeTransfer.
  ///
  /// In en, this message translates to:
  /// **'Make these transactions ({count}) transfers to \"{account}\":'**
  String aiChangeMakeTransfer(String account, String count);

  /// No description provided for @aiChangeMergePayees.
  ///
  /// In en, this message translates to:
  /// **'Merge these payees into \"{payee}\" ({count} transactions move):'**
  String aiChangeMergePayees(String payee, String count);

  /// No description provided for @aiChangeSetCategory.
  ///
  /// In en, this message translates to:
  /// **'Set the category to \"{category}\" on these transactions ({count}):'**
  String aiChangeSetCategory(String category, String count);

  /// No description provided for @aiChangeUpdateEvent.
  ///
  /// In en, this message translates to:
  /// **'Change the event \"{name}\":'**
  String aiChangeUpdateEvent(String name);

  /// No description provided for @aiConfirmChangePendingNote.
  ///
  /// In en, this message translates to:
  /// **'Nothing is saved: the change stays pending until you save, and you can still discard it.'**
  String get aiConfirmChangePendingNote;

  /// No description provided for @aiConfirmChangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Apply the AI\'s change?'**
  String get aiConfirmChangeTitle;

  /// No description provided for @aiListCaption.
  ///
  /// In en, this message translates to:
  /// **'AI: {label}'**
  String aiListCaption(String label);

  /// No description provided for @aiNoMatchingAccountFound.
  ///
  /// In en, this message translates to:
  /// **'No matching account found. Select an account to continue.'**
  String get aiNoMatchingAccountFound;

  /// No description provided for @aiNoOpenAccountsAvailableForImport.
  ///
  /// In en, this message translates to:
  /// **'No open accounts are available for import.'**
  String get aiNoOpenAccountsAvailableForImport;

  /// No description provided for @aiPdfNotBankStatement.
  ///
  /// In en, this message translates to:
  /// **'No bank statement transactions were detected in this PDF.'**
  String get aiPdfNotBankStatement;

  /// No description provided for @aiReadingPdfStatement.
  ///
  /// In en, this message translates to:
  /// **'Reading PDF statement...'**
  String get aiReadingPdfStatement;

  /// No description provided for @aiShowFoundTransactions.
  ///
  /// In en, this message translates to:
  /// **'Show the {count} transactions found'**
  String aiShowFoundTransactions(String count);

  /// No description provided for @aiStatementAccountFoundLabel.
  ///
  /// In en, this message translates to:
  /// **'Account found'**
  String get aiStatementAccountFoundLabel;

  /// No description provided for @aiStatementAccountNotFoundSelectDestinationAccount.
  ///
  /// In en, this message translates to:
  /// **'was not found in your accounts. Please select the destination account.'**
  String get aiStatementAccountNotFoundSelectDestinationAccount;

  /// No description provided for @aiStatementBalance.
  ///
  /// In en, this message translates to:
  /// **'Statement balance'**
  String get aiStatementBalance;

  /// No description provided for @aiUnableToReadPdf.
  ///
  /// In en, this message translates to:
  /// **'Unable to read this PDF file.'**
  String get aiUnableToReadPdf;

  /// No description provided for @alias.
  ///
  /// In en, this message translates to:
  /// **'Name rule'**
  String get alias;

  /// No description provided for @aliases.
  ///
  /// In en, this message translates to:
  /// **'Name rules'**
  String get aliases;

  /// No description provided for @aliasPatternAnyCharacter.
  ///
  /// In en, this message translates to:
  /// **'Any character'**
  String get aliasPatternAnyCharacter;

  /// No description provided for @aliasPatternAnyText.
  ///
  /// In en, this message translates to:
  /// **'Any text'**
  String get aliasPatternAnyText;

  /// No description provided for @aliasPatternAnyTextOrNothing.
  ///
  /// In en, this message translates to:
  /// **'Any text, or nothing'**
  String get aliasPatternAnyTextOrNothing;

  /// No description provided for @aliasPatternAtLeast.
  ///
  /// In en, this message translates to:
  /// **'{item}, {min} or more times'**
  String aliasPatternAtLeast(String item, String min);

  /// No description provided for @aliasPatternBetween.
  ///
  /// In en, this message translates to:
  /// **'{item}, {min} to {max} times'**
  String aliasPatternBetween(String item, String min, String max);

  /// No description provided for @aliasPatternCharacterSet.
  ///
  /// In en, this message translates to:
  /// **'One of the characters “{set}”'**
  String aliasPatternCharacterSet(String set);

  /// No description provided for @aliasPatternChoice.
  ///
  /// In en, this message translates to:
  /// **'Choice {number}'**
  String aliasPatternChoice(String number);

  /// No description provided for @aliasPatternChoices.
  ///
  /// In en, this message translates to:
  /// **'One of these {count} choices'**
  String aliasPatternChoices(String count);

  /// No description provided for @aliasPatternDigit.
  ///
  /// In en, this message translates to:
  /// **'A digit'**
  String get aliasPatternDigit;

  /// No description provided for @aliasPatternEnd.
  ///
  /// In en, this message translates to:
  /// **'The end of the text'**
  String get aliasPatternEnd;

  /// No description provided for @aliasPatternExactly.
  ///
  /// In en, this message translates to:
  /// **'{item}, {min} times'**
  String aliasPatternExactly(String item, String min);

  /// No description provided for @aliasPatternExactText.
  ///
  /// In en, this message translates to:
  /// **'Matches a bank text or payee name equal to “{text}”, ignoring case'**
  String aliasPatternExactText(String text);

  /// No description provided for @aliasPatternGroup.
  ///
  /// In en, this message translates to:
  /// **'This group'**
  String get aliasPatternGroup;

  /// No description provided for @aliasPatternIgnoreCase.
  ///
  /// In en, this message translates to:
  /// **'Upper and lower case are treated the same'**
  String get aliasPatternIgnoreCase;

  /// No description provided for @aliasPatternInvalid.
  ///
  /// In en, this message translates to:
  /// **'This is not a valid regular expression'**
  String get aliasPatternInvalid;

  /// No description provided for @aliasPatternMatchCase.
  ///
  /// In en, this message translates to:
  /// **'Upper and lower case must match'**
  String get aliasPatternMatchCase;

  /// No description provided for @aliasPatternNoBetter.
  ///
  /// In en, this message translates to:
  /// **'No better pattern found. This one matches {count} transactions.'**
  String aliasPatternNoBetter(String count);

  /// No description provided for @aliasPatternNotCharacterSet.
  ///
  /// In en, this message translates to:
  /// **'One character other than “{set}”'**
  String aliasPatternNotCharacterSet(String set);

  /// No description provided for @aliasPatternNumber.
  ///
  /// In en, this message translates to:
  /// **'A number (one or more digits)'**
  String get aliasPatternNumber;

  /// No description provided for @aliasPatternOneOrMore.
  ///
  /// In en, this message translates to:
  /// **'{item}, one or more times'**
  String aliasPatternOneOrMore(String item);

  /// No description provided for @aliasPatternOptimize.
  ///
  /// In en, this message translates to:
  /// **'Optimize'**
  String get aliasPatternOptimize;

  /// No description provided for @aliasPatternOptional.
  ///
  /// In en, this message translates to:
  /// **'{item}, optional'**
  String aliasPatternOptional(String item);

  /// No description provided for @aliasPatternOther.
  ///
  /// In en, this message translates to:
  /// **'The pattern “{part}”'**
  String aliasPatternOther(String part);

  /// No description provided for @aliasPatternSpace.
  ///
  /// In en, this message translates to:
  /// **'A space'**
  String get aliasPatternSpace;

  /// No description provided for @aliasPatternStart.
  ///
  /// In en, this message translates to:
  /// **'The start of the text'**
  String get aliasPatternStart;

  /// No description provided for @aliasPatternSuggested.
  ///
  /// In en, this message translates to:
  /// **'Suggested pattern, matches {count} transactions (now {current}):'**
  String aliasPatternSuggested(String count, String current);

  /// No description provided for @aliasPatternText.
  ///
  /// In en, this message translates to:
  /// **'The text “{text}”'**
  String aliasPatternText(String text);

  /// No description provided for @aliasPatternUseSuggestion.
  ///
  /// In en, this message translates to:
  /// **'Use'**
  String get aliasPatternUseSuggestion;

  /// No description provided for @aliasPatternWholeText.
  ///
  /// In en, this message translates to:
  /// **'It must match the whole bank text or payee name'**
  String get aliasPatternWholeText;

  /// No description provided for @aliasPatternWordCharacter.
  ///
  /// In en, this message translates to:
  /// **'A letter, digit or underscore'**
  String get aliasPatternWordCharacter;

  /// No description provided for @aliasPatternZeroOrMore.
  ///
  /// In en, this message translates to:
  /// **'{item}, any number of times, or none'**
  String aliasPatternZeroOrMore(String item);

  /// No description provided for @allLabel.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allLabel;

  /// No description provided for @allowClaudeDesktop.
  ///
  /// In en, this message translates to:
  /// **'Allow Claude Desktop to use fMoney'**
  String get allowClaudeDesktop;

  /// No description provided for @allowClaudeDesktopDetails.
  ///
  /// In en, this message translates to:
  /// **'While fMoney is open, Claude Desktop can look up your accounts, transactions and events, and propose changes you confirm in fMoney. What it reads is sent to Anthropic through your Claude account.'**
  String get allowClaudeDesktopDetails;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get allTime;

  /// No description provided for @allYourMajorLifeEventsDescription.
  ///
  /// In en, this message translates to:
  /// **'All your major life events'**
  String get allYourMajorLifeEventsDescription;

  /// No description provided for @amount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amount;

  /// No description provided for @amountIsMatching.
  ///
  /// In en, this message translates to:
  /// **'Amount is matching'**
  String get amountIsMatching;

  /// No description provided for @amountIsOffBy.
  ///
  /// In en, this message translates to:
  /// **'Amount is off by'**
  String get amountIsOffBy;

  /// No description provided for @amountPerUnit.
  ///
  /// In en, this message translates to:
  /// **'Amount per unit'**
  String get amountPerUnit;

  /// No description provided for @analyzeSpending.
  ///
  /// In en, this message translates to:
  /// **'Analyze spending'**
  String get analyzeSpending;

  /// No description provided for @appCopyright.
  ///
  /// In en, this message translates to:
  /// **'© 2024 fMoney Team. All rights reserved.'**
  String get appCopyright;

  /// No description provided for @appDescription.
  ///
  /// In en, this message translates to:
  /// **'Free open-source Flutter Personal Finance Management Application'**
  String get appDescription;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @append.
  ///
  /// In en, this message translates to:
  /// **'Append'**
  String get append;

  /// No description provided for @appIsUpToDate.
  ///
  /// In en, this message translates to:
  /// **'fMoney is up to date (version {version}).'**
  String appIsUpToDate(String version);

  /// No description provided for @appLongDescription.
  ///
  /// In en, this message translates to:
  /// **'A comprehensive money management solution for tracking expenses, managing budgets, and monitoring investments.'**
  String get appLongDescription;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @applyAliasToTransactions.
  ///
  /// In en, this message translates to:
  /// **'Apply the rule to existing transactions'**
  String get applyAliasToTransactions;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'fMoney'**
  String get appName;

  /// No description provided for @approveCategory.
  ///
  /// In en, this message translates to:
  /// **'Approve category'**
  String get approveCategory;

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'fMoney by VTeam'**
  String get appTitle;

  /// No description provided for @assets.
  ///
  /// In en, this message translates to:
  /// **'Assets'**
  String get assets;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Apply category'**
  String get assistantApplyCategory;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Give these {count} transactions the category below. Pick another one if the suggestion is wrong. The changes stay pending until you save.'**
  String assistantApplyCategoryQuestion(String count);

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'{fix}: {count} items will change. The changes stay pending until you save.'**
  String assistantApplyFixQuestion(String fix, String count);

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Assets & loans ({count})'**
  String assistantAssetsAndLoansTab(String count);

  /// Bookkeeping suggestions: attaches one category to its parent
  ///
  /// In en, this message translates to:
  /// **'Attach'**
  String get assistantAttachOne;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Attach to parent'**
  String get assistantAttachToParent;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'This card still owes a balance after its last transaction, and the first payment of the card that replaced it pays that card\'s own charges plus exactly this balance: the balance moved to the new card, but no transfer records it. Recording the transfer pays off the old card and completes the new card\'s first statement.'**
  String get assistantCardBalanceTransferExplanation;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Balance left on a replaced card'**
  String get assistantCardBalanceTransferSummary;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Each of these payments equals this card\'s balance shortly before it, as an automatic payment of the statement does, but it was recorded as a regular transaction. The card never shows it as paid, so its balance keeps growing. Recorded as transfers to the card, each statement is paid off again.'**
  String get assistantCardPaymentExplanation;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Card payments recorded as regular transactions'**
  String get assistantCardPaymentSummary;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Categories ({count})'**
  String assistantCategoriesTab(String count);

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'{count} transactions'**
  String assistantCategoryTransactionCount(String count);

  /// Bookkeeping suggestions: changes the account of one transfer recorded to the wrong account
  ///
  /// In en, this message translates to:
  /// **'Change account'**
  String get assistantChangeTransferAccountOne;

  /// Bookkeeping suggestions: changes the account of all the transfers recorded to the wrong account
  ///
  /// In en, this message translates to:
  /// **'Change to the right account'**
  String get assistantChangeTransferAccounts;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Ask questions about your finances to an AI that runs on your own computer, so your data never leaves it. The chat is available in the fMoney desktop app for macOS and Windows.'**
  String get assistantChatDesktopOnlyMessage;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Chat with an AI on your computer'**
  String get assistantChatDesktopOnlyTitle;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get assistantChatTab;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Each points to a transfer that no longer exists, or that points elsewhere, so the two accounts no longer agree. Making them regular transactions keeps their amounts; you can then categorize them, or link them again.'**
  String get assistantDanglingTransferExplanation;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Transfers missing their other half'**
  String get assistantDanglingTransferSummary;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Delete the copies'**
  String get assistantDeleteCopies;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get assistantDismiss;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Each of these transactions has the same bank id and amount as one imported a few days earlier in the same account: the same download was imported twice. The copies throw the balance off, so the statements no longer match the payments. Deleting the copies keeps the originals.'**
  String get assistantDuplicateImportExplanation;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Transactions imported twice'**
  String get assistantDuplicateImportSummary;

  /// Statement gaps in the Assistant
  ///
  /// In en, this message translates to:
  /// **'Card balance not paid off'**
  String get assistantGapNotPaidOff;

  /// Statement gaps in the Assistant
  ///
  /// In en, this message translates to:
  /// **'No transactions downloaded'**
  String get assistantGapNoTransactions;

  /// Statement gaps in the Assistant
  ///
  /// In en, this message translates to:
  /// **'Not reconciled'**
  String get assistantGapNotReconciled;

  /// Statement gaps in the Assistant
  ///
  /// In en, this message translates to:
  /// **'From {from} to {to}'**
  String assistantGapPeriod(String from, String to);

  /// Statement gaps in the Assistant
  ///
  /// In en, this message translates to:
  /// **'Missing statements: {count}'**
  String assistantGapStatements(String count);

  /// Statement gaps in the Assistant
  ///
  /// In en, this message translates to:
  /// **'Statements not paid off: {count}'**
  String assistantGapUnpaidStatements(String count);

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Install on {platform}'**
  String assistantInstallOnPlatform(String platform);

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Link all as transfers'**
  String get assistantLinkAsTransfers;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Link these {count} pairs as transfers? The changes stay pending until you save.'**
  String assistantLinkAsTransfersQuestion(String count);

  /// Bookkeeping suggestions: links one pair as a transfer
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get assistantLinkPair;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Make regular transactions'**
  String get assistantMakeRegular;

  /// Bookkeeping suggestions: makes one broken transfer a regular transaction
  ///
  /// In en, this message translates to:
  /// **'Make regular'**
  String get assistantMakeRegularOne;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'A card\'s statement is paid once, but on each of these days {from} received two {payee} payments while {to}, usually paid the same day, received none. The payment that matches {from}\'s charges stays. The other one matches none of them, so it most likely paid {to}: change its account and both balances come out right.'**
  String assistantMisdirectedTransferExplanation(String from, String payee, String to);

  /// Bookkeeping suggestions: the payment of a day that pays the card's statement and stays
  ///
  /// In en, this message translates to:
  /// **'{amount} matches its charges: stays'**
  String assistantMisdirectedTransferKept(String amount);

  /// Bookkeeping suggestions: the payment of a day that pays another card, and that card
  ///
  /// In en, this message translates to:
  /// **'{amount} matches none of its charges: belongs to {account}'**
  String assistantMisdirectedTransferMoved(String amount, String account);

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Card paid twice on the same day'**
  String get assistantMisdirectedTransferSummary;

  /// Bookkeeping suggestions: a row of two payments to one card on one day
  ///
  /// In en, this message translates to:
  /// **'Two payments to {account}'**
  String assistantMisdirectedTransferTwoPayments(String account);

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'And {count} more'**
  String assistantMoreRows(String count);

  /// Bookkeeping suggestions: moves one transaction to an account of the user's choice
  ///
  /// In en, this message translates to:
  /// **'Convert to transfer…'**
  String get assistantMoveOne;

  /// Bookkeeping suggestions: question of the dialog moving one transaction
  ///
  /// In en, this message translates to:
  /// **'Convert this transaction into a transfer to this account. The changes stay pending until you save.'**
  String get assistantMoveOneQuestion;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Convert to transfers…'**
  String get assistantMoveToAccount;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Convert these {count} transactions into transfers to this account. The changes stay pending until you save.'**
  String assistantMoveToAccountQuestion(String count);

  /// Bookkeeping suggestions: title of the dialog converting transactions into transfers to an account
  ///
  /// In en, this message translates to:
  /// **'Convert to transfers'**
  String get assistantMoveToAccountTitle;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'New account'**
  String get assistantNewAccount;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Account name'**
  String get assistantNewAccountName;

  /// Statement gaps in the Assistant
  ///
  /// In en, this message translates to:
  /// **'No missing statements: every account\'s statements are up to date.'**
  String get assistantNoStatementGaps;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'No suggestions: your bookkeeping looks tidy.'**
  String get assistantNoSuggestions;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Their names say where they belong, for example House:Bills, but they have no parent, so reports count each as a separate top-level category. Attaching them creates any missing parent.'**
  String get assistantParentlessCategoryExplanation;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Categories not attached to their parent'**
  String get assistantParentlessCategorySummary;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Record the transfer'**
  String get assistantRecordBalanceTransfer;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get assistantRecordCardPaymentOne;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Record as card payments'**
  String get assistantRecordCardPayments;

  /// Bookkeeping suggestions: gives one category its suggested type
  ///
  /// In en, this message translates to:
  /// **'Set type'**
  String get assistantSetTypeOne;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Set the suggested types'**
  String get assistantSetTypes;

  /// Statement gaps in the Assistant
  ///
  /// In en, this message translates to:
  /// **'Show in account'**
  String get assistantShowInAccount;

  /// Statement gaps in the Assistant
  ///
  /// In en, this message translates to:
  /// **'What keeps your accounts from balancing with their statements. First the errors the Assistant can fix, such as transactions imported twice; then the stretches no bank statement covers, where a statement was never downloaded or reconciled: download the missing ones, then reconcile.'**
  String get assistantStatementsIntro;

  /// Statement gaps in the Assistant
  ///
  /// In en, this message translates to:
  /// **'Statements ({count})'**
  String assistantStatementsTab(String count);

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'The Assistant checks your bookkeeping for things that distort your reports. Fixes are pending changes: nothing is saved until you save.'**
  String get assistantSuggestionsIntro;

  /// Bookkeeping suggestions: the other side of a missed transfer is not in the other account, so converting adds it
  ///
  /// In en, this message translates to:
  /// **'No matching transaction in {account}: {amount} will be added there'**
  String assistantTransferSideAdded(String account, String amount);

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Transfers ({count})'**
  String assistantTransfersTab(String count);

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'These transactions have no category, but their payee usually has this one. Uncategorized money is missing from your reports by category and from your budget.'**
  String get assistantUncategorizedExplanation;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Uncategorized transactions whose payee usually has this category'**
  String get assistantUncategorizedSummary;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'The same amount leaves one account and arrives in the other within a few days, recorded as two separate transactions. Linked as one transfer, it stays out of your income and expenses.'**
  String get assistantUnlinkedTransferExplanation;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Pairs that look like one transfer recorded twice'**
  String get assistantUnlinkedTransferSummary;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Transactions in these categories are left out of income and expense totals and budgets. The suggested type comes from the parent category, or else from whether the money mostly comes in or goes out.'**
  String get assistantUntypedCategoryExplanation;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Categories that are neither income nor expense'**
  String get assistantUntypedCategorySummary;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'The same payee or memo was recorded before as a transfer to this account, but these transactions are not. Those that already have a category also repeat the amount of the earlier transfers. Recorded as transfers, they keep the balances of both accounts right. When it went to more than one account, pick the right one for each transaction.'**
  String get assistantUsualTransferExplanation;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Transactions that were transfers before'**
  String get assistantUsualTransferSummary;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Buying or selling a house, a car or investments, or borrowing and repaying a loan, moves wealth between what you own and what you owe; it is not income or spending. Recorded in income and expense categories it inflates both and hides your real cash flow. Record these as transfers to an asset or loan account.'**
  String get assistantWealthMovementExplanation;

  /// Bookkeeping suggestions
  ///
  /// In en, this message translates to:
  /// **'Large amounts that look like buying, selling or borrowing'**
  String get assistantWealthMovementSummary;

  /// No description provided for @availableOn.
  ///
  /// In en, this message translates to:
  /// **'Available on'**
  String get availableOn;

  /// No description provided for @averageCost.
  ///
  /// In en, this message translates to:
  /// **'Average cost'**
  String get averageCost;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Averages'**
  String get averages;

  /// No description provided for @avgLabel.
  ///
  /// In en, this message translates to:
  /// **'Avg: '**
  String get avgLabel;

  /// No description provided for @badDateFormat.
  ///
  /// In en, this message translates to:
  /// **'Bad Date Format'**
  String get badDateFormat;

  /// No description provided for @banks.
  ///
  /// In en, this message translates to:
  /// **'Banks'**
  String get banks;

  /// No description provided for @browserFileMissing.
  ///
  /// In en, this message translates to:
  /// **'{fileName} no longer exists.'**
  String browserFileMissing(String fileName);

  /// No description provided for @browserOpenDenied.
  ///
  /// In en, this message translates to:
  /// **'The browser did not allow fMoney to open {fileName}.'**
  String browserOpenDenied(String fileName);

  /// No description provided for @browserWriteDenied.
  ///
  /// In en, this message translates to:
  /// **'The browser did not allow fMoney to save to {fileName}.'**
  String browserWriteDenied(String fileName);

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get budget;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Actual amount is zero. Cannot calculate percentages.'**
  String get budgetAccuracyActualZero;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Both budgeted and actual amounts are zero. Accuracy is undefined.'**
  String get budgetAccuracyBothZero;

  /// No description provided for @budgetAccuracyPercent.
  ///
  /// In en, this message translates to:
  /// **'Accuracy:    {value}%'**
  String budgetAccuracyPercent(String value);

  /// No description provided for @budgetedPerMonth.
  ///
  /// In en, this message translates to:
  /// **'Budgeted/M'**
  String get budgetedPerMonth;

  /// No description provided for @budgetedPerYear.
  ///
  /// In en, this message translates to:
  /// **'Budgeted/Y'**
  String get budgetedPerYear;

  /// No description provided for @budgetVariancePercent.
  ///
  /// In en, this message translates to:
  /// **'Variance:    {value}%'**
  String budgetVariancePercent(String value);

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Budgeted amount is zero. Variance is undefined.'**
  String get budgetVarianceUndefined;

  /// No description provided for @buildNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Build Number:'**
  String get buildNumberLabel;

  /// No description provided for @buySellDividend.
  ///
  /// In en, this message translates to:
  /// **'Record a trade or a dividend in an investment account.'**
  String get buySellDividend;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @cannotMoveCategoryUnderItself.
  ///
  /// In en, this message translates to:
  /// **'Cannot move a category under itself or one of its subcategories.'**
  String get cannotMoveCategoryUnderItself;

  /// Credit card statement in the account info panel
  ///
  /// In en, this message translates to:
  /// **'Statement from {from} to {to}: charges {charges}, balance {balance}. The payment of {paid} on {date} is off by {difference}: transactions are missing or extra.'**
  String cardStatementMismatchSummary(
    String from,
    String to,
    String charges,
    String balance,
    String paid,
    String date,
    String difference,
  );

  /// Credit card statement in the account info panel
  ///
  /// In en, this message translates to:
  /// **'Statement from {from} to {to}: charges {charges}, balance {balance}. Paid {paid} on {date}.'**
  String cardStatementPaidSummary(String from, String to, String charges, String balance, String paid, String date);

  /// Credit card statement in the account info panel
  ///
  /// In en, this message translates to:
  /// **'Not paid since {from}: charges {charges}, {balance} owed on {to}.'**
  String cardStatementUnpaidSummary(String from, String to, String charges, String balance);

  /// No description provided for @cash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get cash;

  /// No description provided for @cashFlow.
  ///
  /// In en, this message translates to:
  /// **'Cash flow'**
  String get cashFlow;

  /// No description provided for @categories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categories;

  /// No description provided for @categoriesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} categories'**
  String categoriesCount(String count);

  /// No description provided for @categoriesDescription.
  ///
  /// In en, this message translates to:
  /// **'Classification of your money transactions.'**
  String get categoriesDescription;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @changeCategory.
  ///
  /// In en, this message translates to:
  /// **'Change category'**
  String get changeCategory;

  /// No description provided for @changePayee.
  ///
  /// In en, this message translates to:
  /// **'Change payee'**
  String get changePayee;

  /// No description provided for @chart.
  ///
  /// In en, this message translates to:
  /// **'Chart'**
  String get chart;

  /// What is left once money out is taken from money in, in a chart
  ///
  /// In en, this message translates to:
  /// **'Net'**
  String get chartNet;

  /// No description provided for @chartUpperSpacer.
  ///
  /// In en, this message translates to:
  /// **'CHART '**
  String get chartUpperSpacer;

  /// Shows a chart as bars
  ///
  /// In en, this message translates to:
  /// **'Bar'**
  String get chartViewBar;

  /// Shows a chart as pie (donut) charts
  ///
  /// In en, this message translates to:
  /// **'Pie'**
  String get chartViewPie;

  /// No description provided for @chatTruncatedSuffix.
  ///
  /// In en, this message translates to:
  /// **'\n...'**
  String get chatTruncatedSuffix;

  /// No description provided for @checkForUpdatesMenuItem.
  ///
  /// In en, this message translates to:
  /// **'Check for updates...'**
  String get checkForUpdatesMenuItem;

  /// No description provided for @checkingOllamaStatus.
  ///
  /// In en, this message translates to:
  /// **'Checking Ollama status...'**
  String get checkingOllamaStatus;

  /// No description provided for @chooseColumns.
  ///
  /// In en, this message translates to:
  /// **'Choose Columns'**
  String get chooseColumns;

  /// No description provided for @claudeDesktop.
  ///
  /// In en, this message translates to:
  /// **'Claude Desktop access'**
  String get claudeDesktop;

  /// No description provided for @claudeDesktopConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected. Restart Claude Desktop if it is open.'**
  String get claudeDesktopConnected;

  /// No description provided for @claudeDesktopSetupFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update Claude Desktop\'s settings file; it was left unchanged.'**
  String get claudeDesktopSetupFailed;

  /// No description provided for @clearConversation.
  ///
  /// In en, this message translates to:
  /// **'Clear conversation'**
  String get clearConversation;

  /// No description provided for @clearConversationQuestion.
  ///
  /// In en, this message translates to:
  /// **'Clear the whole conversation? This cannot be undone.'**
  String get clearConversationQuestion;

  /// No description provided for @clearedBalance.
  ///
  /// In en, this message translates to:
  /// **'Cleared balance'**
  String get clearedBalance;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear Filters'**
  String get clearFilters;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @closedLabel.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get closedLabel;

  /// No description provided for @closeFile.
  ///
  /// In en, this message translates to:
  /// **'Close file'**
  String get closeFile;

  /// No description provided for @closePosition.
  ///
  /// In en, this message translates to:
  /// **'Close Position'**
  String get closePosition;

  /// No description provided for @collectionAccountAliases.
  ///
  /// In en, this message translates to:
  /// **'Account aliases'**
  String get collectionAccountAliases;

  /// No description provided for @collectionCurrencies.
  ///
  /// In en, this message translates to:
  /// **'Currencies'**
  String get collectionCurrencies;

  /// No description provided for @collectionLoanPayments.
  ///
  /// In en, this message translates to:
  /// **'Loan payments'**
  String get collectionLoanPayments;

  /// No description provided for @collectionOnlineAccounts.
  ///
  /// In en, this message translates to:
  /// **'Online accounts'**
  String get collectionOnlineAccounts;

  /// No description provided for @collectionRentBuildings.
  ///
  /// In en, this message translates to:
  /// **'Rental buildings'**
  String get collectionRentBuildings;

  /// No description provided for @collectionRentUnits.
  ///
  /// In en, this message translates to:
  /// **'Rental units'**
  String get collectionRentUnits;

  /// No description provided for @collectionSecurities.
  ///
  /// In en, this message translates to:
  /// **'Securities'**
  String get collectionSecurities;

  /// No description provided for @collectionStockSplits.
  ///
  /// In en, this message translates to:
  /// **'Stock splits'**
  String get collectionStockSplits;

  /// No description provided for @collectionTransactionExtras.
  ///
  /// In en, this message translates to:
  /// **'Transaction extras'**
  String get collectionTransactionExtras;

  /// No description provided for @columnFilterName.
  ///
  /// In en, this message translates to:
  /// **'Column Filter ({name})'**
  String columnFilterName(String name);

  /// No description provided for @columnIndex.
  ///
  /// In en, this message translates to:
  /// **'Column {index}'**
  String columnIndex(String index);

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @connectClaudeDesktop.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get connectClaudeDesktop;

  /// No description provided for @connectClaudeDesktopDetails.
  ///
  /// In en, this message translates to:
  /// **'Adds fMoney to Claude Desktop and turns on access. Restart Claude Desktop afterward.'**
  String get connectClaudeDesktopDetails;

  /// No description provided for @content.
  ///
  /// In en, this message translates to:
  /// **'Content:'**
  String get content;

  /// No description provided for @contentGoesHere.
  ///
  /// In en, this message translates to:
  /// **'Content goes here'**
  String get contentGoesHere;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @copiedToClipboard.
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard'**
  String get copiedToClipboard;

  /// No description provided for @copyChangesToClipboard.
  ///
  /// In en, this message translates to:
  /// **'Copy list of changes to clipboard as text'**
  String get copyChangesToClipboard;

  /// No description provided for @copyConversation.
  ///
  /// In en, this message translates to:
  /// **'Copy the whole conversation as plain text'**
  String get copyConversation;

  /// No description provided for @copyListToClipboard.
  ///
  /// In en, this message translates to:
  /// **'Copy list to clipboard'**
  String get copyListToClipboard;

  /// No description provided for @copyToClipboard.
  ///
  /// In en, this message translates to:
  /// **'Copy to clipboard'**
  String get copyToClipboard;

  /// No description provided for @couldNotOpenUrl.
  ///
  /// In en, this message translates to:
  /// **'Could not open {url}'**
  String couldNotOpenUrl(String url);

  /// No description provided for @countSelected.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String countSelected(String count);

  /// No description provided for @countYears.
  ///
  /// In en, this message translates to:
  /// **'{count} years'**
  String countYears(String count);

  /// No description provided for @createAlias.
  ///
  /// In en, this message translates to:
  /// **'Create name rule'**
  String get createAlias;

  /// No description provided for @credit.
  ///
  /// In en, this message translates to:
  /// **'Credit'**
  String get credit;

  /// No description provided for @csvFileEmpty.
  ///
  /// In en, this message translates to:
  /// **'CSV file is empty.'**
  String get csvFileEmpty;

  /// No description provided for @csvHeadersAreMissingOrEmpty.
  ///
  /// In en, this message translates to:
  /// **'CSV headers are missing or empty.'**
  String get csvHeadersAreMissingOrEmpty;

  /// No description provided for @csvImportCancelled.
  ///
  /// In en, this message translates to:
  /// **'CSV import cancelled.'**
  String get csvImportCancelled;

  /// No description provided for @danglingTransfers.
  ///
  /// In en, this message translates to:
  /// **'Dangling transfers'**
  String get danglingTransfers;

  /// No description provided for @danglingTransfersFound.
  ///
  /// In en, this message translates to:
  /// **'{count} dangling transfers have been found'**
  String danglingTransfersFound(String count);

  /// No description provided for @darkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark mode'**
  String get darkMode;

  /// No description provided for @dataPreviewFirst5Rows.
  ///
  /// In en, this message translates to:
  /// **'Data Preview (First 5 rows):'**
  String get dataPreviewFirst5Rows;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get day;

  /// No description provided for @debit.
  ///
  /// In en, this message translates to:
  /// **'Debit'**
  String get debit;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @deleteBlockedByReferences.
  ///
  /// In en, this message translates to:
  /// **'Cannot delete: still used by {count} record(s).'**
  String deleteBlockedByReferences(String count);

  /// No description provided for @deleteSelectedItems.
  ///
  /// In en, this message translates to:
  /// **'Delete selected item(s)'**
  String get deleteSelectedItems;

  /// No description provided for @deleteSelectedItemsQuestion.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete the {count} selected {items}?'**
  String deleteSelectedItemsQuestion(String count, String items);

  /// No description provided for @deleteThisItemQuestion.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this {item}?'**
  String deleteThisItemQuestion(String item);

  /// No description provided for @description.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get description;

  /// No description provided for @descriptionPayee.
  ///
  /// In en, this message translates to:
  /// **'Description/Payee'**
  String get descriptionPayee;

  /// No description provided for @details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get details;

  /// No description provided for @difference.
  ///
  /// In en, this message translates to:
  /// **'Difference'**
  String get difference;

  /// No description provided for @discardChanges.
  ///
  /// In en, this message translates to:
  /// **'Don\'t Save'**
  String get discardChanges;

  /// No description provided for @distribution.
  ///
  /// In en, this message translates to:
  /// **'Distribution'**
  String get distribution;

  /// No description provided for @dividend.
  ///
  /// In en, this message translates to:
  /// **'Dividend'**
  String get dividend;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @download.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get download;

  /// No description provided for @downloadAsCsvZip.
  ///
  /// In en, this message translates to:
  /// **'Download as CSV-ZIP'**
  String get downloadAsCsvZip;

  /// No description provided for @downloadAsSqlite.
  ///
  /// In en, this message translates to:
  /// **'Download as SQLite'**
  String get downloadAsSqlite;

  /// No description provided for @downloadingUpdate.
  ///
  /// In en, this message translates to:
  /// **'Downloading fMoney {version}...'**
  String downloadingUpdate(String version);

  /// No description provided for @dropFilesHere.
  ///
  /// In en, this message translates to:
  /// **'Drop files here'**
  String get dropFilesHere;

  /// No description provided for @duplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get duplicate;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @editedElapsed.
  ///
  /// In en, this message translates to:
  /// **'Edited {elapsed}'**
  String editedElapsed(String elapsed);

  /// No description provided for @editSelectedItems.
  ///
  /// In en, this message translates to:
  /// **'Edit selected item(s)'**
  String get editSelectedItems;

  /// No description provided for @elapsedElapsed.
  ///
  /// In en, this message translates to:
  /// **'Elapsed: {elapsed}'**
  String elapsedElapsed(String elapsed);

  /// No description provided for @emptyListDueToFilters.
  ///
  /// In en, this message translates to:
  /// **'Nothing in {items} matches these filters:'**
  String emptyListDueToFilters(String items);

  /// No description provided for @emptyListMessage.
  ///
  /// In en, this message translates to:
  /// **'Nothing to show in {items}'**
  String emptyListMessage(String items);

  /// No description provided for @emptyStateHintNoMatch.
  ///
  /// In en, this message translates to:
  /// **'Try other words, or clear the filters.'**
  String get emptyStateHintNoMatch;

  /// No description provided for @emptyStateHintNoSelection.
  ///
  /// In en, this message translates to:
  /// **'Select an item in the list to see it here.'**
  String get emptyStateHintNoSelection;

  /// No description provided for @emptyStateHintNoTransactions.
  ///
  /// In en, this message translates to:
  /// **'Import a bank file or type them in.'**
  String get emptyStateHintNoTransactions;

  /// No description provided for @enableBankingApplicationId.
  ///
  /// In en, this message translates to:
  /// **'Application ID'**
  String get enableBankingApplicationId;

  /// No description provided for @enableBankingBankName.
  ///
  /// In en, this message translates to:
  /// **'Bank name, as Enable Banking lists it (for example Activo Bank)'**
  String get enableBankingBankName;

  /// No description provided for @enableBankingChoosePrivateKey.
  ///
  /// In en, this message translates to:
  /// **'Choose the private key file (.pem)'**
  String get enableBankingChoosePrivateKey;

  /// No description provided for @enableBankingConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting to your bank...'**
  String get enableBankingConnecting;

  /// No description provided for @enableBankingCountry.
  ///
  /// In en, this message translates to:
  /// **'Bank country code (for example PT)'**
  String get enableBankingCountry;

  /// No description provided for @enableBankingDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading transactions from your bank...'**
  String get enableBankingDownloading;

  /// No description provided for @enableBankingError.
  ///
  /// In en, this message translates to:
  /// **'Enable Banking could not complete the request: {error}'**
  String enableBankingError(String error);

  /// No description provided for @enableBankingNoAccounts.
  ///
  /// In en, this message translates to:
  /// **'The bank gave access to no account. Link your accounts to the application in the Enable Banking control panel, then try again.'**
  String get enableBankingNoAccounts;

  /// No description provided for @enableBankingNoAuthorizationCode.
  ///
  /// In en, this message translates to:
  /// **'That address has no authorization code. Copy the full address the bank sent you to.'**
  String get enableBankingNoAuthorizationCode;

  /// No description provided for @enableBankingNoTransactions.
  ///
  /// In en, this message translates to:
  /// **'The bank returned no booked transaction for the last 90 days.'**
  String get enableBankingNoTransactions;

  /// No description provided for @enableBankingPasteAddress.
  ///
  /// In en, this message translates to:
  /// **'Address after approval'**
  String get enableBankingPasteAddress;

  /// No description provided for @enableBankingPasteAddressHelp.
  ///
  /// In en, this message translates to:
  /// **'Approve the access in the bank page that just opened in your browser. The bank then sends you to your redirect URL: the page may not load, but copy the full address from the browser address bar and paste it here.'**
  String get enableBankingPasteAddressHelp;

  /// No description provided for @enableBankingPickAccount.
  ///
  /// In en, this message translates to:
  /// **'Pick the bank account to download'**
  String get enableBankingPickAccount;

  /// No description provided for @enableBankingPrivateKeyLoaded.
  ///
  /// In en, this message translates to:
  /// **'Private key loaded (choose again to replace it)'**
  String get enableBankingPrivateKeyLoaded;

  /// No description provided for @enableBankingRedirectUrl.
  ///
  /// In en, this message translates to:
  /// **'Redirect URL registered for the application'**
  String get enableBankingRedirectUrl;

  /// No description provided for @enableBankingSettings.
  ///
  /// In en, this message translates to:
  /// **'Enable Banking connection'**
  String get enableBankingSettings;

  /// No description provided for @enableBankingSettingsHelp.
  ///
  /// In en, this message translates to:
  /// **'1. Sign up at [enablebanking.com](https://enablebanking.com/sign-in/) and register a **Production** application. Save the private key file (`.pem`) it downloads.\n2. Add a redirect URL to the application, for example `https://localhost/`.\n3. Activate the application by linking your own bank accounts to it.\n4. Fill in the fields below with the same values.'**
  String get enableBankingSettingsHelp;

  /// No description provided for @enableBankingSettingsIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Fill in every field and choose the private key to connect to your bank.'**
  String get enableBankingSettingsIncomplete;

  /// No description provided for @enterValueFor.
  ///
  /// In en, this message translates to:
  /// **'Enter {name}'**
  String enterValueFor(String name);

  /// No description provided for @entriesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} entries'**
  String entriesCount(String count);

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get error;

  /// No description provided for @errorImportingCsvError.
  ///
  /// In en, this message translates to:
  /// **'Error importing CSV: {error}'**
  String errorImportingCsvError(String error);

  /// No description provided for @errorImportingXlsxError.
  ///
  /// In en, this message translates to:
  /// **'Error importing XLSX: {error}'**
  String errorImportingXlsxError(String error);

  /// No description provided for @errorInvalidResponseFromOllama.
  ///
  /// In en, this message translates to:
  /// **'Error: Invalid response from Ollama'**
  String get errorInvalidResponseFromOllama;

  /// No description provided for @errorWithReason.
  ///
  /// In en, this message translates to:
  /// **'Error: {reason}'**
  String errorWithReason(String reason);

  /// No description provided for @event.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get event;

  /// No description provided for @events.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get events;

  /// No description provided for @eventTolerances.
  ///
  /// In en, this message translates to:
  /// **'Event Tolerances'**
  String get eventTolerances;

  /// No description provided for @expenseLabel.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get expenseLabel;

  /// No description provided for @expensePredictions.
  ///
  /// In en, this message translates to:
  /// **'Expense predictions'**
  String get expensePredictions;

  /// No description provided for @expenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get expenses;

  /// No description provided for @failedToExtractTextFromImage.
  ///
  /// In en, this message translates to:
  /// **'Failed to extract text from image.'**
  String get failedToExtractTextFromImage;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get fieldAccount;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Account ID'**
  String get fieldAccountId;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Account ID'**
  String get fieldAccountIdentifier;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Account is open'**
  String get fieldAccountIsOpen;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get fieldActivity;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Activity Amount'**
  String get fieldActivityAmount;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Activity Profit'**
  String get fieldActivityProfit;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get fieldAddress;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get fieldAmount;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Amount(USD)'**
  String get fieldAmountNormalized;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get fieldBalance;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Native Balance'**
  String get fieldBalanceNative;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Balance(USD)'**
  String get fieldBalanceNormalized;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Begins'**
  String get fieldBegins;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get fieldBudget;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Budget Balance'**
  String get fieldBudgetBalance;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Budget Balance Date'**
  String get fieldBudgetBalanceDate;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Budgeted Date'**
  String get fieldBudgetedDate;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Building'**
  String get fieldBuilding;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get fieldCategories;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get fieldCategory;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Category for Interest'**
  String get fieldCategoryForInterest;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Category for Principal'**
  String get fieldCategoryForPrincipal;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get fieldColor;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Commission'**
  String get fieldCommission;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Culture Code'**
  String get fieldCultureCode;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get fieldCurrency;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'CUSPID'**
  String get fieldCuspid;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get fieldDate;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Date Received'**
  String get fieldDateReceived;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Dates'**
  String get fieldDates;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Denominator'**
  String get fieldDenominator;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get fieldDescription;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Dividend'**
  String get fieldDividend;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get fieldDuration;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get fieldEnds;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Estimated Value'**
  String get fieldEstimatedValue;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'  Expense-Interest'**
  String get fieldExpenseInterest;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'  Expense-Maintenance'**
  String get fieldExpenseMaintenance;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'  Expense-Management'**
  String get fieldExpenseManagement;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'  Expense-Repair'**
  String get fieldExpenseRepair;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get fieldExpenses;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'  Expense-Taxes'**
  String get fieldExpenseTaxes;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'E#'**
  String get fieldExpenseTransactionCount;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Fees'**
  String get fieldFees;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'FITID'**
  String get fieldFitid;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Flags'**
  String get fieldFlags;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Frequency'**
  String get fieldFrequency;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Holding'**
  String get fieldHolding;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Holdings Value'**
  String get fieldHoldingsValue;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Holding Value'**
  String get fieldHoldingValue;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'I#'**
  String get fieldIncomeTransactionCount;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Interest'**
  String get fieldInterest;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Land Value'**
  String get fieldLandValue;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Last Balance'**
  String get fieldLastBalance;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Last Price'**
  String get fieldLastPrice;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Last Ratio'**
  String get fieldLastRatio;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Last Sync'**
  String get fieldLastSync;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Latest Price'**
  String get fieldLatestPrice;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get fieldLevel;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Load'**
  String get fieldLoad;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Markup/Markdown'**
  String get fieldMarkUpDown;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Memo'**
  String get fieldMemo;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Merge Date'**
  String get fieldMergeDate;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get fieldName;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Net Value'**
  String get fieldNetValue;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get fieldNote;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Numerator'**
  String get fieldNumerator;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'OFX Account ID'**
  String get fieldOfxAccountId;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Online Account'**
  String get fieldOnlineAccount;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Opening Balance'**
  String get fieldOpeningBalance;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Original Payee'**
  String get fieldOriginalPayee;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Owner 1'**
  String get fieldOwnershipName1;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Owner 2'**
  String get fieldOwnershipName2;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Owner 1 Share'**
  String get fieldOwnershipPercentage1;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Owner 2 Share'**
  String get fieldOwnershipPercentage2;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Paid On'**
  String get fieldPaidOn;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Parent ID'**
  String get fieldParentId;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Pattern'**
  String get fieldPattern;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Patterns'**
  String get fieldPatterns;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Payee'**
  String get fieldPayee;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Payee/Transfer'**
  String get fieldPayeeOrTransfer;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get fieldPayment;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get fieldPeople;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get fieldPrice;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Price A.S.'**
  String get fieldPriceAdjusted;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Principal'**
  String get fieldPrincipal;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Profit'**
  String get fieldProfit;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Purchased Date'**
  String get fieldPurchasedDate;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Purchased Price'**
  String get fieldPurchasedPrice;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Rate %'**
  String get fieldRatePercent;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Ratio'**
  String get fieldRatio;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'RS'**
  String get fieldReceiverStatus;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Recipient account'**
  String get fieldRecipientAccount;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Recipient memo'**
  String get fieldRecipientMemo;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Reconciled Date'**
  String get fieldReconciledDate;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Reconcile Warning'**
  String get fieldReconcileWarning;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Ref'**
  String get fieldRef;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Reference'**
  String get fieldReference;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Income Category'**
  String get fieldRentalCategoryForIncome;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Interest Category'**
  String get fieldRentalCategoryForInterest;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Maintenance Category'**
  String get fieldRentalCategoryForMaintenance;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Management Category'**
  String get fieldRentalCategoryForManagement;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Repairs Category'**
  String get fieldRentalCategoryForRepairs;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Taxes Category'**
  String get fieldRentalCategoryForTaxes;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Renter'**
  String get fieldRenter;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Revenue'**
  String get fieldRevenue;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Sales Tax'**
  String get fieldSalesTax;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get fieldSecurity;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Sender'**
  String get fieldSender;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Sender memo'**
  String get fieldSenderMemo;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'SS'**
  String get fieldSenderStatus;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Sent on'**
  String get fieldSentOn;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Split'**
  String get fieldSplit;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get fieldStatus;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Stock Value'**
  String get fieldStockValue;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Sum'**
  String get fieldSum;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Sum~'**
  String get fieldSumRollup;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Symbol'**
  String get fieldSymbol;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Sync GUID'**
  String get fieldSyncGuid;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Taxable'**
  String get fieldTaxable;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'TAXABLE'**
  String get fieldTaxableUpper;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Tax Date'**
  String get fieldTaxDate;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Taxes'**
  String get fieldTaxes;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Tax Reference'**
  String get fieldTaxRefNum;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Tax Year'**
  String get fieldTaxYear;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Trades'**
  String get fieldTrades;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Trade Type'**
  String get fieldTradeType;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Transaction'**
  String get fieldTransaction;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'#T'**
  String get fieldTransactionCount;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'#T~'**
  String get fieldTransactionCountRollup;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get fieldTransactions;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get fieldTransfer;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Transfer Split'**
  String get fieldTransferSplit;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Troubleshoot'**
  String get fieldTroubleshoot;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get fieldType;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Units'**
  String get fieldUnits;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Units A.S.'**
  String get fieldUnitsAdjusted;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Updated'**
  String get fieldUpdated;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get fieldWebSite;

  /// Column header and detail-panel label of a data field.
  ///
  /// In en, this message translates to:
  /// **'Withholding'**
  String get fieldWithholding;

  /// No description provided for @fileChangedOnDisk.
  ///
  /// In en, this message translates to:
  /// **'{fileName} was changed by another app since it was opened. Use Save As to save your changes to a new file.'**
  String fileChangedOnDisk(String fileName);

  /// No description provided for @fileLocationMenuItem.
  ///
  /// In en, this message translates to:
  /// **'File location...'**
  String get fileLocationMenuItem;

  /// No description provided for @fileLocationNotSupportedOnMobile.
  ///
  /// In en, this message translates to:
  /// **'Opening the file location is only supported on desktop platforms.'**
  String get fileLocationNotSupportedOnMobile;

  /// No description provided for @fileMenuTooltip.
  ///
  /// In en, this message translates to:
  /// **'File menu'**
  String get fileMenuTooltip;

  /// No description provided for @fileNoLongerExists.
  ///
  /// In en, this message translates to:
  /// **'{fileName} no longer exists. Use Save As to save your changes to a new file.'**
  String fileNoLongerExists(String fileName);

  /// No description provided for @filter.
  ///
  /// In en, this message translates to:
  /// **'filter'**
  String get filter;

  /// No description provided for @findMissingTransfers.
  ///
  /// In en, this message translates to:
  /// **'Find missing transfers'**
  String get findMissingTransfers;

  /// No description provided for @findSimilarPayees.
  ///
  /// In en, this message translates to:
  /// **'Find similar payees'**
  String get findSimilarPayees;

  /// No description provided for @finish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get finish;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'fMoney'**
  String get fmoney;

  /// No description provided for @forAccessingTwelveData.
  ///
  /// In en, this message translates to:
  /// **'for accessing https://twelvedata.com'**
  String get forAccessingTwelveData;

  /// No description provided for @forSpacer.
  ///
  /// In en, this message translates to:
  /// **' for '**
  String get forSpacer;

  /// No description provided for @freeStyle.
  ///
  /// In en, this message translates to:
  /// **'Free style'**
  String get freeStyle;

  /// No description provided for @fromAccount.
  ///
  /// In en, this message translates to:
  /// **'From Account'**
  String get fromAccount;

  /// No description provided for @fromCategory.
  ///
  /// In en, this message translates to:
  /// **'From category'**
  String get fromCategory;

  /// No description provided for @fromPayee.
  ///
  /// In en, this message translates to:
  /// **'From payee'**
  String get fromPayee;

  /// No description provided for @fullPromptSentToAi.
  ///
  /// In en, this message translates to:
  /// **'Full Prompt Sent to AI'**
  String get fullPromptSentToAi;

  /// No description provided for @general.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get general;

  /// No description provided for @getLatestPrice.
  ///
  /// In en, this message translates to:
  /// **'Get latest price'**
  String get getLatestPrice;

  /// No description provided for @hideClosedAccounts.
  ///
  /// In en, this message translates to:
  /// **'Hide closed accounts'**
  String get hideClosedAccounts;

  /// No description provided for @importedTransactionsIntoAccount.
  ///
  /// In en, this message translates to:
  /// **'Imported - {count} transactions into \"{account}\"'**
  String importedTransactionsIntoAccount(String count, String account);

  /// No description provided for @importFileHasMultipleAccounts.
  ///
  /// In en, this message translates to:
  /// **'This {fileType} file contains transactions for {count} accounts. Export one file per account and import each one separately.'**
  String importFileHasMultipleAccounts(String fileType, String count);

  /// No description provided for @importFileType.
  ///
  /// In en, this message translates to:
  /// **'Import {fileType}'**
  String importFileType(String fileType);

  /// No description provided for @importFromBank.
  ///
  /// In en, this message translates to:
  /// **'Download from my bank'**
  String get importFromBank;

  /// No description provided for @importFromBankDescription.
  ///
  /// In en, this message translates to:
  /// **'Download the last 90 days of transactions from a European bank, through your own free Enable Banking application.'**
  String get importFromBankDescription;

  /// No description provided for @importFromQfxQifXlsxCsvDescription.
  ///
  /// In en, this message translates to:
  /// **'A statement or export from your bank. CSV, Excel, OFX, QFX, QIF and PDF are recognized automatically.'**
  String get importFromQfxQifXlsxCsvDescription;

  /// No description provided for @importFromQfxQifXlsxCsvFile.
  ///
  /// In en, this message translates to:
  /// **'Import a file'**
  String get importFromQfxQifXlsxCsvFile;

  /// No description provided for @importInvalidNumberEntered.
  ///
  /// In en, this message translates to:
  /// **'Enter valid numbers before recording.'**
  String get importInvalidNumberEntered;

  /// No description provided for @importNoMatchingAccountsWithId.
  ///
  /// In en, this message translates to:
  /// **'Import - No matching \"{fileType}\" accounts with ID \"{id}\"'**
  String importNoMatchingAccountsWithId(String fileType, String id);

  /// No description provided for @importRowsParsedAndSkipped.
  ///
  /// In en, this message translates to:
  /// **'{fileType} import parsed {imported} entries and skipped {skipped} unreadable rows.'**
  String importRowsParsedAndSkipped(String fileType, String imported, String skipped);

  /// No description provided for @importTransactions.
  ///
  /// In en, this message translates to:
  /// **'Add transactions'**
  String get importTransactions;

  /// No description provided for @importTransactionToAccount.
  ///
  /// In en, this message translates to:
  /// **'Import transaction to account'**
  String get importTransactionToAccount;

  /// No description provided for @importUnableToReadFile.
  ///
  /// In en, this message translates to:
  /// **'Unable to read the file: {error}'**
  String importUnableToReadFile(String error);

  /// No description provided for @importWord.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get importWord;

  /// No description provided for @includeAssetAccounts.
  ///
  /// In en, this message translates to:
  /// **'Include Asset Accounts'**
  String get includeAssetAccounts;

  /// No description provided for @includeClosedAccountsInFinder.
  ///
  /// In en, this message translates to:
  /// **'Include closed accounts'**
  String get includeClosedAccountsInFinder;

  /// No description provided for @incomeLabel.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get incomeLabel;

  /// No description provided for @incomes.
  ///
  /// In en, this message translates to:
  /// **'Incomes'**
  String get incomes;

  /// No description provided for @info.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get info;

  /// No description provided for @installAndRestart.
  ///
  /// In en, this message translates to:
  /// **'Install and Restart'**
  String get installAndRestart;

  /// No description provided for @installAppMenuItem.
  ///
  /// In en, this message translates to:
  /// **'Install App...'**
  String get installAppMenuItem;

  /// No description provided for @installOllamaNow.
  ///
  /// In en, this message translates to:
  /// **'Install Ollama now'**
  String get installOllamaNow;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Interest'**
  String get interest;

  /// No description provided for @investment.
  ///
  /// In en, this message translates to:
  /// **'Investment'**
  String get investment;

  /// No description provided for @investments.
  ///
  /// In en, this message translates to:
  /// **'Investments'**
  String get investments;

  /// No description provided for @investmentTransaction.
  ///
  /// In en, this message translates to:
  /// **'Buy, sell or dividend'**
  String get investmentTransaction;

  /// No description provided for @investmentType.
  ///
  /// In en, this message translates to:
  /// **'Investment Type'**
  String get investmentType;

  /// No description provided for @item.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get item;

  /// No description provided for @keepAllTransactionsToTheirCurrentCategories.
  ///
  /// In en, this message translates to:
  /// **'Keep all transactions to their current categories'**
  String get keepAllTransactionsToTheirCurrentCategories;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Français'**
  String get languageFrench;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Português'**
  String get languagePortuguese;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Español'**
  String get languageSpanish;

  /// No description provided for @largestTransactions.
  ///
  /// In en, this message translates to:
  /// **'Largest transactions'**
  String get largestTransactions;

  /// No description provided for @lastReconciled.
  ///
  /// In en, this message translates to:
  /// **'Last reconciled'**
  String get lastReconciled;

  /// No description provided for @later.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get later;

  /// No description provided for @licenses.
  ///
  /// In en, this message translates to:
  /// **'Licenses'**
  String get licenses;

  /// No description provided for @licensesDescription.
  ///
  /// In en, this message translates to:
  /// **'fMoney is built using open-source software. View the licenses for all packages used in this application.'**
  String get licensesDescription;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Lifetime profit & loss'**
  String get lifeTimePnl;

  /// No description provided for @list.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get list;

  /// No description provided for @loanPayment.
  ///
  /// In en, this message translates to:
  /// **'Loan Payment'**
  String get loanPayment;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Loss'**
  String get loss;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Maintenance'**
  String get maintenance;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Management'**
  String get management;

  /// No description provided for @manualBulkTextInput.
  ///
  /// In en, this message translates to:
  /// **'Paste or type transactions'**
  String get manualBulkTextInput;

  /// No description provided for @manualBulkTextInputDescription.
  ///
  /// In en, this message translates to:
  /// **'Copy the dates, descriptions and amounts from your online statement, then paste them.'**
  String get manualBulkTextInputDescription;

  /// No description provided for @marketPrice.
  ///
  /// In en, this message translates to:
  /// **'Market price'**
  String get marketPrice;

  /// No description provided for @matchingTransaction.
  ///
  /// In en, this message translates to:
  /// **'Found matching transactions'**
  String get matchingTransaction;

  /// No description provided for @maxLabel.
  ///
  /// In en, this message translates to:
  /// **'Max: '**
  String get maxLabel;

  /// No description provided for @memo.
  ///
  /// In en, this message translates to:
  /// **'Memo'**
  String get memo;

  /// No description provided for @menuFile.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get menuFile;

  /// No description provided for @menuView.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get menuView;

  /// No description provided for @menuWindow.
  ///
  /// In en, this message translates to:
  /// **'Window'**
  String get menuWindow;

  /// No description provided for @merge.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get merge;

  /// No description provided for @mergeItems.
  ///
  /// In en, this message translates to:
  /// **'Merge item(s)'**
  String get mergeItems;

  /// No description provided for @mergeTransactionsCount.
  ///
  /// In en, this message translates to:
  /// **'Merge {count} transactions'**
  String mergeTransactionsCount(String count);

  /// No description provided for @mergeTransactionsIntoCategory.
  ///
  /// In en, this message translates to:
  /// **'Use this option to merge transactions from \"{from}\" into \"{to}\".'**
  String mergeTransactionsIntoCategory(String from, String to);

  /// No description provided for @messageDetails.
  ///
  /// In en, this message translates to:
  /// **'Message Details'**
  String get messageDetails;

  /// No description provided for @minLabel.
  ///
  /// In en, this message translates to:
  /// **'Min: '**
  String get minLabel;

  /// No description provided for @missingTransfer.
  ///
  /// In en, this message translates to:
  /// **'Missing Transfer'**
  String get missingTransfer;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get month;

  /// No description provided for @monthlyActual.
  ///
  /// In en, this message translates to:
  /// **'Monthly Actual'**
  String get monthlyActual;

  /// No description provided for @monthlyBudgeted.
  ///
  /// In en, this message translates to:
  /// **'Monthly Budgeted'**
  String get monthlyBudgeted;

  /// No description provided for @moveCategory.
  ///
  /// In en, this message translates to:
  /// **'Move Category'**
  String get moveCategory;

  /// No description provided for @moveCategoryAsChild.
  ///
  /// In en, this message translates to:
  /// **'Use this option to move \"{from}\" as a child category of \"{to}\".'**
  String moveCategoryAsChild(String from, String to);

  /// No description provided for @multipleSelectionCount.
  ///
  /// In en, this message translates to:
  /// **'Multiple selection.({count})'**
  String multipleSelectionCount(String count);

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'added'**
  String get mutationAdded;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'deleted'**
  String get mutationDeleted;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'modified'**
  String get mutationModified;

  /// No description provided for @navAccounts.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get navAccounts;

  /// No description provided for @navAccountsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Your bank, credit card, loan and investment accounts'**
  String get navAccountsTooltip;

  /// No description provided for @navAliases.
  ///
  /// In en, this message translates to:
  /// **'Name rules'**
  String get navAliases;

  /// No description provided for @navAliasesTooltip.
  ///
  /// In en, this message translates to:
  /// **'Rules that turn bank text into a payee name'**
  String get navAliasesTooltip;

  /// No description provided for @navAssistant.
  ///
  /// In en, this message translates to:
  /// **'Assistant'**
  String get navAssistant;

  /// No description provided for @navAssistantTooltip.
  ///
  /// In en, this message translates to:
  /// **'Checks your bookkeeping and suggests fixes'**
  String get navAssistantTooltip;

  /// No description provided for @navCashflow.
  ///
  /// In en, this message translates to:
  /// **'Cash flow'**
  String get navCashflow;

  /// No description provided for @navCashflowTooltip.
  ///
  /// In en, this message translates to:
  /// **'Where your money comes from and where it goes'**
  String get navCashflowTooltip;

  /// No description provided for @navCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get navCategories;

  /// No description provided for @navCategoriesTooltip.
  ///
  /// In en, this message translates to:
  /// **'Groups such as Groceries or Salary that sort your money'**
  String get navCategoriesTooltip;

  /// No description provided for @navEvents.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get navEvents;

  /// No description provided for @navEventsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Your life events'**
  String get navEventsTooltip;

  /// No description provided for @navInvestments.
  ///
  /// In en, this message translates to:
  /// **'Investments'**
  String get navInvestments;

  /// No description provided for @navInvestmentsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Buys, sells and dividends'**
  String get navInvestmentsTooltip;

  /// No description provided for @navPayees.
  ///
  /// In en, this message translates to:
  /// **'Payees'**
  String get navPayees;

  /// No description provided for @navPayeesTooltip.
  ///
  /// In en, this message translates to:
  /// **'The people and businesses you pay or get paid by'**
  String get navPayeesTooltip;

  /// No description provided for @navRentals.
  ///
  /// In en, this message translates to:
  /// **'Rentals'**
  String get navRentals;

  /// No description provided for @navRentalsDetails.
  ///
  /// In en, this message translates to:
  /// **'Show the Rentals view, to track the income and expenses of the properties you rent out.'**
  String get navRentalsDetails;

  /// No description provided for @navRentalsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Income and expenses of your rental properties'**
  String get navRentalsTooltip;

  /// No description provided for @navStocks.
  ///
  /// In en, this message translates to:
  /// **'Stocks'**
  String get navStocks;

  /// No description provided for @navStocksTooltip.
  ///
  /// In en, this message translates to:
  /// **'Your stocks and funds, with their prices'**
  String get navStocksTooltip;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get navTransactions;

  /// No description provided for @navTransactionsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Every transaction, from all your accounts'**
  String get navTransactionsTooltip;

  /// No description provided for @navTransfers.
  ///
  /// In en, this message translates to:
  /// **'Transfers'**
  String get navTransfers;

  /// No description provided for @navTransfersTooltip.
  ///
  /// In en, this message translates to:
  /// **'Money moved between your own accounts'**
  String get navTransfersTooltip;

  /// No description provided for @networth.
  ///
  /// In en, this message translates to:
  /// **'Net worth'**
  String get networth;

  /// No description provided for @never.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get never;

  /// No description provided for @newBankAccount.
  ///
  /// In en, this message translates to:
  /// **'New Bank Account'**
  String get newBankAccount;

  /// No description provided for @newFile.
  ///
  /// In en, this message translates to:
  /// **'New File...'**
  String get newFile;

  /// No description provided for @newItemLabel.
  ///
  /// In en, this message translates to:
  /// **'New {item}'**
  String newItemLabel(String item);

  /// No description provided for @newMenuItem.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get newMenuItem;

  /// No description provided for @noAccounts.
  ///
  /// In en, this message translates to:
  /// **'No accounts'**
  String get noAccounts;

  /// No description provided for @noAccountSelected.
  ///
  /// In en, this message translates to:
  /// **'No account selected'**
  String get noAccountSelected;

  /// No description provided for @noBudgetIncomeCategoryFound.
  ///
  /// In en, this message translates to:
  /// **'No budget income category found'**
  String get noBudgetIncomeCategoryFound;

  /// No description provided for @noDataRowsToPreview.
  ///
  /// In en, this message translates to:
  /// **'No data rows to preview.'**
  String get noDataRowsToPreview;

  /// No description provided for @noDataToDisplay.
  ///
  /// In en, this message translates to:
  /// **'No data to display'**
  String get noDataToDisplay;

  /// No description provided for @noDateRangeYet.
  ///
  /// In en, this message translates to:
  /// **'No date range yet'**
  String get noDateRangeYet;

  /// No description provided for @noFieldsFoundForItem.
  ///
  /// In en, this message translates to:
  /// **'No fields found for {item}'**
  String noFieldsFoundForItem(String item);

  /// No description provided for @noImageFoundInClipboard.
  ///
  /// In en, this message translates to:
  /// **'No image found in clipboard.'**
  String get noImageFoundInClipboard;

  /// No description provided for @noItems.
  ///
  /// In en, this message translates to:
  /// **'No items'**
  String get noItems;

  /// No description provided for @noItemSelected.
  ///
  /// In en, this message translates to:
  /// **'No item selected'**
  String get noItemSelected;

  /// No description provided for @noItemsToDelete.
  ///
  /// In en, this message translates to:
  /// **'No items to delete'**
  String get noItemsToDelete;

  /// No description provided for @noItemsWereTitle.
  ///
  /// In en, this message translates to:
  /// **'No items were {title}'**
  String noItemsWereTitle(String title);

  /// No description provided for @noMatchingAliases.
  ///
  /// In en, this message translates to:
  /// **'No name rule matches the selected transactions'**
  String get noMatchingAliases;

  /// No description provided for @noMatchingTransactions.
  ///
  /// In en, this message translates to:
  /// **'No matching transactions'**
  String get noMatchingTransactions;

  /// No description provided for @noneLabel.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get noneLabel;

  /// No description provided for @noneWithTitle.
  ///
  /// In en, this message translates to:
  /// **'None {title}'**
  String noneWithTitle(String title);

  /// No description provided for @noPicker.
  ///
  /// In en, this message translates to:
  /// **'no picker'**
  String get noPicker;

  /// No description provided for @noRelatedTransactions.
  ///
  /// In en, this message translates to:
  /// **'No related transactions'**
  String get noRelatedTransactions;

  /// No description provided for @noRowsFoundWith3OrMoreColumns.
  ///
  /// In en, this message translates to:
  /// **'No rows found with 3 or more columns.'**
  String get noRowsFoundWith3OrMoreColumns;

  /// No description provided for @noSecuritySelected.
  ///
  /// In en, this message translates to:
  /// **'No security selected'**
  String get noSecuritySelected;

  /// No description provided for @noSheetXmlFoundInXlsxFile.
  ///
  /// In en, this message translates to:
  /// **'No sheet XML found in XLSX file.'**
  String get noSheetXmlFoundInXlsxFile;

  /// No description provided for @noSimilarPayeesFound.
  ///
  /// In en, this message translates to:
  /// **'No similar payees found'**
  String get noSimilarPayeesFound;

  /// No description provided for @noStockSelected.
  ///
  /// In en, this message translates to:
  /// **'No stock selected'**
  String get noStockSelected;

  /// No description provided for @notFound.
  ///
  /// In en, this message translates to:
  /// **'- not found -'**
  String get notFound;

  /// No description provided for @nothingToImport.
  ///
  /// In en, this message translates to:
  /// **'Nothing to import'**
  String get nothingToImport;

  /// No description provided for @noTransactions.
  ///
  /// In en, this message translates to:
  /// **'No transactions'**
  String get noTransactions;

  /// No description provided for @noValidEntriesFoundInCsvToImport.
  ///
  /// In en, this message translates to:
  /// **'No valid entries found in CSV to import.'**
  String get noValidEntriesFoundInCsvToImport;

  /// No description provided for @noValidEntriesFoundInXlsxToImport.
  ///
  /// In en, this message translates to:
  /// **'No valid entries found in XLSX to import.'**
  String get noValidEntriesFoundInXlsxToImport;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'OCR'**
  String get ocr;

  /// No description provided for @ollamaAiAssistant.
  ///
  /// In en, this message translates to:
  /// **'Ollama AI Assistant'**
  String get ollamaAiAssistant;

  /// No description provided for @ollamaIsRequiredToUseTheAiAssistantClickBelowToInstallIt.
  ///
  /// In en, this message translates to:
  /// **'Ollama is required to use the AI assistant. Click below to install it.'**
  String get ollamaIsRequiredToUseTheAiAssistantClickBelowToInstallIt;

  /// No description provided for @openFile.
  ///
  /// In en, this message translates to:
  /// **'Open File...'**
  String get openFile;

  /// No description provided for @openMenuItem.
  ///
  /// In en, this message translates to:
  /// **'Open...'**
  String get openMenuItem;

  /// No description provided for @optional.
  ///
  /// In en, this message translates to:
  /// **'optional'**
  String get optional;

  /// No description provided for @orChangeToCategory.
  ///
  /// In en, this message translates to:
  /// **'or change to category'**
  String get orChangeToCategory;

  /// No description provided for @packageNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Package Name:'**
  String get packageNameLabel;

  /// No description provided for @payee.
  ///
  /// In en, this message translates to:
  /// **'Payee'**
  String get payee;

  /// No description provided for @payeeAliasesDescription.
  ///
  /// In en, this message translates to:
  /// **'Rules that turn bank text into a payee name.'**
  String get payeeAliasesDescription;

  /// No description provided for @payeeMatch.
  ///
  /// In en, this message translates to:
  /// **'Payee Match'**
  String get payeeMatch;

  /// No description provided for @payees.
  ///
  /// In en, this message translates to:
  /// **'Payees'**
  String get payees;

  /// No description provided for @payeesSimilarTo.
  ///
  /// In en, this message translates to:
  /// **'Payees similar to \"{payee}\"'**
  String payeesSimilarTo(String payee);

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Unsaved changes'**
  String get pendingChanges;

  /// No description provided for @pickAccountToImportTo.
  ///
  /// In en, this message translates to:
  /// **'Pick account to import to'**
  String get pickAccountToImportTo;

  /// No description provided for @pickDifferentCategoryThan.
  ///
  /// In en, this message translates to:
  /// **'Pick a different category than \"{category}\".'**
  String pickDifferentCategoryThan(String category);

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Android'**
  String get platformAndroid;

  /// No description provided for @platformDesktop64bitSoftware.
  ///
  /// In en, this message translates to:
  /// **'Desktop 64bit Software.'**
  String get platformDesktop64bitSoftware;

  /// No description provided for @platformDesktopIntelSiliconSoftware.
  ///
  /// In en, this message translates to:
  /// **'Desktop Intel & Silicon Software.'**
  String get platformDesktopIntelSiliconSoftware;

  /// No description provided for @platformDesktopSoftware.
  ///
  /// In en, this message translates to:
  /// **'Desktop Software.'**
  String get platformDesktopSoftware;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'iOS'**
  String get platformIos;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Linux'**
  String get platformLinux;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'macOS'**
  String get platformMacos;

  /// No description provided for @platformMobileComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon. Developers can build it from the source code on GitHub.'**
  String get platformMobileComingSoon;

  /// No description provided for @platformRunOnAnyOsWithMostBrowsers.
  ///
  /// In en, this message translates to:
  /// **'Run on any OS with most browsers.'**
  String get platformRunOnAnyOsWithMostBrowsers;

  /// No description provided for @platformWebBrowser.
  ///
  /// In en, this message translates to:
  /// **'Web Browser'**
  String get platformWebBrowser;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Windows'**
  String get platformWindows;

  /// No description provided for @pleaseMapAllFieldsDateDescriptionAmount.
  ///
  /// In en, this message translates to:
  /// **'Please map all fields (Date, Description, Amount).'**
  String get pleaseMapAllFieldsDateDescriptionAmount;

  /// No description provided for @pleaseSelectDifferentAccounts.
  ///
  /// In en, this message translates to:
  /// **'Please select different accounts'**
  String get pleaseSelectDifferentAccounts;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Profit & loss'**
  String get pnl;

  /// No description provided for @policy.
  ///
  /// In en, this message translates to:
  /// **'Policy'**
  String get policy;

  /// No description provided for @possibleTransferMatches.
  ///
  /// In en, this message translates to:
  /// **'Possible transfer matches'**
  String get possibleTransferMatches;

  /// No description provided for @preview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get preview;

  /// No description provided for @price.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get price;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// No description provided for @privacyPolicyMarkdown.
  ///
  /// In en, this message translates to:
  /// **'# Privacy Policy for fMoney App\n\n## 1. No Information Collected:\nfMoney does not collect any personal information from its users. We do not require users to provide any personal data such as name, email address, or any other identifying information.\n\n## 2. Information Usage:\nSince we do not collect any personal information, we do not use or share any information about our users.\n\n## 3. No Data Logged:\nfMoney does not log any data from its users.\n\n## 4. Contact Us:\nIf you have any questions or suggestions about our Privacy Policy, do not hesitate to contact us at questions@vteam.com.\n\n_________________\n\n\nBy using fMoney, you signify your acceptance of this Privacy Policy. If you do not agree to this policy, please do not use our application. Your continued use of the application following the posting of changes to this policy will be deemed your acceptance of those changes.\n'**
  String get privacyPolicyMarkdown;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Profit'**
  String get profit;

  /// No description provided for @propertiesToRentDescription.
  ///
  /// In en, this message translates to:
  /// **'Properties to rent.'**
  String get propertiesToRentDescription;

  /// No description provided for @quantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get quantity;

  /// No description provided for @questionsQuestioncountTokensTokencount.
  ///
  /// In en, this message translates to:
  /// **'Questions: {questionCount} | Tokens: {tokenCount}'**
  String questionsQuestioncountTokensTokencount(String questionCount, String tokenCount);

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Range'**
  String get range;

  /// No description provided for @readLess.
  ///
  /// In en, this message translates to:
  /// **'Read Less'**
  String get readLess;

  /// No description provided for @readMore.
  ///
  /// In en, this message translates to:
  /// **'Read More'**
  String get readMore;

  /// No description provided for @rebalanceMenuItem.
  ///
  /// In en, this message translates to:
  /// **'Recalculate balances'**
  String get rebalanceMenuItem;

  /// No description provided for @receiver.
  ///
  /// In en, this message translates to:
  /// **'Receiver'**
  String get receiver;

  /// No description provided for @reconcileAllMatches.
  ///
  /// In en, this message translates to:
  /// **'Everything up to the statement date matches its balance: clear all, then finish.'**
  String get reconcileAllMatches;

  /// No description provided for @reconcileAllToDate.
  ///
  /// In en, this message translates to:
  /// **'Everything to date'**
  String get reconcileAllToDate;

  /// No description provided for @reconcileClearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get reconcileClearAll;

  /// No description provided for @reconciledBalance.
  ///
  /// In en, this message translates to:
  /// **'Reconciled balance'**
  String get reconciledBalance;

  /// No description provided for @reconciledStatusLocked.
  ///
  /// In en, this message translates to:
  /// **'Reconciled transactions cannot change status.'**
  String get reconciledStatusLocked;

  /// No description provided for @reconciledTransactionsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} transactions reconciled'**
  String reconciledTransactionsCount(String count);

  /// No description provided for @reconcileFinishAndNext.
  ///
  /// In en, this message translates to:
  /// **'Finish and next'**
  String get reconcileFinishAndNext;

  /// No description provided for @reconcileInstructions.
  ///
  /// In en, this message translates to:
  /// **'Set each transaction on the statement to C until the difference is zero.'**
  String get reconcileInstructions;

  /// No description provided for @reconcileNextStatement.
  ///
  /// In en, this message translates to:
  /// **'Next statement'**
  String get reconcileNextStatement;

  /// No description provided for @reconcileUndoClearAll.
  ///
  /// In en, this message translates to:
  /// **'Undo clear all'**
  String get reconcileUndoClearAll;

  /// No description provided for @reconcileWithStatement.
  ///
  /// In en, this message translates to:
  /// **'Reconcile with a statement'**
  String get reconcileWithStatement;

  /// No description provided for @recordATransferBetweenTwoAccounts.
  ///
  /// In en, this message translates to:
  /// **'Convert as Transfer'**
  String get recordATransferBetweenTwoAccounts;

  /// No description provided for @recordTransfer.
  ///
  /// In en, this message translates to:
  /// **'Move money between accounts'**
  String get recordTransfer;

  /// No description provided for @recurring.
  ///
  /// In en, this message translates to:
  /// **'Recurring'**
  String get recurring;

  /// No description provided for @refreshList.
  ///
  /// In en, this message translates to:
  /// **'Refresh list'**
  String get refreshList;

  /// No description provided for @refreshPrice.
  ///
  /// In en, this message translates to:
  /// **'Refresh price'**
  String get refreshPrice;

  /// No description provided for @rental.
  ///
  /// In en, this message translates to:
  /// **'Rental'**
  String get rental;

  /// No description provided for @rentalPropertyNotFound.
  ///
  /// In en, this message translates to:
  /// **'Rental property not found'**
  String get rentalPropertyNotFound;

  /// No description provided for @rentals.
  ///
  /// In en, this message translates to:
  /// **'Rentals'**
  String get rentals;

  /// No description provided for @renters.
  ///
  /// In en, this message translates to:
  /// **'Renters'**
  String get renters;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Repairs'**
  String get repairs;

  /// No description provided for @requestWasCancelled.
  ///
  /// In en, this message translates to:
  /// **'Request was cancelled.'**
  String get requestWasCancelled;

  /// No description provided for @rowIndex.
  ///
  /// In en, this message translates to:
  /// **'Row {index}'**
  String rowIndex(String index);

  /// No description provided for @runOllama.
  ///
  /// In en, this message translates to:
  /// **'Run Ollama'**
  String get runOllama;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Money flow'**
  String get sankey;

  /// Sankey chart
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get sankeyAllCategories;

  /// Sankey chart
  ///
  /// In en, this message translates to:
  /// **'Per month'**
  String get sankeyAveragePerMonth;

  /// Sankey chart
  ///
  /// In en, this message translates to:
  /// **'Per year'**
  String get sankeyAveragePerYear;

  /// Sankey chart
  ///
  /// In en, this message translates to:
  /// **'Bank & cash'**
  String get sankeyBankAndCash;

  /// Sankey chart
  ///
  /// In en, this message translates to:
  /// **'vs previous period'**
  String get sankeyChangeVsPrevious;

  /// Sankey chart
  ///
  /// In en, this message translates to:
  /// **'{percent} of money moved is categorized'**
  String sankeyCoverage(String percent);

  /// Sankey chart
  ///
  /// In en, this message translates to:
  /// **'Debt paydown'**
  String get sankeyDebtPaydown;

  /// Sankey chart
  ///
  /// In en, this message translates to:
  /// **'Earned income'**
  String get sankeyEarnedIncome;

  /// Sankey chart
  ///
  /// In en, this message translates to:
  /// **'Click a category to see its subcategories, double-click to view its transactions'**
  String get sankeyHint;

  /// Sankey chart
  ///
  /// In en, this message translates to:
  /// **'Investment income'**
  String get sankeyInvestmentIncome;

  /// Sankey chart
  ///
  /// In en, this message translates to:
  /// **'Money in'**
  String get sankeyMoneyIn;

  /// Sankey chart
  ///
  /// In en, this message translates to:
  /// **'Money out'**
  String get sankeyMoneyOut;

  /// Sankey chart
  ///
  /// In en, this message translates to:
  /// **'{percent} of income'**
  String sankeyOfIncome(String percent);

  /// Sankey chart
  ///
  /// In en, this message translates to:
  /// **'Other ({count})'**
  String sankeyOther(String count);

  /// Sankey chart
  ///
  /// In en, this message translates to:
  /// **'Overspent'**
  String get sankeyOverspent;

  /// Sankey chart
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get sankeySaved;

  /// Sankey chart
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get sankeyShare;

  /// Sankey chart
  ///
  /// In en, this message translates to:
  /// **'Uncategorized'**
  String get sankeyUncategorized;

  /// Sankey chart
  ///
  /// In en, this message translates to:
  /// **'Untracked transfers'**
  String get sankeyUntrackedTransfers;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @saveAs.
  ///
  /// In en, this message translates to:
  /// **'Save As...'**
  String get saveAs;

  /// No description provided for @saveAsCsvZip.
  ///
  /// In en, this message translates to:
  /// **'Save As CSV-ZIP...'**
  String get saveAsCsvZip;

  /// No description provided for @saveAsSqlite.
  ///
  /// In en, this message translates to:
  /// **'Save As SQLite...'**
  String get saveAsSqlite;

  /// No description provided for @savingFile.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get savingFile;

  /// No description provided for @savingLabel.
  ///
  /// In en, this message translates to:
  /// **'Saving'**
  String get savingLabel;

  /// No description provided for @searchForPayee.
  ///
  /// In en, this message translates to:
  /// **'Search for Payee'**
  String get searchForPayee;

  /// No description provided for @securitySymbolInvalid.
  ///
  /// In en, this message translates to:
  /// **'Security \"{symbol}\" is not valid'**
  String securitySymbolInvalid(String symbol);

  /// No description provided for @selectAllCount.
  ///
  /// In en, this message translates to:
  /// **'Select all {count}'**
  String selectAllCount(String count);

  /// No description provided for @selectARentalPropertyToSeeItsPL.
  ///
  /// In en, this message translates to:
  /// **'Select a rental property to see its profit & loss'**
  String get selectARentalPropertyToSeeItsPL;

  /// No description provided for @selectCategory.
  ///
  /// In en, this message translates to:
  /// **'Select a category'**
  String get selectCategory;

  /// No description provided for @selectColumn.
  ///
  /// In en, this message translates to:
  /// **'Select column'**
  String get selectColumn;

  /// No description provided for @selectDate.
  ///
  /// In en, this message translates to:
  /// **'Select date'**
  String get selectDate;

  /// No description provided for @selectHeaderRow.
  ///
  /// In en, this message translates to:
  /// **'Select Header Row'**
  String get selectHeaderRow;

  /// No description provided for @selectTheRowThatContainsTheColumnHeadersAutomaticallySelectedBasedOnContent.
  ///
  /// In en, this message translates to:
  /// **'Select the row that contains the column headers (automatically selected based on content):'**
  String get selectTheRowThatContainsTheColumnHeadersAutomaticallySelectedBasedOnContent;

  /// No description provided for @selectValidAccounts.
  ///
  /// In en, this message translates to:
  /// **'Select valid accounts.'**
  String get selectValidAccounts;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @sender.
  ///
  /// In en, this message translates to:
  /// **'Sender'**
  String get sender;

  /// No description provided for @setApiKey.
  ///
  /// In en, this message translates to:
  /// **'Set API Key'**
  String get setApiKey;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @settingsMenuItem.
  ///
  /// In en, this message translates to:
  /// **'Settings...'**
  String get settingsMenuItem;

  /// No description provided for @setUpClaudeDesktop.
  ///
  /// In en, this message translates to:
  /// **'Set up Claude Desktop'**
  String get setUpClaudeDesktop;

  /// No description provided for @shares.
  ///
  /// In en, this message translates to:
  /// **'Shares'**
  String get shares;

  /// No description provided for @shortcutZoomDecrease.
  ///
  /// In en, this message translates to:
  /// **'Cmd/Ctrl -'**
  String get shortcutZoomDecrease;

  /// No description provided for @shortcutZoomIncrease.
  ///
  /// In en, this message translates to:
  /// **'Cmd/Ctrl +'**
  String get shortcutZoomIncrease;

  /// No description provided for @shortcutZoomReset.
  ///
  /// In en, this message translates to:
  /// **'Cmd/Ctrl 0'**
  String get shortcutZoomReset;

  /// No description provided for @showEveryPattern.
  ///
  /// In en, this message translates to:
  /// **'Show every pattern'**
  String get showEveryPattern;

  /// No description provided for @showingFirstMaxrowsOfRowcountEligibleRows.
  ///
  /// In en, this message translates to:
  /// **'Showing first {maxRows} of {rowCount} eligible rows'**
  String showingFirstMaxrowsOfRowcountEligibleRows(String maxRows, String rowCount);

  /// No description provided for @showingRowcountEligibleRowsExcludedRowsWith3Columns.
  ///
  /// In en, this message translates to:
  /// **'Showing {rowCount} eligible rows (excluded rows with < 3 columns)'**
  String showingRowcountEligibleRowsExcludedRowsWith3Columns(String rowCount);

  /// No description provided for @showList.
  ///
  /// In en, this message translates to:
  /// **'Show list'**
  String get showList;

  /// No description provided for @showOneRowPerPayee.
  ///
  /// In en, this message translates to:
  /// **'Show one row per payee'**
  String get showOneRowPerPayee;

  /// No description provided for @showPayeeTransactions.
  ///
  /// In en, this message translates to:
  /// **'Show transactions for this payee'**
  String get showPayeeTransactions;

  /// No description provided for @sidePanelExpandCollapseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Expand/collapse panel'**
  String get sidePanelExpandCollapseTooltip;

  /// No description provided for @skippingDuplicate.
  ///
  /// In en, this message translates to:
  /// **' Skipping Duplicate '**
  String get skippingDuplicate;

  /// No description provided for @smallScreenContentGoesHere.
  ///
  /// In en, this message translates to:
  /// **'Small screen content goes here'**
  String get smallScreenContentGoesHere;

  /// No description provided for @split.
  ///
  /// In en, this message translates to:
  /// **'Split'**
  String get split;

  /// No description provided for @splitRatio.
  ///
  /// In en, this message translates to:
  /// **'{numerator} for {denominator}'**
  String splitRatio(String numerator, String denominator);

  /// No description provided for @splits.
  ///
  /// In en, this message translates to:
  /// **'Splits'**
  String get splits;

  /// No description provided for @start.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get start;

  /// No description provided for @statementDate.
  ///
  /// In en, this message translates to:
  /// **'Statement date'**
  String get statementDate;

  /// No description provided for @stock.
  ///
  /// In en, this message translates to:
  /// **'Stock'**
  String get stock;

  /// No description provided for @stocks.
  ///
  /// In en, this message translates to:
  /// **'Stocks'**
  String get stocks;

  /// No description provided for @stocksTrackingDescription.
  ///
  /// In en, this message translates to:
  /// **'Stocks tracking.'**
  String get stocksTrackingDescription;

  /// No description provided for @stop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stop;

  /// No description provided for @success.
  ///
  /// In en, this message translates to:
  /// **'Success'**
  String get success;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Suggestion'**
  String get suggestion;

  /// No description provided for @switchView.
  ///
  /// In en, this message translates to:
  /// **'Switch view'**
  String get switchView;

  /// No description provided for @symbol.
  ///
  /// In en, this message translates to:
  /// **'Symbol'**
  String get symbol;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Taxes'**
  String get taxes;

  /// No description provided for @themeColor.
  ///
  /// In en, this message translates to:
  /// **'Theme color'**
  String get themeColor;

  /// No description provided for @themeColorBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get themeColorBlue;

  /// No description provided for @themeColorGreen.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get themeColorGreen;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Orange'**
  String get themeColorOrange;

  /// No description provided for @themeColorPink.
  ///
  /// In en, this message translates to:
  /// **'Pink'**
  String get themeColorPink;

  /// No description provided for @themeColorPurple.
  ///
  /// In en, this message translates to:
  /// **'Purple'**
  String get themeColorPurple;

  /// No description provided for @themeColorTeal.
  ///
  /// In en, this message translates to:
  /// **'Teal'**
  String get themeColorTeal;

  /// No description provided for @themeColorYellow.
  ///
  /// In en, this message translates to:
  /// **'Yellow'**
  String get themeColorYellow;

  /// No description provided for @thinking.
  ///
  /// In en, this message translates to:
  /// **'Thinking...'**
  String get thinking;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get timeline;

  /// No description provided for @timestampTimestamp.
  ///
  /// In en, this message translates to:
  /// **'Timestamp: {timestamp}'**
  String timestampTimestamp(String timestamp);

  /// No description provided for @toAccount.
  ///
  /// In en, this message translates to:
  /// **'To Account'**
  String get toAccount;

  /// No description provided for @toCategory.
  ///
  /// In en, this message translates to:
  /// **'To category'**
  String get toCategory;

  /// No description provided for @toggleBrightness.
  ///
  /// In en, this message translates to:
  /// **'Toggle brightness'**
  String get toggleBrightness;

  /// No description provided for @toPayee.
  ///
  /// In en, this message translates to:
  /// **'To payee'**
  String get toPayee;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @totalTransactionAmount.
  ///
  /// In en, this message translates to:
  /// **'Total Transaction Amount'**
  String get totalTransactionAmount;

  /// No description provided for @trackYourStockPortfolioDescription.
  ///
  /// In en, this message translates to:
  /// **'Track your stock portfolio.'**
  String get trackYourStockPortfolioDescription;

  /// No description provided for @transaction.
  ///
  /// In en, this message translates to:
  /// **'Transaction'**
  String get transaction;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get transactions;

  /// No description provided for @transactionsAddedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} transactions added'**
  String transactionsAddedCount(String count);

  /// No description provided for @transactionsAveraging.
  ///
  /// In en, this message translates to:
  /// **'{count} transactions averaging'**
  String transactionsAveraging(String count);

  /// No description provided for @transactionsDescription.
  ///
  /// In en, this message translates to:
  /// **'Details actions of your accounts.'**
  String get transactionsDescription;

  /// No description provided for @transactionsFoundInFileToImport.
  ///
  /// In en, this message translates to:
  /// **'{count} transactions found in {fileType} file, to be imported into \"{account}\"'**
  String transactionsFoundInFileToImport(String count, String fileType, String account);

  /// No description provided for @transactionSplit.
  ///
  /// In en, this message translates to:
  /// **'Transaction split'**
  String get transactionSplit;

  /// No description provided for @transactionsUpdatedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} transactions updated'**
  String transactionsUpdatedCount(String count);

  /// No description provided for @transfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get transfer;

  /// No description provided for @transfers.
  ///
  /// In en, this message translates to:
  /// **'Transfers'**
  String get transfers;

  /// No description provided for @transfersBetweenAccountsDescription.
  ///
  /// In en, this message translates to:
  /// **'Transfers between accounts.'**
  String get transfersBetweenAccountsDescription;

  /// No description provided for @transferScanSummary.
  ///
  /// In en, this message translates to:
  /// **'Found {candidates} possible transfer in {accounts} transactions'**
  String transferScanSummary(String candidates, String accounts);

  /// No description provided for @trend.
  ///
  /// In en, this message translates to:
  /// **'Trend'**
  String get trend;

  /// No description provided for @unableToOpenFile.
  ///
  /// In en, this message translates to:
  /// **'Unable to open {fileName}'**
  String unableToOpenFile(String fileName);

  /// No description provided for @units.
  ///
  /// In en, this message translates to:
  /// **'Units'**
  String get units;

  /// No description provided for @unknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get unknown;

  /// No description provided for @unsavedChanges.
  ///
  /// In en, this message translates to:
  /// **'Unsaved changes'**
  String get unsavedChanges;

  /// No description provided for @unsavedChangesDownloadMessage.
  ///
  /// In en, this message translates to:
  /// **'You have {count} unsaved changes. Download a copy of the file with them before continuing?'**
  String unsavedChangesDownloadMessage(String count);

  /// No description provided for @unsavedChangesMessage.
  ///
  /// In en, this message translates to:
  /// **'You have {count} unsaved changes. Save them before continuing?'**
  String unsavedChangesMessage(String count);

  /// No description provided for @unselectAllCount.
  ///
  /// In en, this message translates to:
  /// **'Unselect all {count}'**
  String unselectAllCount(String count);

  /// No description provided for @unsupportedFileType.
  ///
  /// In en, this message translates to:
  /// **'Unsupported file type {fileType}'**
  String unsupportedFileType(String fileType);

  /// No description provided for @unsupportedImportFile.
  ///
  /// In en, this message translates to:
  /// **'fMoney can\'t import \"{fileName}\". Use a CSV, Excel, OFX, QFX, QIF or PDF file.'**
  String unsupportedImportFile(String fileName);

  /// No description provided for @updateAvailableMessage.
  ///
  /// In en, this message translates to:
  /// **'fMoney {version} is available (current version: {currentVersion}).'**
  String updateAvailableMessage(String version, String currentVersion);

  /// No description provided for @updateCannotInstallHere.
  ///
  /// In en, this message translates to:
  /// **'This copy of fMoney can\'t replace itself where it is installed. Download the new version and replace this one.'**
  String get updateCannotInstallHere;

  /// No description provided for @updateCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not check for updates. Check your internet connection and try again.'**
  String get updateCheckFailed;

  /// No description provided for @updateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not install the update: {error}'**
  String updateFailed(String error);

  /// No description provided for @useDemoData.
  ///
  /// In en, this message translates to:
  /// **'Use Demo Data'**
  String get useDemoData;

  /// No description provided for @value.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get value;

  /// No description provided for @versionInformation.
  ///
  /// In en, this message translates to:
  /// **'Version Information'**
  String get versionInformation;

  /// No description provided for @versionLabel.
  ///
  /// In en, this message translates to:
  /// **'Version:'**
  String get versionLabel;

  /// No description provided for @viewClosedAccounts.
  ///
  /// In en, this message translates to:
  /// **'View closed accounts'**
  String get viewClosedAccounts;

  /// No description provided for @viewLicenses.
  ///
  /// In en, this message translates to:
  /// **'View Licenses'**
  String get viewLicenses;

  /// No description provided for @viewMessageDetails.
  ///
  /// In en, this message translates to:
  /// **'View message details'**
  String get viewMessageDetails;

  /// No description provided for @viewPromptDetails.
  ///
  /// In en, this message translates to:
  /// **'View prompt details'**
  String get viewPromptDetails;

  /// No description provided for @warning.
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get warning;

  /// One-line promise under the app name on the welcome page.
  ///
  /// In en, this message translates to:
  /// **'Your money, private and on your device.'**
  String get welcomeTagline;

  /// No description provided for @welcomeToFmoney.
  ///
  /// In en, this message translates to:
  /// **'Welcome to fMoney'**
  String get welcomeToFmoney;

  /// No description provided for @welcomeToYourAiAccountant.
  ///
  /// In en, this message translates to:
  /// **'Welcome to your AI Accountant'**
  String get welcomeToYourAiAccountant;

  /// No description provided for @whoIsGettingYourMoney.
  ///
  /// In en, this message translates to:
  /// **'Who is getting your money.'**
  String get whoIsGettingYourMoney;

  /// No description provided for @xlsxFileContainsNoDataRows.
  ///
  /// In en, this message translates to:
  /// **'XLSX file contains no data rows.'**
  String get xlsxFileContainsNoDataRows;

  /// No description provided for @xlsxFileContainsNoValidData.
  ///
  /// In en, this message translates to:
  /// **'XLSX file contains no valid data.'**
  String get xlsxFileContainsNoValidData;

  /// No description provided for @xlsxImportCancelled.
  ///
  /// In en, this message translates to:
  /// **'XLSX import cancelled.'**
  String get xlsxImportCancelled;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get year;

  /// No description provided for @yearsUnit.
  ///
  /// In en, this message translates to:
  /// **'years'**
  String get yearsUnit;

  /// No description provided for @yearUnit.
  ///
  /// In en, this message translates to:
  /// **'year'**
  String get yearUnit;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Zoom'**
  String get zoom;

  /// No description provided for @zoomActualSize.
  ///
  /// In en, this message translates to:
  /// **'Actual Size'**
  String get zoomActualSize;

  /// No description provided for @zoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom In'**
  String get zoomIn;

  /// No description provided for @zoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom Out'**
  String get zoomOut;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'es', 'fr', 'pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
