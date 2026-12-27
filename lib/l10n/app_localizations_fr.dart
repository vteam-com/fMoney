// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get about => 'À propos';

  @override
  String get aboutMenuItem => 'À propos...';

  @override
  String get account => 'Compte';

  @override
  String get accountNames => 'Noms des comptes';

  @override
  String get accounts => 'Comptes';

  @override
  String get accountsDescription => 'Vos principaux actifs.';

  @override
  String get activeLabel => 'Actif';

  @override
  String get actualPerMonth => 'Réel/M';

  @override
  String get actualPerYear => 'Réel/A';

  @override
  String get add => 'Ajouter';

  @override
  String get addInvestment => 'Ajouter un investissement';

  @override
  String get addInvestmentTransaction => 'Ajouter une transaction d\'investissement';

  @override
  String get addNewAccount => 'Ajouter un nouveau compte';

  @override
  String get addNewAlias => 'Ajouter une règle de nom';

  @override
  String get addNewCategory => 'Ajouter une nouvelle catégorie';

  @override
  String get addNewEvent => 'Ajouter un nouvel événement';

  @override
  String get addNewTransactions => 'Ajouter des transactions';

  @override
  String get addTransactionBetweenTwoAccounts => 'Un virement d\'un de vos comptes vers un autre.';

  @override
  String get addTransactionsMenuItem => 'Ajouter des transactions...';

  @override
  String aiChangeAddAccount(String name) {
    return 'Ajouter le compte « $name » :';
  }

  @override
  String aiChangeAddEvent(String name) {
    return 'Ajouter l\'événement « $name » :';
  }

  @override
  String aiChangeCreateAlias(String pattern, String payee, String count) {
    return 'Créer la règle de nom « $pattern » pour le bénéficiaire « $payee ». Transactions renommées ($count) :';
  }

  @override
  String get aiChangeLinkTransfer => 'Lier ces deux transactions en un seul transfert :';

  @override
  String aiChangeMakeTransfer(String account, String count) {
    return 'Faire de ces transactions ($count) des transferts vers « $account » :';
  }

  @override
  String aiChangeMergePayees(String payee, String count) {
    return 'Fusionner ces bénéficiaires dans « $payee » ($count transactions déplacées) :';
  }

  @override
  String aiChangeSetCategory(String category, String count) {
    return 'Mettre la catégorie « $category » sur ces transactions ($count) :';
  }

  @override
  String aiChangeUpdateEvent(String name) {
    return 'Modifier l\'événement « $name » :';
  }

  @override
  String get aiConfirmChangePendingNote =>
      'Rien n\'est enregistré : le changement reste en attente jusqu\'à ce que vous enregistriez, et vous pouvez encore l\'annuler.';

  @override
  String get aiConfirmChangeTitle => 'Appliquer le changement de l\'IA ?';

  @override
  String aiListCaption(String label) {
    return 'IA : $label';
  }

  @override
  String get aiNoMatchingAccountFound => 'Aucun compte correspondant trouvé. Sélectionnez un compte pour continuer.';

  @override
  String get aiNoOpenAccountsAvailableForImport => 'Aucun compte ouvert n\'est disponible pour l\'importation.';

  @override
  String get aiPdfNotBankStatement => 'Aucune transaction de relevé bancaire n\'a été détectée dans ce PDF.';

  @override
  String get aiReadingPdfStatement => 'Lecture du relevé PDF...';

  @override
  String aiShowFoundTransactions(String count) {
    return 'Afficher les $count transactions trouvées';
  }

  @override
  String get aiStatementAccountFoundLabel => 'Compte trouvé';

  @override
  String get aiStatementAccountNotFoundSelectDestinationAccount =>
      'n\'a pas été trouvé dans vos comptes. Veuillez sélectionner le compte de destination.';

  @override
  String get aiStatementBalance => 'Solde du relevé';

  @override
  String get aiUnableToReadPdf => 'Impossible de lire ce fichier PDF.';

  @override
  String get alias => 'Règle de nom';

  @override
  String get aliases => 'Règles de noms';

  @override
  String get aliasPatternAnyCharacter => 'N’importe quel caractère';

  @override
  String get aliasPatternAnyText => 'N’importe quel texte';

  @override
  String get aliasPatternAnyTextOrNothing => 'N’importe quel texte, ou rien';

  @override
  String aliasPatternAtLeast(String item, String min) {
    return '$item, $min fois ou plus';
  }

  @override
  String aliasPatternBetween(String item, String min, String max) {
    return '$item, de $min à $max fois';
  }

  @override
  String aliasPatternCharacterSet(String set) {
    return 'Un des caractères « $set »';
  }

  @override
  String aliasPatternChoice(String number) {
    return 'Choix $number';
  }

  @override
  String aliasPatternChoices(String count) {
    return 'Un de ces $count choix';
  }

  @override
  String get aliasPatternDigit => 'Un chiffre';

  @override
  String get aliasPatternEnd => 'La fin du texte';

  @override
  String aliasPatternExactly(String item, String min) {
    return '$item, $min fois';
  }

  @override
  String aliasPatternExactText(String text) {
    return 'Correspond à un texte bancaire ou un nom de bénéficiaire égal à « $text », sans tenir compte de la casse';
  }

  @override
  String get aliasPatternGroup => 'Ce groupe';

  @override
  String get aliasPatternIgnoreCase => 'Majuscules et minuscules sont traitées pareil';

  @override
  String get aliasPatternInvalid => 'Ce n’est pas une expression régulière valide';

  @override
  String get aliasPatternMatchCase => 'Les majuscules et minuscules doivent correspondre';

  @override
  String aliasPatternNoBetter(String count) {
    return 'Aucun meilleur motif trouvé. Celui-ci correspond à $count transactions.';
  }

  @override
  String aliasPatternNotCharacterSet(String set) {
    return 'Un caractère autre que « $set »';
  }

  @override
  String get aliasPatternNumber => 'Un nombre (un chiffre ou plus)';

  @override
  String aliasPatternOneOrMore(String item) {
    return '$item, une fois ou plus';
  }

  @override
  String get aliasPatternOptimize => 'Optimiser';

  @override
  String aliasPatternOptional(String item) {
    return '$item, facultatif';
  }

  @override
  String aliasPatternOther(String part) {
    return 'Le motif « $part »';
  }

  @override
  String get aliasPatternSpace => 'Une espace';

  @override
  String get aliasPatternStart => 'Le début du texte';

  @override
  String aliasPatternSuggested(String count, String current) {
    return 'Motif suggéré, correspond à $count transactions (actuellement $current) :';
  }

  @override
  String aliasPatternText(String text) {
    return 'Le texte « $text »';
  }

  @override
  String get aliasPatternUseSuggestion => 'Utiliser';

  @override
  String get aliasPatternWholeText => 'Il doit correspondre à tout le texte bancaire ou au nom du bénéficiaire';

  @override
  String get aliasPatternWordCharacter => 'Une lettre, un chiffre ou un trait de soulignement';

  @override
  String aliasPatternZeroOrMore(String item) {
    return '$item, autant de fois que voulu, ou aucune';
  }

  @override
  String get allLabel => 'Tous';

  @override
  String get allowClaudeDesktop => 'Autoriser Claude Desktop à utiliser fMoney';

  @override
  String get allowClaudeDesktopDetails =>
      'Tant que fMoney est ouvert, Claude Desktop peut consulter vos comptes, transactions et événements, et proposer des modifications que vous confirmez dans fMoney. Ce qu\'il lit est envoyé à Anthropic par votre compte Claude.';

  @override
  String get allTime => 'Depuis toujours';

  @override
  String get allYourMajorLifeEventsDescription => 'Tous vos événements de vie majeurs';

  @override
  String get amount => 'Montant';

  @override
  String get amountIsMatching => 'Le montant correspond';

  @override
  String get amountIsOffBy => 'Le montant diffère de';

  @override
  String get amountPerUnit => 'Montant par unité';

  @override
  String get analyzeSpending => 'Analyser les dépenses';

  @override
  String get appCopyright => '© 2024 fMoney Team. Tous droits réservés.';

  @override
  String get appDescription => 'Application gratuite de gestion financière personnelle Flutter open-source';

  @override
  String get appearance => 'Apparence';

  @override
  String get append => 'Ajouter';

  @override
  String appIsUpToDate(String version) {
    return 'fMoney est à jour (version $version).';
  }

  @override
  String get appLongDescription =>
      'Une solution complète de gestion d\'argent pour suivre les dépenses, gérer les budgets et surveiller les investissements.';

  @override
  String get apply => 'Appliquer';

  @override
  String get applyAliasToTransactions => 'Appliquer la règle aux transactions existantes';

  @override
  String get appName => 'fMoney';

  @override
  String get approveCategory => 'Approuver la catégorie';

  @override
  String get appTitle => 'fMoney par VTeam';

  @override
  String get assets => 'Actifs';

  @override
  String get assistantApplyCategory => 'Appliquer la catégorie';

  @override
  String assistantApplyCategoryQuestion(String count) {
    return 'Donner à ces $count transactions la catégorie ci-dessous. Choisissez-en une autre si la suggestion est fausse. Les modifications restent en attente jusqu\'à l\'enregistrement.';
  }

  @override
  String assistantApplyFixQuestion(String fix, String count) {
    return '$fix : $count éléments seront modifiés. Les modifications restent en attente jusqu\'à l\'enregistrement.';
  }

  @override
  String assistantAssetsAndLoansTab(String count) {
    return 'Actifs et prêts ($count)';
  }

  @override
  String get assistantAttachOne => 'Rattacher';

  @override
  String get assistantAttachToParent => 'Rattacher au parent';

  @override
  String get assistantCardBalanceTransferExplanation =>
      'Cette carte doit encore un solde après sa dernière transaction, et le premier paiement de la carte qui l\'a remplacée paie ses propres achats plus exactement ce solde : le solde est passé sur la nouvelle carte, mais aucun transfert ne l\'enregistre. Enregistrer le transfert solde l\'ancienne carte et complète le premier relevé de la nouvelle.';

  @override
  String get assistantCardBalanceTransferSummary => 'Solde resté sur une carte remplacée';

  @override
  String get assistantCardPaymentExplanation =>
      'Chacun de ces paiements est égal au solde de cette carte peu avant, comme le fait un paiement automatique du relevé, mais il a été enregistré comme une transaction ordinaire. La carte ne le montre jamais comme payé, donc son solde ne cesse de grandir. Enregistrés comme transferts vers la carte, chaque relevé est de nouveau soldé.';

  @override
  String get assistantCardPaymentSummary => 'Paiements de carte enregistrés comme transactions ordinaires';

  @override
  String assistantCategoriesTab(String count) {
    return 'Catégories ($count)';
  }

  @override
  String assistantCategoryTransactionCount(String count) {
    return '$count opérations';
  }

  @override
  String get assistantChangeTransferAccountOne => 'Changer de compte';

  @override
  String get assistantChangeTransferAccounts => 'Changer vers le bon compte';

  @override
  String get assistantChatDesktopOnlyMessage =>
      'Posez des questions sur vos finances à une IA qui fonctionne sur votre propre ordinateur : vos données ne le quittent jamais. La discussion est disponible dans l\'application fMoney pour macOS et Windows.';

  @override
  String get assistantChatDesktopOnlyTitle => 'Discutez avec une IA sur votre ordinateur';

  @override
  String get assistantChatTab => 'Discussion';

  @override
  String get assistantDanglingTransferExplanation =>
      'Chacun pointe vers un transfert qui n\'existe plus, ou qui pointe ailleurs, donc les deux comptes ne concordent plus. En faire des transactions ordinaires conserve leurs montants ; vous pourrez ensuite les catégoriser ou les relier à nouveau.';

  @override
  String get assistantDanglingTransferSummary => 'Transferts sans leur contrepartie';

  @override
  String get assistantDeleteCopies => 'Supprimer les copies';

  @override
  String get assistantDismiss => 'Ignorer';

  @override
  String get assistantDuplicateImportExplanation =>
      'Chacune de ces transactions a le même identifiant bancaire et le même montant qu\'une autre importée quelques jours plus tôt dans le même compte : le même téléchargement a été importé deux fois. Les copies faussent le solde, et les relevés ne correspondent plus aux paiements. Supprimer les copies garde les originaux.';

  @override
  String get assistantDuplicateImportSummary => 'Transactions importées deux fois';

  @override
  String get assistantGapNotPaidOff => 'Solde de carte non remboursé';

  @override
  String get assistantGapNoTransactions => 'Aucune transaction téléchargée';

  @override
  String get assistantGapNotReconciled => 'Non rapproché';

  @override
  String assistantGapPeriod(String from, String to) {
    return 'Du $from au $to';
  }

  @override
  String assistantGapStatements(String count) {
    return 'Relevés manquants : $count';
  }

  @override
  String assistantGapUnpaidStatements(String count) {
    return 'Relevés non remboursés : $count';
  }

  @override
  String assistantInstallOnPlatform(String platform) {
    return 'Installer sur $platform';
  }

  @override
  String get assistantLinkAsTransfers => 'Tout lier en transferts';

  @override
  String assistantLinkAsTransfersQuestion(String count) {
    return 'Lier ces $count paires en transferts ? Les modifications restent en attente jusqu\'à l\'enregistrement.';
  }

  @override
  String get assistantLinkPair => 'Lier';

  @override
  String get assistantMakeRegular => 'En faire des transactions ordinaires';

  @override
  String get assistantMakeRegularOne => 'Rendre ordinaire';

  @override
  String assistantMisdirectedTransferExplanation(String from, String payee, String to) {
    return 'Le relevé d\'une carte se paie une fois, mais chacun de ces jours $from a reçu deux paiements $payee et $to, payée d\'habitude le même jour, aucun. Le paiement qui correspond aux dépenses de $from reste. L\'autre ne correspond à aucune : il a très probablement payé $to. Changez son compte et les deux soldes redeviennent justes.';
  }

  @override
  String assistantMisdirectedTransferKept(String amount) {
    return '$amount correspond à ses dépenses : reste';
  }

  @override
  String assistantMisdirectedTransferMoved(String amount, String account) {
    return '$amount ne correspond à aucune de ses dépenses : appartient à $account';
  }

  @override
  String get assistantMisdirectedTransferSummary => 'Carte payée deux fois le même jour';

  @override
  String assistantMisdirectedTransferTwoPayments(String account) {
    return 'Deux paiements vers $account';
  }

  @override
  String assistantMoreRows(String count) {
    return 'Et $count de plus';
  }

  @override
  String get assistantMoveOne => 'Convertir en transfert…';

  @override
  String get assistantMoveOneQuestion =>
      'Convertir cette transaction en transfert vers ce compte. Les modifications restent en attente jusqu\'à l\'enregistrement.';

  @override
  String get assistantMoveToAccount => 'Convertir en transferts…';

  @override
  String assistantMoveToAccountQuestion(String count) {
    return 'Convertir ces $count transactions en transferts vers ce compte. Les modifications restent en attente jusqu\'à l\'enregistrement.';
  }

  @override
  String get assistantMoveToAccountTitle => 'Convertir en transferts';

  @override
  String get assistantNewAccount => 'Nouveau compte';

  @override
  String get assistantNewAccountName => 'Nom du compte';

  @override
  String get assistantNoStatementGaps => 'Aucun relevé manquant : les relevés de chaque compte sont à jour.';

  @override
  String get assistantNoSuggestions => 'Aucune suggestion : votre comptabilité semble en ordre.';

  @override
  String get assistantParentlessCategoryExplanation =>
      'Leur nom indique où elles vont, par exemple Maison:Factures, mais elles n\'ont pas de parent ; les rapports les comptent donc comme des catégories principales distinctes. Les rattacher crée tout parent manquant.';

  @override
  String get assistantParentlessCategorySummary => 'Catégories non rattachées à leur parent';

  @override
  String get assistantRecordBalanceTransfer => 'Enregistrer le transfert';

  @override
  String get assistantRecordCardPaymentOne => 'Enregistrer';

  @override
  String get assistantRecordCardPayments => 'Enregistrer comme paiements de carte';

  @override
  String get assistantSetTypeOne => 'Définir le type';

  @override
  String get assistantSetTypes => 'Appliquer les types proposés';

  @override
  String get assistantShowInAccount => 'Afficher dans le compte';

  @override
  String get assistantStatementsIntro =>
      'Ce qui empêche vos comptes de balancer avec leurs relevés. D\'abord les erreurs que l\'Assistant peut corriger, comme des transactions importées deux fois ; puis les périodes qu\'aucun relevé bancaire ne couvre, où un relevé n\'a jamais été téléchargé ou rapproché : téléchargez ceux qui manquent, puis rapprochez-les.';

  @override
  String assistantStatementsTab(String count) {
    return 'Relevés ($count)';
  }

  @override
  String get assistantSuggestionsIntro =>
      'L\'Assistant vérifie votre comptabilité pour repérer ce qui fausse vos rapports. Les corrections sont des modifications en attente : rien n\'est enregistré avant que vous n\'enregistriez.';

  @override
  String assistantTransferSideAdded(String account, String amount) {
    return 'Aucune transaction correspondante dans $account : $amount y sera ajouté';
  }

  @override
  String assistantTransfersTab(String count) {
    return 'Transferts ($count)';
  }

  @override
  String get assistantUncategorizedExplanation =>
      'Ces transactions n\'ont pas de catégorie, mais leur bénéficiaire a habituellement celle-ci. L\'argent non catégorisé manque dans vos rapports par catégorie et dans votre budget.';

  @override
  String get assistantUncategorizedSummary =>
      'Transactions non catégorisées dont le bénéficiaire a habituellement cette catégorie';

  @override
  String get assistantUnlinkedTransferExplanation =>
      'Le même montant quitte un compte et arrive dans l\'autre en quelques jours, enregistré comme deux transactions séparées. Lié en un seul transfert, il n\'apparaît plus dans vos revenus et dépenses.';

  @override
  String get assistantUnlinkedTransferSummary => 'Paires qui ressemblent à un transfert enregistré deux fois';

  @override
  String get assistantUntypedCategoryExplanation =>
      'Les transactions de ces catégories sont exclues des totaux de revenus et de dépenses et des budgets. Le type proposé vient de la catégorie parente, ou sinon du fait que l\'argent entre ou sort surtout.';

  @override
  String get assistantUntypedCategorySummary => 'Catégories qui ne sont ni revenu ni dépense';

  @override
  String get assistantUsualTransferExplanation =>
      'Le même bénéficiaire ou mémo était auparavant enregistré comme transfert vers ce compte, mais pas ces transactions. Celles qui ont déjà une catégorie répètent aussi le montant des transferts précédents. Enregistrées comme transferts, elles gardent justes les soldes des deux comptes. S\'il allait vers plus d\'un compte, choisissez le bon pour chaque transaction.';

  @override
  String get assistantUsualTransferSummary => 'Transactions qui étaient des transferts auparavant';

  @override
  String get assistantWealthMovementExplanation =>
      'Acheter ou vendre une maison, une voiture ou des placements, ou emprunter et rembourser un prêt, déplace votre patrimoine entre ce que vous possédez et ce que vous devez ; ce n\'est ni un revenu ni une dépense. Classé en revenus et dépenses, cela gonfle les deux et cache vos vrais flux de trésorerie. Enregistrez-les comme transferts vers un compte d\'actif ou de prêt.';

  @override
  String get assistantWealthMovementSummary =>
      'Montants importants qui ressemblent à un achat, une vente ou un emprunt';

  @override
  String get availableOn => 'Disponible sur';

  @override
  String get averageCost => 'Coût moyen';

  @override
  String get averages => 'Moyennes';

  @override
  String get avgLabel => 'Moy. : ';

  @override
  String get badDateFormat => 'Format de date invalide';

  @override
  String get banks => 'Banques';

  @override
  String browserFileMissing(String fileName) {
    return '$fileName n\'existe plus.';
  }

  @override
  String browserOpenDenied(String fileName) {
    return 'Le navigateur n\'a pas autorisé fMoney à ouvrir $fileName.';
  }

  @override
  String browserWriteDenied(String fileName) {
    return 'Le navigateur n\'a pas autorisé fMoney à enregistrer dans $fileName.';
  }

  @override
  String get budget => 'Budget';

  @override
  String get budgetAccuracyActualZero => 'Le montant réel est zéro. Impossible de calculer des pourcentages.';

  @override
  String get budgetAccuracyBothZero =>
      'Les montants budgété et réel sont tous deux à zéro. La précision est indéfinie.';

  @override
  String budgetAccuracyPercent(String value) {
    return 'Précision :    $value%';
  }

  @override
  String get budgetedPerMonth => 'Budgété/M';

  @override
  String get budgetedPerYear => 'Budgété/A';

  @override
  String budgetVariancePercent(String value) {
    return 'Variation :    $value%';
  }

  @override
  String get budgetVarianceUndefined => 'Le montant budgété est zéro. La variation est indéfinie.';

  @override
  String get buildNumberLabel => 'Numéro de build :';

  @override
  String get buySellDividend => 'Enregistrer une opération ou un dividende dans un compte de placement.';

  @override
  String get cancel => 'Annuler';

  @override
  String get cannotMoveCategoryUnderItself =>
      'Impossible de déplacer une catégorie sous elle-même ou sous une de ses sous-catégories.';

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
    return 'Relevé du $from au $to : dépenses $charges, solde $balance. Le paiement de $paid le $date diffère de $difference : des transactions manquent ou sont en trop.';
  }

  @override
  String cardStatementPaidSummary(String from, String to, String charges, String balance, String paid, String date) {
    return 'Relevé du $from au $to : dépenses $charges, solde $balance. Payé $paid le $date.';
  }

  @override
  String cardStatementUnpaidSummary(String from, String to, String charges, String balance) {
    return 'Non payé depuis le $from : dépenses $charges, $balance dû au $to.';
  }

  @override
  String get cash => 'Liquidités';

  @override
  String get cashFlow => 'Flux de trésorerie';

  @override
  String get categories => 'Catégories financières';

  @override
  String categoriesCount(String count) {
    return '$count catégories';
  }

  @override
  String get categoriesDescription => 'Classification de vos transactions d\'argent.';

  @override
  String get category => 'Catégorie';

  @override
  String get changeCategory => 'Changer la catégorie';

  @override
  String get changePayee => 'Changer le bénéficiaire';

  @override
  String get chart => 'Graphique';

  @override
  String get chartNet => 'Solde net';

  @override
  String get chartUpperSpacer => 'GRAPHIQUE ';

  @override
  String get chartViewBar => 'Barres';

  @override
  String get chartViewPie => 'Secteurs';

  @override
  String get chatTruncatedSuffix => '\n(suite...)';

  @override
  String get checkForUpdatesMenuItem => 'Rechercher des mises à jour...';

  @override
  String get checkingOllamaStatus => 'Vérification du statut Ollama...';

  @override
  String get chooseColumns => 'Choisir les colonnes';

  @override
  String get claudeDesktop => 'Accès de Claude Desktop';

  @override
  String get claudeDesktopConnected => 'Connecté. Redémarrez Claude Desktop s\'il est ouvert.';

  @override
  String get claudeDesktopSetupFailed =>
      'Impossible de mettre à jour le fichier de réglages de Claude Desktop ; il n\'a pas été modifié.';

  @override
  String get clearConversation => 'Effacer la conversation';

  @override
  String get clearConversationQuestion => 'Effacer toute la conversation ? Cette action est irréversible.';

  @override
  String get clearedBalance => 'Solde pointé';

  @override
  String get clearFilters => 'Effacer les filtres';

  @override
  String get close => 'Fermer';

  @override
  String get closedLabel => 'Fermé';

  @override
  String get closeFile => 'Fermer le fichier';

  @override
  String get closePosition => 'Clôturer la position';

  @override
  String get collectionAccountAliases => 'Alias de comptes';

  @override
  String get collectionCurrencies => 'Devises';

  @override
  String get collectionLoanPayments => 'Paiements de prêt';

  @override
  String get collectionOnlineAccounts => 'Comptes en ligne';

  @override
  String get collectionRentBuildings => 'Immeubles locatifs';

  @override
  String get collectionRentUnits => 'Logements locatifs';

  @override
  String get collectionSecurities => 'Titres';

  @override
  String get collectionStockSplits => 'Fractionnements d\'actions';

  @override
  String get collectionTransactionExtras => 'Compléments de transactions';

  @override
  String columnFilterName(String name) {
    return 'Filtre de colonne ($name)';
  }

  @override
  String columnIndex(String index) {
    return 'Colonne $index';
  }

  @override
  String get confirm => 'Confirmer';

  @override
  String get connectClaudeDesktop => 'Connecter';

  @override
  String get connectClaudeDesktopDetails =>
      'Ajoute fMoney à Claude Desktop et active l\'accès. Redémarrez ensuite Claude Desktop.';

  @override
  String get content => 'Contenu :';

  @override
  String get contentGoesHere => 'Le contenu apparaît ici';

  @override
  String get continueLabel => 'Continuer';

  @override
  String get copiedToClipboard => 'Copié dans le presse-papiers';

  @override
  String get copyChangesToClipboard => 'Copier la liste des modifications dans le presse-papiers en texte';

  @override
  String get copyConversation => 'Copier toute la conversation en texte brut';

  @override
  String get copyListToClipboard => 'Copier la liste dans le presse-papiers';

  @override
  String get copyToClipboard => 'Copier dans le presse-papiers';

  @override
  String couldNotOpenUrl(String url) {
    return 'Impossible d\'ouvrir $url';
  }

  @override
  String countSelected(String count) {
    return '$count sélectionnés';
  }

  @override
  String countYears(String count) {
    return '$count ans';
  }

  @override
  String get createAlias => 'Créer une règle de nom';

  @override
  String get credit => 'Crédit';

  @override
  String get csvFileEmpty => 'Le fichier CSV est vide.';

  @override
  String get csvHeadersAreMissingOrEmpty => 'Les en-têtes CSV sont manquants ou vides.';

  @override
  String get csvImportCancelled => 'Import CSV annulé.';

  @override
  String get danglingTransfers => 'Transferts orphelins';

  @override
  String danglingTransfersFound(String count) {
    return '$count transferts orphelins ont été trouvés';
  }

  @override
  String get darkMode => 'Mode sombre';

  @override
  String get dataPreviewFirst5Rows => 'Aperçu des données (5 premières lignes) :';

  @override
  String get date => 'Date d\'operation';

  @override
  String get day => 'Jour';

  @override
  String get debit => 'Débit';

  @override
  String get delete => 'Supprimer';

  @override
  String deleteBlockedByReferences(String count) {
    return 'Suppression impossible : encore utilisé par $count enregistrement(s).';
  }

  @override
  String get deleteSelectedItems => 'Supprimer les éléments sélectionnés';

  @override
  String deleteSelectedItemsQuestion(String count, String items) {
    return 'Voulez-vous vraiment supprimer les $count $items sélectionnés ?';
  }

  @override
  String deleteThisItemQuestion(String item) {
    return 'Voulez-vous vraiment supprimer ce $item ?';
  }

  @override
  String get description => 'Libellé';

  @override
  String get descriptionPayee => 'Description/Bénéficiaire';

  @override
  String get details => 'Détails';

  @override
  String get difference => 'Écart';

  @override
  String get discardChanges => 'Ne pas enregistrer';

  @override
  String get distribution => 'Répartition';

  @override
  String get dividend => 'Dividende';

  @override
  String get done => 'Terminé';

  @override
  String get download => 'Télécharger';

  @override
  String get downloadAsCsvZip => 'Télécharger en CSV-ZIP';

  @override
  String get downloadAsSqlite => 'Télécharger en SQLite';

  @override
  String downloadingUpdate(String version) {
    return 'Téléchargement de fMoney $version...';
  }

  @override
  String get dropFilesHere => 'Déposez les fichiers ici';

  @override
  String get duplicate => 'Dupliquer';

  @override
  String get edit => 'Modifier';

  @override
  String editedElapsed(String elapsed) {
    return 'Modifié $elapsed';
  }

  @override
  String get editSelectedItems => 'Modifier les éléments sélectionnés';

  @override
  String elapsedElapsed(String elapsed) {
    return 'Écoulé : $elapsed';
  }

  @override
  String emptyListDueToFilters(String items) {
    return 'Aucun élément de $items ne correspond à ces filtres :';
  }

  @override
  String emptyListMessage(String items) {
    return 'Rien à afficher dans $items';
  }

  @override
  String get emptyStateHintNoMatch => 'Essayez d\'autres mots ou effacez les filtres.';

  @override
  String get emptyStateHintNoSelection => 'Sélectionnez un élément de la liste pour le voir ici.';

  @override
  String get emptyStateHintNoTransactions => 'Importez un fichier bancaire ou saisissez-les.';

  @override
  String get enableBankingApplicationId => 'ID de l\'application';

  @override
  String get enableBankingBankName => 'Nom de la banque, tel qu\'Enable Banking l\'affiche (par exemple Activo Bank)';

  @override
  String get enableBankingChoosePrivateKey => 'Choisir le fichier de clé privée (.pem)';

  @override
  String get enableBankingConnecting => 'Connexion à votre banque...';

  @override
  String get enableBankingCountry => 'Code pays de la banque (par exemple PT)';

  @override
  String get enableBankingDownloading => 'Téléchargement des transactions de votre banque...';

  @override
  String enableBankingError(String error) {
    return 'Enable Banking n\'a pas pu traiter la demande : $error';
  }

  @override
  String get enableBankingNoAccounts =>
      'La banque n\'a donné accès à aucun compte. Liez vos comptes à l\'application dans le panneau de contrôle Enable Banking, puis réessayez.';

  @override
  String get enableBankingNoAuthorizationCode =>
      'Cette adresse ne contient pas de code d\'autorisation. Copiez l\'adresse complète vers laquelle la banque vous a renvoyé.';

  @override
  String get enableBankingNoTransactions =>
      'La banque n\'a renvoyé aucune transaction comptabilisée pour les 90 derniers jours.';

  @override
  String get enableBankingPasteAddress => 'Adresse après l\'approbation';

  @override
  String get enableBankingPasteAddressHelp =>
      'Approuvez l\'accès dans la page de la banque ouverte dans votre navigateur. La banque vous renvoie ensuite vers votre URL de redirection : la page peut ne pas se charger, mais copiez l\'adresse complète depuis la barre d\'adresse et collez-la ici.';

  @override
  String get enableBankingPickAccount => 'Choisissez le compte bancaire à télécharger';

  @override
  String get enableBankingPrivateKeyLoaded => 'Clé privée chargée (choisir à nouveau pour la remplacer)';

  @override
  String get enableBankingRedirectUrl => 'URL de redirection enregistrée pour l\'application';

  @override
  String get enableBankingSettings => 'Connexion Enable Banking';

  @override
  String get enableBankingSettingsHelp =>
      '1. Inscrivez-vous sur [enablebanking.com](https://enablebanking.com/sign-in/) et enregistrez une application **Production**. Conservez le fichier de clé privée (`.pem`) téléchargé.\n2. Ajoutez une URL de redirection à l\'application, par exemple `https://localhost/`.\n3. Activez l\'application en y liant vos propres comptes bancaires.\n4. Remplissez les champs ci-dessous avec les mêmes valeurs.';

  @override
  String get enableBankingSettingsIncomplete =>
      'Remplissez tous les champs et choisissez la clé privée pour vous connecter à votre banque.';

  @override
  String enterValueFor(String name) {
    return 'Saisir $name';
  }

  @override
  String entriesCount(String count) {
    return '$count entrées';
  }

  @override
  String get error => 'Erreur';

  @override
  String errorImportingCsvError(String error) {
    return 'Erreur lors de l\'import CSV : $error';
  }

  @override
  String errorImportingXlsxError(String error) {
    return 'Erreur lors de l\'import XLSX : $error';
  }

  @override
  String get errorInvalidResponseFromOllama => 'Erreur : réponse invalide d\'Ollama';

  @override
  String errorWithReason(String reason) {
    return 'Erreur : $reason';
  }

  @override
  String get event => 'Événement';

  @override
  String get events => 'Événements';

  @override
  String get eventTolerances => 'Tolérances d\'événement';

  @override
  String get expenseLabel => 'Dépense';

  @override
  String get expensePredictions => 'Prévisions de dépenses';

  @override
  String get expenses => 'Dépenses';

  @override
  String get failedToExtractTextFromImage => 'Impossible d\'extraire le texte de l\'image.';

  @override
  String get fieldAccount => 'Compte';

  @override
  String get fieldAccountId => 'ID du compte';

  @override
  String get fieldAccountIdentifier => 'ID du compte';

  @override
  String get fieldAccountIsOpen => 'Compte ouvert';

  @override
  String get fieldActivity => 'Activité';

  @override
  String get fieldActivityAmount => 'Montant de l\'activité';

  @override
  String get fieldActivityProfit => 'Profit de l\'activité';

  @override
  String get fieldAddress => 'Adresse';

  @override
  String get fieldAmount => 'Montant';

  @override
  String get fieldAmountNormalized => 'Montant(USD)';

  @override
  String get fieldBalance => 'Solde';

  @override
  String get fieldBalanceNative => 'SoldeN';

  @override
  String get fieldBalanceNormalized => 'Solde(USD)';

  @override
  String get fieldBegins => 'Début';

  @override
  String get fieldBudget => 'Budget';

  @override
  String get fieldBudgetBalance => 'Solde du budget';

  @override
  String get fieldBudgetBalanceDate => 'Date du solde budgétaire';

  @override
  String get fieldBudgetedDate => 'Date budgétée';

  @override
  String get fieldBuilding => 'Immeuble';

  @override
  String get fieldCategories => 'Catégories';

  @override
  String get fieldCategory => 'Catégorie';

  @override
  String get fieldCategoryForInterest => 'Catégorie des intérêts';

  @override
  String get fieldCategoryForPrincipal => 'Catégorie du capital';

  @override
  String get fieldColor => 'Couleur';

  @override
  String get fieldCommission => 'Commission';

  @override
  String get fieldCultureCode => 'Code de culture';

  @override
  String get fieldCurrency => 'Devise';

  @override
  String get fieldCuspid => 'CUSPID';

  @override
  String get fieldDate => 'Date';

  @override
  String get fieldDateReceived => 'Date de réception';

  @override
  String get fieldDates => 'Dates';

  @override
  String get fieldDenominator => 'Dénominateur';

  @override
  String get fieldDescription => 'Description';

  @override
  String get fieldDividend => 'Dividende';

  @override
  String get fieldDuration => 'Durée';

  @override
  String get fieldEnds => 'Fin';

  @override
  String get fieldEstimatedValue => 'Valeur estimée';

  @override
  String get fieldExpenseInterest => '  Dépense-Intérêts';

  @override
  String get fieldExpenseMaintenance => '  Dépense-Entretien';

  @override
  String get fieldExpenseManagement => '  Dépense-Gestion';

  @override
  String get fieldExpenseRepair => '  Dépense-Réparations';

  @override
  String get fieldExpenses => 'Dépenses';

  @override
  String get fieldExpenseTaxes => '  Dépense-Taxes';

  @override
  String get fieldExpenseTransactionCount => 'D#';

  @override
  String get fieldFees => 'Frais';

  @override
  String get fieldFitid => 'FITID';

  @override
  String get fieldFlags => 'Indicateurs';

  @override
  String get fieldFrequency => 'Fréquence';

  @override
  String get fieldHolding => 'Détention';

  @override
  String get fieldHoldingsValue => 'Valeur des avoirs';

  @override
  String get fieldHoldingValue => 'Valeur détenue';

  @override
  String get fieldIncomeTransactionCount => 'R#';

  @override
  String get fieldInterest => 'Intérêts';

  @override
  String get fieldLandValue => 'Valeur du terrain';

  @override
  String get fieldLastBalance => 'Dernier solde';

  @override
  String get fieldLastPrice => 'Dernier prix';

  @override
  String get fieldLastRatio => 'Dernier taux';

  @override
  String get fieldLastSync => 'Dernière synchro';

  @override
  String get fieldLatestPrice => 'Prix le plus récent';

  @override
  String get fieldLevel => 'Niveau';

  @override
  String get fieldLoad => 'Frais d’entrée';

  @override
  String get fieldMarkUpDown => 'Majoration/minoration';

  @override
  String get fieldMemo => 'Mémo';

  @override
  String get fieldMergeDate => 'Date de fusion';

  @override
  String get fieldName => 'Nom';

  @override
  String get fieldNetValue => 'Valeur nette';

  @override
  String get fieldNote => 'Note';

  @override
  String get fieldNumerator => 'Numérateur';

  @override
  String get fieldOfxAccountId => 'ID de compte OFX';

  @override
  String get fieldOnlineAccount => 'Compte en ligne';

  @override
  String get fieldOpeningBalance => 'Solde d\'ouverture';

  @override
  String get fieldOriginalPayee => 'Bénéficiaire original';

  @override
  String get fieldOwnershipName1 => 'Propriétaire 1';

  @override
  String get fieldOwnershipName2 => 'Propriétaire 2';

  @override
  String get fieldOwnershipPercentage1 => 'Part du propriétaire 1';

  @override
  String get fieldOwnershipPercentage2 => 'Part du propriétaire 2';

  @override
  String get fieldPaidOn => 'Payé le';

  @override
  String get fieldParentId => 'ID du parent';

  @override
  String get fieldPattern => 'Motif';

  @override
  String get fieldPatterns => 'Motifs';

  @override
  String get fieldPayee => 'Bénéficiaire';

  @override
  String get fieldPayeeOrTransfer => 'Bénéficiaire/Virement';

  @override
  String get fieldPayment => 'Paiement';

  @override
  String get fieldPeople => 'Personnes';

  @override
  String get fieldPrice => 'Prix';

  @override
  String get fieldPriceAdjusted => 'Prix A.F.';

  @override
  String get fieldPrincipal => 'Capital';

  @override
  String get fieldProfit => 'Profit';

  @override
  String get fieldPurchasedDate => 'Date d\'achat';

  @override
  String get fieldPurchasedPrice => 'Prix d\'achat';

  @override
  String get fieldRatePercent => 'Taux %';

  @override
  String get fieldRatio => 'Taux';

  @override
  String get fieldReceiverStatus => 'ÉD';

  @override
  String get fieldRecipientAccount => 'Compte du destinataire';

  @override
  String get fieldRecipientMemo => 'Mémo du destinataire';

  @override
  String get fieldReconciledDate => 'Date de rapprochement';

  @override
  String get fieldReconcileWarning => 'Alerte de rapprochement';

  @override
  String get fieldRef => 'Réf';

  @override
  String get fieldReference => 'Référence';

  @override
  String get fieldRentalCategoryForIncome => 'Catégorie des revenus';

  @override
  String get fieldRentalCategoryForInterest => 'Catégorie des intérêts';

  @override
  String get fieldRentalCategoryForMaintenance => 'Catégorie d\'entretien';

  @override
  String get fieldRentalCategoryForManagement => 'Catégorie de gestion';

  @override
  String get fieldRentalCategoryForRepairs => 'Catégorie des réparations';

  @override
  String get fieldRentalCategoryForTaxes => 'Catégorie des taxes';

  @override
  String get fieldRenter => 'Locataire';

  @override
  String get fieldRevenue => 'Revenus';

  @override
  String get fieldSalesTax => 'Taxe de vente';

  @override
  String get fieldSecurity => 'Titre';

  @override
  String get fieldSender => 'Expéditeur';

  @override
  String get fieldSenderMemo => 'Mémo de l\'expéditeur';

  @override
  String get fieldSenderStatus => 'ÉE';

  @override
  String get fieldSentOn => 'Envoyé le';

  @override
  String get fieldSplit => 'Fractionnement';

  @override
  String get fieldStatus => 'Statut';

  @override
  String get fieldStockValue => 'Valeur des actions';

  @override
  String get fieldSum => 'Somme';

  @override
  String get fieldSumRollup => 'Somme~';

  @override
  String get fieldSymbol => 'Symbole';

  @override
  String get fieldSyncGuid => 'GUID de synchro';

  @override
  String get fieldTaxable => 'Imposable';

  @override
  String get fieldTaxableUpper => 'IMPOSABLE';

  @override
  String get fieldTaxDate => 'Date d\'imposition';

  @override
  String get fieldTaxes => 'Taxes';

  @override
  String get fieldTaxRefNum => 'Réf. fiscale';

  @override
  String get fieldTaxYear => 'Année d\'imposition';

  @override
  String get fieldTrades => 'Opérations';

  @override
  String get fieldTradeType => 'Type d\'opération';

  @override
  String get fieldTransaction => 'Transaction';

  @override
  String get fieldTransactionCount => '#T';

  @override
  String get fieldTransactionCountRollup => '#T~';

  @override
  String get fieldTransactions => 'Transactions';

  @override
  String get fieldTransfer => 'Virement';

  @override
  String get fieldTransferSplit => 'Ventilation du virement';

  @override
  String get fieldTroubleshoot => 'Dépannage';

  @override
  String get fieldType => 'Type';

  @override
  String get fieldUnits => 'Unités';

  @override
  String get fieldUnitsAdjusted => 'Unités A.F.';

  @override
  String get fieldUpdated => 'Mis à jour';

  @override
  String get fieldWebSite => 'Site web';

  @override
  String get fieldWithholding => 'Retenue';

  @override
  String fileChangedOnDisk(String fileName) {
    return '$fileName a été modifié par une autre application depuis son ouverture. Utilisez Enregistrer sous pour enregistrer vos modifications dans un nouveau fichier.';
  }

  @override
  String get fileLocationMenuItem => 'Emplacement du fichier...';

  @override
  String get fileLocationNotSupportedOnMobile =>
      'L\'ouverture de l\'emplacement du fichier est prise en charge uniquement sur les plateformes de bureau.';

  @override
  String get fileMenuTooltip => 'Menu fichier';

  @override
  String fileNoLongerExists(String fileName) {
    return '$fileName n\'existe plus. Utilisez Enregistrer sous pour enregistrer vos modifications dans un nouveau fichier.';
  }

  @override
  String get filter => 'filtre';

  @override
  String get findMissingTransfers => 'Trouver les transferts manquants';

  @override
  String get findSimilarPayees => 'Trouver des bénéficiaires similaires';

  @override
  String get finish => 'Terminer';

  @override
  String get fmoney => 'fMoney';

  @override
  String get forAccessingTwelveData => 'pour accéder à https://twelvedata.com';

  @override
  String get forSpacer => ' pour ';

  @override
  String get freeStyle => 'Style libre';

  @override
  String get fromAccount => 'Du compte';

  @override
  String get fromCategory => 'De la catégorie';

  @override
  String get fromPayee => 'Du bénéficiaire';

  @override
  String get fullPromptSentToAi => 'Prompt complet envoyé à l\'IA';

  @override
  String get general => 'Général';

  @override
  String get getLatestPrice => 'Obtenir le dernier prix';

  @override
  String get hideClosedAccounts => 'Masquer les comptes fermés';

  @override
  String importedTransactionsIntoAccount(String count, String account) {
    return 'Importé - $count transactions dans \"$account\"';
  }

  @override
  String importFileHasMultipleAccounts(String fileType, String count) {
    return 'Ce fichier $fileType contient des transactions pour $count comptes. Exportez un fichier par compte et importez-les séparément.';
  }

  @override
  String importFileType(String fileType) {
    return 'Importer $fileType';
  }

  @override
  String get importFromBank => 'Télécharger depuis ma banque';

  @override
  String get importFromBankDescription =>
      'Télécharger les 90 derniers jours de transactions d\'une banque européenne, avec votre propre application Enable Banking gratuite.';

  @override
  String get importFromQfxQifXlsxCsvDescription =>
      'Un relevé ou un export de votre banque. Les formats CSV, Excel, OFX, QFX, QIF et PDF sont reconnus automatiquement.';

  @override
  String get importFromQfxQifXlsxCsvFile => 'Importer un fichier';

  @override
  String get importInvalidNumberEntered => 'Saisissez des nombres valides avant d\'enregistrer.';

  @override
  String importNoMatchingAccountsWithId(String fileType, String id) {
    return 'Importation - Aucun compte \"$fileType\" avec l\'identifiant \"$id\"';
  }

  @override
  String importRowsParsedAndSkipped(String fileType, String imported, String skipped) {
    return 'Import $fileType : $imported entrées analysées et $skipped lignes illisibles ignorées.';
  }

  @override
  String get importTransactions => 'Ajouter des transactions';

  @override
  String get importTransactionToAccount => 'Importer la transaction vers le compte';

  @override
  String importUnableToReadFile(String error) {
    return 'Impossible de lire le fichier : $error';
  }

  @override
  String get importWord => 'Importer';

  @override
  String get includeAssetAccounts => 'Inclure les comptes d\'actifs';

  @override
  String get includeClosedAccountsInFinder => 'Inclure les comptes fermés';

  @override
  String get incomeLabel => 'Revenu';

  @override
  String get incomes => 'Revenus';

  @override
  String get info => 'Infos';

  @override
  String get installAndRestart => 'Installer et redémarrer';

  @override
  String get installAppMenuItem => 'Installer l\'application...';

  @override
  String get installOllamaNow => 'Installer Ollama maintenant';

  @override
  String get interest => 'Intérêt';

  @override
  String get investment => 'Investissement';

  @override
  String get investments => 'Investissements';

  @override
  String get investmentTransaction => 'Achat, vente ou dividende';

  @override
  String get investmentType => 'Type d\'investissement';

  @override
  String get item => 'Élément';

  @override
  String get keepAllTransactionsToTheirCurrentCategories =>
      'Conserver toutes les transactions dans leurs catégories actuelles';

  @override
  String get language => 'Langue';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageFrench => 'Français';

  @override
  String get languagePortuguese => 'Português';

  @override
  String get languageSpanish => 'Español';

  @override
  String get largestTransactions => 'Plus grosses transactions';

  @override
  String get lastReconciled => 'Dernier rapprochement';

  @override
  String get later => 'Plus tard';

  @override
  String get licenses => 'Licences';

  @override
  String get licensesDescription =>
      'fMoney est construit avec des logiciels open-source. Consultez les licences de tous les packages utilisés dans cette application.';

  @override
  String get lifeTimePnl => 'Profits et pertes cumulés';

  @override
  String get list => 'Liste';

  @override
  String get loanPayment => 'Paiement de prêt';

  @override
  String get loss => 'Perte';

  @override
  String get maintenance => 'Entretien';

  @override
  String get management => 'Gestion';

  @override
  String get manualBulkTextInput => 'Coller ou saisir des transactions';

  @override
  String get manualBulkTextInputDescription =>
      'Copiez les dates, descriptions et montants de votre relevé en ligne, puis collez-les.';

  @override
  String get marketPrice => 'Prix du marché';

  @override
  String get matchingTransaction => 'Transactions correspondantes trouvées';

  @override
  String get maxLabel => 'Max : ';

  @override
  String get memo => 'Mémo';

  @override
  String get menuFile => 'Fichier';

  @override
  String get menuView => 'Présentation';

  @override
  String get menuWindow => 'Fenêtre';

  @override
  String get merge => 'Fusionner';

  @override
  String get mergeItems => 'Fusionner les éléments';

  @override
  String mergeTransactionsCount(String count) {
    return 'Fusionner $count transactions';
  }

  @override
  String mergeTransactionsIntoCategory(String from, String to) {
    return 'Utilisez cette option pour fusionner les transactions de \"$from\" dans \"$to\".';
  }

  @override
  String get messageDetails => 'Détails du message';

  @override
  String get minLabel => 'Min : ';

  @override
  String get missingTransfer => 'Transfert manquant';

  @override
  String get month => 'Mois';

  @override
  String get monthlyActual => 'Mensuel réel';

  @override
  String get monthlyBudgeted => 'Mensuel budgété';

  @override
  String get moveCategory => 'Déplacer la catégorie';

  @override
  String moveCategoryAsChild(String from, String to) {
    return 'Utilisez cette option pour déplacer \"$from\" comme sous-catégorie de \"$to\".';
  }

  @override
  String multipleSelectionCount(String count) {
    return 'Sélection multiple.($count)';
  }

  @override
  String get mutationAdded => 'ajouté';

  @override
  String get mutationDeleted => 'supprimé';

  @override
  String get mutationModified => 'modifié';

  @override
  String get navAccounts => 'Comptes';

  @override
  String get navAccountsTooltip => 'Vos comptes bancaires, cartes de crédit, prêts et placements';

  @override
  String get navAliases => 'Règles de noms';

  @override
  String get navAliasesTooltip => 'Des règles qui transforment le texte de la banque en nom de bénéficiaire';

  @override
  String get navAssistant => 'Assistant';

  @override
  String get navAssistantTooltip => 'Vérifie votre comptabilité et propose des corrections';

  @override
  String get navCashflow => 'Flux';

  @override
  String get navCashflowTooltip => 'D\'où vient votre argent et où il va';

  @override
  String get navCategories => 'Catégories';

  @override
  String get navCategoriesTooltip => 'Des groupes comme Épicerie ou Salaire qui classent votre argent';

  @override
  String get navEvents => 'Événements';

  @override
  String get navEventsTooltip => 'Vos événements de vie';

  @override
  String get navInvestments => 'Investissements';

  @override
  String get navInvestmentsTooltip => 'Achats, ventes et dividendes';

  @override
  String get navPayees => 'Bénéficiaires';

  @override
  String get navPayeesTooltip => 'Les personnes et entreprises que vous payez ou qui vous paient';

  @override
  String get navRentals => 'Locations';

  @override
  String get navRentalsDetails =>
      'Afficher la vue Locations, pour suivre les revenus et les dépenses des biens que vous louez.';

  @override
  String get navRentalsTooltip => 'Revenus et dépenses de vos propriétés locatives';

  @override
  String get navStocks => 'Actions';

  @override
  String get navStocksTooltip => 'Vos actions et fonds, avec leurs cours';

  @override
  String get navTransactions => 'Transactions';

  @override
  String get navTransactionsTooltip => 'Toutes les transactions de tous vos comptes';

  @override
  String get navTransfers => 'Transferts';

  @override
  String get navTransfersTooltip => 'L\'argent déplacé entre vos propres comptes';

  @override
  String get networth => 'Patrimoine';

  @override
  String get never => 'Jamais';

  @override
  String get newBankAccount => 'Nouveau compte bancaire';

  @override
  String get newFile => 'Nouveau fichier...';

  @override
  String newItemLabel(String item) {
    return 'Nouveau $item';
  }

  @override
  String get newMenuItem => 'Nouveau';

  @override
  String get noAccounts => 'Aucun compte';

  @override
  String get noAccountSelected => 'Aucun compte sélectionné';

  @override
  String get noBudgetIncomeCategoryFound => 'Aucune catégorie de revenu budgété trouvée';

  @override
  String get noDataRowsToPreview => 'Aucune ligne de données à prévisualiser.';

  @override
  String get noDataToDisplay => 'Aucune donnée à afficher';

  @override
  String get noDateRangeYet => 'Pas encore de plage de dates';

  @override
  String noFieldsFoundForItem(String item) {
    return 'Aucun champ trouvé pour $item';
  }

  @override
  String get noImageFoundInClipboard => 'Aucune image dans le presse-papiers.';

  @override
  String get noItems => 'Aucun élément';

  @override
  String get noItemSelected => 'Aucun élément sélectionné';

  @override
  String get noItemsToDelete => 'Aucun élément à supprimer';

  @override
  String noItemsWereTitle(String title) {
    return 'Aucun élément n\'a été $title';
  }

  @override
  String get noMatchingAliases => 'Aucune règle de nom ne correspond aux transactions sélectionnées';

  @override
  String get noMatchingTransactions => 'Aucune transaction correspondante';

  @override
  String get noneLabel => 'Aucun';

  @override
  String noneWithTitle(String title) {
    return 'Aucun $title';
  }

  @override
  String get noPicker => 'aucun sélecteur';

  @override
  String get noRelatedTransactions => 'Aucune transaction associée';

  @override
  String get noRowsFoundWith3OrMoreColumns => 'Aucune ligne avec 3 colonnes ou plus.';

  @override
  String get noSecuritySelected => 'Aucun titre sélectionné';

  @override
  String get noSheetXmlFoundInXlsxFile => 'Aucun XML de feuille trouvé dans le fichier XLSX.';

  @override
  String get noSimilarPayeesFound => 'Aucun bénéficiaire similaire trouvé';

  @override
  String get noStockSelected => 'Aucune action sélectionnée';

  @override
  String get notFound => '- introuvable -';

  @override
  String get nothingToImport => 'Rien à importer';

  @override
  String get noTransactions => 'Aucune transaction';

  @override
  String get noValidEntriesFoundInCsvToImport => 'Aucune entrée valide trouvée dans le CSV à importer.';

  @override
  String get noValidEntriesFoundInXlsxToImport => 'Aucune entrée valide trouvée dans le XLSX à importer.';

  @override
  String get ocr => 'OCR';

  @override
  String get ollamaAiAssistant => 'Assistant IA Ollama';

  @override
  String get ollamaIsRequiredToUseTheAiAssistantClickBelowToInstallIt =>
      'Ollama est requis pour utiliser l\'assistant IA. Cliquez ci-dessous pour l\'installer.';

  @override
  String get openFile => 'Ouvrir un fichier...';

  @override
  String get openMenuItem => 'Ouvrir...';

  @override
  String get optional => 'optionnel';

  @override
  String get orChangeToCategory => 'ou changer vers la catégorie';

  @override
  String get packageNameLabel => 'Nom du package :';

  @override
  String get payee => 'Bénéficiaire';

  @override
  String get payeeAliasesDescription => 'Règles qui transforment le texte de la banque en nom de bénéficiaire.';

  @override
  String get payeeMatch => 'Correspondance bénéficiaire';

  @override
  String get payees => 'Bénéficiaires';

  @override
  String payeesSimilarTo(String payee) {
    return 'Bénéficiaires similaires à \"$payee\"';
  }

  @override
  String get pendingChanges => 'Modifications non enregistrées';

  @override
  String get pickAccountToImportTo => 'Choisir un compte pour importer';

  @override
  String pickDifferentCategoryThan(String category) {
    return 'Choisissez une catégorie différente de \"$category\".';
  }

  @override
  String get platformAndroid => 'Android';

  @override
  String get platformDesktop64bitSoftware => 'Logiciel bureau 64 bits.';

  @override
  String get platformDesktopIntelSiliconSoftware => 'Logiciel bureau Intel et Silicon.';

  @override
  String get platformDesktopSoftware => 'Logiciel bureau.';

  @override
  String get platformIos => 'iOS';

  @override
  String get platformLinux => 'Linux';

  @override
  String get platformMacos => 'macOS';

  @override
  String get platformMobileComingSoon =>
      'Bientôt disponible. Les développeurs peuvent la compiler à partir du code source sur GitHub.';

  @override
  String get platformRunOnAnyOsWithMostBrowsers => 'Fonctionne sur tout OS avec la plupart des navigateurs.';

  @override
  String get platformWebBrowser => 'Navigateur Web';

  @override
  String get platformWindows => 'Windows';

  @override
  String get pleaseMapAllFieldsDateDescriptionAmount => 'Veuillez mapper tous les champs (Date, Description, Montant).';

  @override
  String get pleaseSelectDifferentAccounts => 'Veuillez sélectionner des comptes différents';

  @override
  String get pnl => 'Profits et pertes';

  @override
  String get policy => 'Politique';

  @override
  String get possibleTransferMatches => 'Correspondances possibles de transferts';

  @override
  String get preview => 'Aperçu';

  @override
  String get price => 'Prix';

  @override
  String get privacyPolicy => 'Politique de confidentialité';

  @override
  String get privacyPolicyMarkdown =>
      '# Politique de confidentialité de l\'application fMoney\n\n## 1. Aucune information collectée :\nfMoney ne collecte aucune information personnelle de ses utilisateurs. Nous ne demandons pas aux utilisateurs de fournir des données personnelles telles que le nom, l\'adresse e-mail ou toute autre information d\'identification.\n\n## 2. Utilisation des informations :\nPuisque nous ne collectons aucune information personnelle, nous n\'utilisons ni ne partageons aucune information sur nos utilisateurs.\n\n## 3. Aucune donnée enregistrée :\nfMoney n\'enregistre aucune donnée de ses utilisateurs.\n\n## 4. Nous contacter :\nSi vous avez des questions ou des suggestions concernant notre politique de confidentialité, n\'hésitez pas à nous contacter à questions@vteam.com.\n\n_________________\n\n\nEn utilisant fMoney, vous signifiez votre acceptation de cette politique de confidentialité. Si vous n\'acceptez pas cette politique, veuillez ne pas utiliser notre application. Votre utilisation continue de l\'application après la publication des modifications de cette politique sera considérée comme votre acceptation de ces modifications.\n';

  @override
  String get profit => 'Profit';

  @override
  String get propertiesToRentDescription => 'Propriétés à louer.';

  @override
  String get quantity => 'Quantité';

  @override
  String questionsQuestioncountTokensTokencount(String questionCount, String tokenCount) {
    return 'Questions : $questionCount | Tokens : $tokenCount';
  }

  @override
  String get range => 'Plage';

  @override
  String get readLess => 'Lire moins';

  @override
  String get readMore => 'Lire plus';

  @override
  String get rebalanceMenuItem => 'Recalculer les soldes';

  @override
  String get receiver => 'Destinataire';

  @override
  String get reconcileAllMatches =>
      'Tout correspond au solde jusqu\'à la date du relevé : pointez tout, puis terminez.';

  @override
  String get reconcileAllToDate => 'Tout à ce jour';

  @override
  String get reconcileClearAll => 'Tout pointer';

  @override
  String get reconciledBalance => 'Solde rapproché';

  @override
  String get reconciledStatusLocked => 'Le statut d\'une transaction rapprochée ne peut pas être modifié.';

  @override
  String reconciledTransactionsCount(String count) {
    return '$count transactions rapprochées';
  }

  @override
  String get reconcileFinishAndNext => 'Terminer et suivant';

  @override
  String get reconcileInstructions => 'Passez chaque transaction du relevé à C jusqu\'à ce que l\'écart soit nul.';

  @override
  String get reconcileNextStatement => 'Relevé suivant';

  @override
  String get reconcileUndoClearAll => 'Annuler le pointage';

  @override
  String get reconcileWithStatement => 'Rapprocher avec un relevé';

  @override
  String get recordATransferBetweenTwoAccounts => 'Convertir en transfert';

  @override
  String get recordTransfer => 'Virer de l\'argent entre comptes';

  @override
  String get recurring => 'Récurrent';

  @override
  String get refreshList => 'Rafraîchir la liste';

  @override
  String get refreshPrice => 'Rafraîchir le cours';

  @override
  String get rental => 'Location';

  @override
  String get rentalPropertyNotFound => 'Propriété locative introuvable';

  @override
  String get rentals => 'Locations';

  @override
  String get renters => 'Locataires';

  @override
  String get repairs => 'Réparations';

  @override
  String get requestWasCancelled => 'La requête a été annulée.';

  @override
  String rowIndex(String index) {
    return 'Ligne $index';
  }

  @override
  String get runOllama => 'Exécuter Ollama';

  @override
  String get sankey => 'Flux d\'argent';

  @override
  String get sankeyAllCategories => 'Toutes les catégories';

  @override
  String get sankeyAveragePerMonth => 'Par mois';

  @override
  String get sankeyAveragePerYear => 'Par année';

  @override
  String get sankeyBankAndCash => 'Banque et espèces';

  @override
  String get sankeyChangeVsPrevious => 'vs période précédente';

  @override
  String sankeyCoverage(String percent) {
    return '$percent des montants sont catégorisés';
  }

  @override
  String get sankeyDebtPaydown => 'Remboursement de dettes';

  @override
  String get sankeyEarnedIncome => 'Revenus gagnés';

  @override
  String get sankeyHint =>
      'Cliquez sur une catégorie pour voir ses sous-catégories, double-cliquez pour voir ses transactions';

  @override
  String get sankeyInvestmentIncome => 'Revenus de placement';

  @override
  String get sankeyMoneyIn => 'Entrées';

  @override
  String get sankeyMoneyOut => 'Sorties';

  @override
  String sankeyOfIncome(String percent) {
    return '$percent des revenus';
  }

  @override
  String sankeyOther(String count) {
    return 'Autres ($count)';
  }

  @override
  String get sankeyOverspent => 'Dépassement';

  @override
  String get sankeySaved => 'Épargné';

  @override
  String get sankeyShare => 'Part';

  @override
  String get sankeyUncategorized => 'Non catégorisé';

  @override
  String get sankeyUntrackedTransfers => 'Transferts non suivis';

  @override
  String get save => 'Enregistrer';

  @override
  String get saveAs => 'Enregistrer sous...';

  @override
  String get saveAsCsvZip => 'Enregistrer sous CSV-ZIP...';

  @override
  String get saveAsSqlite => 'Enregistrer sous SQLite...';

  @override
  String get savingFile => 'Enregistrement…';

  @override
  String get savingLabel => 'Épargne';

  @override
  String get searchForPayee => 'Rechercher un bénéficiaire';

  @override
  String securitySymbolInvalid(String symbol) {
    return 'Le titre \"$symbol\" n\'est pas valide';
  }

  @override
  String selectAllCount(String count) {
    return 'Tout sélectionner $count';
  }

  @override
  String get selectARentalPropertyToSeeItsPL => 'Sélectionnez une propriété locative pour voir ses profits et pertes';

  @override
  String get selectCategory => 'Sélectionner une catégorie';

  @override
  String get selectColumn => 'Sélectionner une colonne';

  @override
  String get selectDate => 'Choisir une date';

  @override
  String get selectHeaderRow => 'Sélectionner la ligne d\'en-tête';

  @override
  String get selectTheRowThatContainsTheColumnHeadersAutomaticallySelectedBasedOnContent =>
      'Sélectionnez la ligne qui contient les en-têtes de colonnes (sélection automatique selon le contenu) :';

  @override
  String get selectValidAccounts => 'Sélectionnez des comptes valides.';

  @override
  String get send => 'Envoyer';

  @override
  String get sender => 'Expéditeur';

  @override
  String get setApiKey => 'Définir la clé API';

  @override
  String get settings => 'Paramètres';

  @override
  String get settingsMenuItem => 'Paramètres...';

  @override
  String get setUpClaudeDesktop => 'Configurer Claude Desktop';

  @override
  String get shares => 'Actions';

  @override
  String get shortcutZoomDecrease => 'Commande/Ctrl -';

  @override
  String get shortcutZoomIncrease => 'Commande/Ctrl +';

  @override
  String get shortcutZoomReset => 'Commande/Ctrl 0';

  @override
  String get showEveryPattern => 'Afficher tous les motifs';

  @override
  String showingFirstMaxrowsOfRowcountEligibleRows(String maxRows, String rowCount) {
    return 'Affichage des $maxRows premières lignes sur $rowCount lignes éligibles';
  }

  @override
  String showingRowcountEligibleRowsExcludedRowsWith3Columns(String rowCount) {
    return 'Affichage de $rowCount lignes éligibles (lignes < 3 colonnes exclues)';
  }

  @override
  String get showList => 'Afficher la liste';

  @override
  String get showOneRowPerPayee => 'Afficher une ligne par bénéficiaire';

  @override
  String get showPayeeTransactions => 'Afficher les transactions de ce bénéficiaire';

  @override
  String get sidePanelExpandCollapseTooltip => 'Développer/réduire le panneau';

  @override
  String get skippingDuplicate => ' Doublon ignoré ';

  @override
  String get smallScreenContentGoesHere => 'Le contenu pour petit écran apparaît ici';

  @override
  String get split => 'Répartition';

  @override
  String splitRatio(String numerator, String denominator) {
    return '$numerator pour $denominator';
  }

  @override
  String get splits => 'Scissions';

  @override
  String get start => 'Commencer';

  @override
  String get statementDate => 'Date du relevé';

  @override
  String get stock => 'Action';

  @override
  String get stocks => 'Actions';

  @override
  String get stocksTrackingDescription => 'Suivi des actions.';

  @override
  String get stop => 'Arrêter';

  @override
  String get success => 'Succès';

  @override
  String get suggestion => 'Suggestion';

  @override
  String get switchView => 'Changer de vue';

  @override
  String get symbol => 'Symbole';

  @override
  String get taxes => 'Taxes';

  @override
  String get themeColor => 'Couleur du thème';

  @override
  String get themeColorBlue => 'Bleu';

  @override
  String get themeColorGreen => 'Vert';

  @override
  String get themeColorOrange => 'Orange';

  @override
  String get themeColorPink => 'Rose';

  @override
  String get themeColorPurple => 'Violet';

  @override
  String get themeColorTeal => 'Sarcelle';

  @override
  String get themeColorYellow => 'Jaune';

  @override
  String get thinking => 'Réflexion...';

  @override
  String get timeline => 'Chronologie';

  @override
  String timestampTimestamp(String timestamp) {
    return 'Horodatage : $timestamp';
  }

  @override
  String get toAccount => 'Vers le compte';

  @override
  String get toCategory => 'Vers la catégorie';

  @override
  String get toggleBrightness => 'Basculer la luminosité';

  @override
  String get toPayee => 'Vers le bénéficiaire';

  @override
  String get total => 'Total';

  @override
  String get totalTransactionAmount => 'Montant total de la transaction';

  @override
  String get trackYourStockPortfolioDescription => 'Suivez votre portefeuille d\'actions.';

  @override
  String get transaction => 'Opération';

  @override
  String get transactions => 'Transactions';

  @override
  String transactionsAddedCount(String count) {
    return '$count transactions ajoutées';
  }

  @override
  String transactionsAveraging(String count) {
    return '$count transactions en moyenne';
  }

  @override
  String get transactionsDescription => 'Détaille les actions de vos comptes.';

  @override
  String transactionsFoundInFileToImport(String count, String fileType, String account) {
    return '$count transactions trouvées dans le fichier $fileType, à importer dans \"$account\"';
  }

  @override
  String get transactionSplit => 'Répartition de transaction';

  @override
  String transactionsUpdatedCount(String count) {
    return '$count transactions mises à jour';
  }

  @override
  String get transfer => 'Transfert';

  @override
  String get transfers => 'Transferts';

  @override
  String get transfersBetweenAccountsDescription => 'Transferts entre comptes.';

  @override
  String transferScanSummary(String candidates, String accounts) {
    return '$candidates transferts possibles trouvés dans $accounts transactions';
  }

  @override
  String get trend => 'Tendance';

  @override
  String unableToOpenFile(String fileName) {
    return 'Impossible d\'ouvrir $fileName';
  }

  @override
  String get units => 'Unités';

  @override
  String get unknown => 'Inconnu';

  @override
  String get unsavedChanges => 'Modifications non enregistrées';

  @override
  String unsavedChangesDownloadMessage(String count) {
    return 'Vous avez $count modifications non enregistrées. Télécharger une copie du fichier qui les contient avant de continuer ?';
  }

  @override
  String unsavedChangesMessage(String count) {
    return 'Vous avez $count modifications non enregistrées. Les enregistrer avant de continuer ?';
  }

  @override
  String unselectAllCount(String count) {
    return 'Tout désélectionner $count';
  }

  @override
  String unsupportedFileType(String fileType) {
    return 'Type de fichier non pris en charge : $fileType';
  }

  @override
  String unsupportedImportFile(String fileName) {
    return 'fMoney ne peut pas importer « $fileName ». Utilisez un fichier CSV, Excel, OFX, QFX, QIF ou PDF.';
  }

  @override
  String updateAvailableMessage(String version, String currentVersion) {
    return 'fMoney $version est disponible (version actuelle : $currentVersion).';
  }

  @override
  String get updateCannotInstallHere =>
      'Cette copie de fMoney ne peut pas se remplacer là où elle est installée. Téléchargez la nouvelle version et remplacez celle-ci.';

  @override
  String get updateCheckFailed =>
      'Impossible de rechercher des mises à jour. Vérifiez votre connexion Internet et réessayez.';

  @override
  String updateFailed(String error) {
    return 'Impossible d\'installer la mise à jour : $error';
  }

  @override
  String get useDemoData => 'Utiliser des données de démonstration';

  @override
  String get value => 'Valeur';

  @override
  String get versionInformation => 'Informations de version';

  @override
  String get versionLabel => 'Version de l\'application :';

  @override
  String get viewClosedAccounts => 'Voir les comptes fermés';

  @override
  String get viewLicenses => 'Voir les licences';

  @override
  String get viewMessageDetails => 'Voir les détails du message';

  @override
  String get viewPromptDetails => 'Voir les détails du prompt';

  @override
  String get warning => 'Avertissement';

  @override
  String get welcomeTagline => 'Votre argent, privé et sur votre appareil.';

  @override
  String get welcomeToFmoney => 'Bienvenue sur fMoney';

  @override
  String get welcomeToYourAiAccountant => 'Bienvenue dans votre comptable IA';

  @override
  String get whoIsGettingYourMoney => 'Qui reçoit votre argent.';

  @override
  String get xlsxFileContainsNoDataRows => 'Le fichier XLSX ne contient aucune ligne de données.';

  @override
  String get xlsxFileContainsNoValidData => 'Le fichier XLSX ne contient aucune donnée valide.';

  @override
  String get xlsxImportCancelled => 'Import XLSX annulé.';

  @override
  String get year => 'Année';

  @override
  String get yearsUnit => 'ans';

  @override
  String get yearUnit => 'an';

  @override
  String get zoom => 'Zoom';

  @override
  String get zoomActualSize => 'Taille réelle';

  @override
  String get zoomIn => 'Zoom avant';

  @override
  String get zoomOut => 'Zoom arrière';
}
