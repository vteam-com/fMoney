// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get about => 'Sobre';

  @override
  String get aboutMenuItem => 'Sobre...';

  @override
  String get account => 'Conta';

  @override
  String get accountNames => 'Nomes das contas';

  @override
  String get accounts => 'Contas';

  @override
  String get accountsDescription => 'Seus ativos principais.';

  @override
  String get activeLabel => 'Ativo';

  @override
  String get actualPerMonth => 'Real/M';

  @override
  String get actualPerYear => 'Real/A';

  @override
  String get add => 'Adicionar';

  @override
  String get addInvestment => 'Adicionar investimento';

  @override
  String get addInvestmentTransaction => 'Adicionar transação de investimento';

  @override
  String get addNewAccount => 'Adicionar nova conta';

  @override
  String get addNewAlias => 'Adicionar regra de nome';

  @override
  String get addNewCategory => 'Adicionar nova categoria';

  @override
  String get addNewEvent => 'Adicionar novo evento';

  @override
  String get addNewTransactions => 'Adicionar transações';

  @override
  String get addTransactionBetweenTwoAccounts => 'Uma transferência de uma de suas contas para outra.';

  @override
  String get addTransactionsMenuItem => 'Adicionar transações...';

  @override
  String aiChangeAddAccount(String name) {
    return 'Adicionar a conta \"$name\":';
  }

  @override
  String aiChangeAddEvent(String name) {
    return 'Adicionar o evento \"$name\":';
  }

  @override
  String aiChangeCreateAlias(String pattern, String payee, String count) {
    return 'Criar a regra de nome \"$pattern\" para o beneficiário \"$payee\". As transações são renomeadas ($count):';
  }

  @override
  String get aiChangeLinkTransfer => 'Vincule estas duas transações como uma transferência:';

  @override
  String aiChangeMakeTransfer(String account, String count) {
    return 'Transformar estas transações ($count) em transferências para \"$account\":';
  }

  @override
  String aiChangeMergePayees(String payee, String count) {
    return 'Mesclar estes beneficiários em \"$payee\" ($count transações movidas):';
  }

  @override
  String aiChangeSetCategory(String category, String count) {
    return 'Definir a categoria como \"$category\" nestas transações ($count):';
  }

  @override
  String aiChangeUpdateEvent(String name) {
    return 'Alterar o evento \"$name\":';
  }

  @override
  String get aiConfirmChangePendingNote =>
      'Nada foi salvo: a alteração permanece pendente até você salvar, e você ainda pode descartá-la.';

  @override
  String get aiConfirmChangeTitle => 'Aplicar a alteração da IA?';

  @override
  String aiListCaption(String label) {
    return 'IA: $label';
  }

  @override
  String get aiNoMatchingAccountFound =>
      'Nenhuma conta correspondente foi encontrada. Selecione uma conta para continuar.';

  @override
  String get aiNoOpenAccountsAvailableForImport => 'Nenhuma conta aberta está disponível para importação.';

  @override
  String get aiPdfNotBankStatement => 'Nenhuma transação de extrato bancário foi detectada neste PDF.';

  @override
  String get aiReadingPdfStatement => 'Lendo extrato em PDF...';

  @override
  String aiShowFoundTransactions(String count) {
    return 'Mostrar as $count transações encontradas';
  }

  @override
  String get aiStatementAccountFoundLabel => 'Conta encontrada';

  @override
  String get aiStatementAccountNotFoundSelectDestinationAccount =>
      'não foi encontrada em suas contas. Por favor, selecione a conta de destino.';

  @override
  String get aiStatementBalance => 'Saldo do extrato';

  @override
  String get aiUnableToReadPdf => 'Não foi possível ler este arquivo PDF.';

  @override
  String get alias => 'Regra de nome';

  @override
  String get aliases => 'Regras de apelidos';

  @override
  String get aliasPatternAnyCharacter => 'Qualquer caractere';

  @override
  String get aliasPatternAnyText => 'Qualquer texto';

  @override
  String get aliasPatternAnyTextOrNothing => 'Qualquer texto, ou nada';

  @override
  String aliasPatternAtLeast(String item, String min) {
    return '$item, $min ou mais vezes';
  }

  @override
  String aliasPatternBetween(String item, String min, String max) {
    return '$item, de $min a $max vezes';
  }

  @override
  String aliasPatternCharacterSet(String set) {
    return 'Um dos caracteres \"$set';
  }

  @override
  String aliasPatternChoice(String number) {
    return 'Escolha $number';
  }

  @override
  String aliasPatternChoices(String count) {
    return 'Um destes $count escolhas';
  }

  @override
  String get aliasPatternDigit => 'Um dígito';

  @override
  String get aliasPatternEnd => 'O fim do texto';

  @override
  String aliasPatternExactly(String item, String min) {
    return '$item, $min vezes';
  }

  @override
  String aliasPatternExactText(String text) {
    return 'Corresponde a um texto bancário ou nome de beneficiário igual a \"$text\", ignorando maiúsculas e minúsculas';
  }

  @override
  String get aliasPatternGroup => 'Este grupo';

  @override
  String get aliasPatternIgnoreCase => 'Maiúsculas e minúsculas são tratadas da mesma forma';

  @override
  String get aliasPatternInvalid => 'Isto não é uma expressão regular válida';

  @override
  String get aliasPatternMatchCase => 'Maiúsculas e minúsculas devem corresponder';

  @override
  String aliasPatternNoBetter(String count) {
    return 'Nenhum padrão melhor encontrado. Este corresponde a $count transações.';
  }

  @override
  String aliasPatternNotCharacterSet(String set) {
    return 'Um caractere diferente de \"$set';
  }

  @override
  String get aliasPatternNumber => 'Um número (um ou mais dígitos)';

  @override
  String aliasPatternOneOrMore(String item) {
    return '$item, uma ou mais vezes';
  }

  @override
  String get aliasPatternOptimize => 'Otimizar';

  @override
  String aliasPatternOptional(String item) {
    return '$item, opcional';
  }

  @override
  String aliasPatternOther(String part) {
    return 'O padrão “$part”';
  }

  @override
  String get aliasPatternSpace => 'Um espaço';

  @override
  String get aliasPatternStart => 'O início do texto';

  @override
  String aliasPatternSuggested(String count, String current) {
    return 'Padrão sugerido, corresponde a $count transações (agora $current):';
  }

  @override
  String aliasPatternText(String text) {
    return 'O texto “$text”';
  }

  @override
  String get aliasPatternUseSuggestion => 'Usar';

  @override
  String get aliasPatternWholeText => 'Deve corresponder ao texto completo do banco ou nome do beneficiário';

  @override
  String get aliasPatternWordCharacter => 'Uma letra, dígito ou sublinhado';

  @override
  String aliasPatternZeroOrMore(String item) {
    return '$item, qualquer número de vezes, ou nenhum';
  }

  @override
  String get allLabel => 'Tudo';

  @override
  String get allowClaudeDesktop => 'Permitir que o Claude Desktop use o fMoney';

  @override
  String get allowClaudeDesktopDetails =>
      'Enquanto o fMoney estiver aberto, o Claude Desktop pode consultar suas contas, transações e eventos, e propor alterações que você confirma no fMoney. O que ele lê é enviado à Anthropic pela sua conta Claude.';

  @override
  String get allTime => 'Todo o período';

  @override
  String get allYourMajorLifeEventsDescription => 'Todos os seus eventos de vida importantes';

  @override
  String get amount => 'Valor';

  @override
  String get amountIsMatching => 'O valor corresponde';

  @override
  String get amountIsOffBy => 'O valor difere em';

  @override
  String get amountPerUnit => 'Valor por unidade';

  @override
  String get analyzeSpending => 'Analisar gastos';

  @override
  String get appCopyright => '© 2024 fMoney Team. Todos os direitos reservados.';

  @override
  String get appDescription => 'Aplicativo de Gerenciamento Financeiro Pessoal gratuito e de código aberto';

  @override
  String get appearance => 'Aparência';

  @override
  String get append => 'Anexar';

  @override
  String appIsUpToDate(String version) {
    return 'O fMoney está atualizado (versão $version).';
  }

  @override
  String get appLongDescription =>
      'Uma solução abrangente de gerenciamento de dinheiro para rastrear despesas, gerenciar orçamentos e monitorar investimentos.';

  @override
  String get apply => 'Aplicar';

  @override
  String get applyAliasToTransactions => 'Aplicar a regra às transações existentes';

  @override
  String get appName => 'fMoney';

  @override
  String get approveCategory => 'Aprovar categoria';

  @override
  String get appTitle => 'fMoney da VTeam';

  @override
  String get assets => 'Ativos';

  @override
  String get assistantApplyCategory => 'Aplicar categoria';

  @override
  String assistantApplyCategoryQuestion(String count) {
    return 'Dê a estas $count transações a categoria abaixo. Escolha outra se a sugestão estiver incorreta. As alterações permanecem pendentes até que você salve.';
  }

  @override
  String assistantApplyFixQuestion(String fix, String count) {
    return '$fix: $count itens serão alterados. As alterações permanecem pendentes até que você salve.';
  }

  @override
  String assistantAssetsAndLoansTab(String count) {
    return 'Ativos e empréstimos ($count)';
  }

  @override
  String get assistantAttachOne => 'Anexar';

  @override
  String get assistantAttachToParent => 'Anexar ao pai';

  @override
  String get assistantCardBalanceTransferExplanation =>
      'Este cartão ainda deve um saldo após sua última transação, e o primeiro pagamento do cartão que o substituiu paga as próprias compras mais exatamente este saldo: o saldo passou para o novo cartão, mas nenhuma transferência o registra. Registrar a transferência quita o cartão antigo e completa o primeiro extrato do novo.';

  @override
  String get assistantCardBalanceTransferSummary => 'Saldo deixado num cartão substituído';

  @override
  String get assistantCardPaymentExplanation =>
      'Cada um destes pagamentos é igual ao saldo deste cartão pouco antes, como faz um pagamento automático da fatura, mas foi registrado como uma transação comum. O cartão nunca o mostra como pago, então seu saldo não para de crescer. Registrados como transferências para o cartão, cada fatura volta a ser quitada.';

  @override
  String get assistantCardPaymentSummary => 'Pagamentos de cartão registrados como transações comuns';

  @override
  String assistantCategoriesTab(String count) {
    return 'Categorias ($count)';
  }

  @override
  String assistantCategoryTransactionCount(String count) {
    return '$count transações';
  }

  @override
  String get assistantChangeTransferAccountOne => 'Alterar conta';

  @override
  String get assistantChangeTransferAccounts => 'Alterar para a conta certa';

  @override
  String get assistantChatDesktopOnlyMessage =>
      'Faça perguntas sobre suas finanças a uma IA que roda no seu próprio computador, assim seus dados nunca saem dele. O chat está disponível no aplicativo fMoney para desktop no macOS e Windows.';

  @override
  String get assistantChatDesktopOnlyTitle => 'Converse com uma IA no seu computador';

  @override
  String get assistantChatTab => 'Chat';

  @override
  String get assistantDanglingTransferExplanation =>
      'Cada ponto aponta para uma transferência que não existe mais, ou que aponta para outro lugar, então as duas contas não coincidem. Torná-las transações normais mantém seus valores; você pode, em seguida, categorizá-las ou vinculá-las novamente.';

  @override
  String get assistantDanglingTransferSummary => 'Transferências sem sua outra metade';

  @override
  String get assistantDeleteCopies => 'Excluir as cópias';

  @override
  String get assistantDismiss => 'Dismiss';

  @override
  String get assistantDuplicateImportExplanation =>
      'Cada uma destas transações tem o mesmo identificador bancário e o mesmo valor que outra importada alguns dias antes na mesma conta: o mesmo download foi importado duas vezes. As cópias desequilibram o saldo, e os extratos deixam de bater com os pagamentos. Excluir as cópias mantém os originais.';

  @override
  String get assistantDuplicateImportSummary => 'Transações importadas duas vezes';

  @override
  String get assistantGapNotPaidOff => 'Saldo do cartão não quitado';

  @override
  String get assistantGapNoTransactions => 'Nenhuma transação baixada';

  @override
  String get assistantGapNotReconciled => 'Não conciliado';

  @override
  String assistantGapPeriod(String from, String to) {
    return 'De $from a $to';
  }

  @override
  String assistantGapStatements(String count) {
    return 'Extratos em falta: $count';
  }

  @override
  String assistantGapUnpaidStatements(String count) {
    return 'Faturas não quitadas: $count';
  }

  @override
  String assistantInstallOnPlatform(String platform) {
    return 'Instalar no $platform';
  }

  @override
  String get assistantLinkAsTransfers => 'Linkar tudo como transferências';

  @override
  String assistantLinkAsTransfersQuestion(String count) {
    return 'Linkar estes $count pares como transferências? As alterações ficam pendentes até você salvar.';
  }

  @override
  String get assistantLinkPair => 'Linkar';

  @override
  String get assistantMakeRegular => 'Fazer transações regulares';

  @override
  String get assistantMakeRegularOne => 'Tornar regular';

  @override
  String assistantMisdirectedTransferExplanation(String from, String payee, String to) {
    return 'A fatura de um cartão é paga uma vez, mas em cada um destes dias $from recebeu dois pagamentos $payee e $to, normalmente pago no mesmo dia, nenhum. O pagamento que corresponde às despesas de $from fica. O outro não corresponde a nenhuma, então muito provavelmente pagou $to: altere a conta dele e os dois saldos ficam corretos.';
  }

  @override
  String assistantMisdirectedTransferKept(String amount) {
    return '$amount corresponde às despesas dele: fica';
  }

  @override
  String assistantMisdirectedTransferMoved(String amount, String account) {
    return '$amount não corresponde a nenhuma despesa dele: pertence a $account';
  }

  @override
  String get assistantMisdirectedTransferSummary => 'Cartão pago duas vezes no mesmo dia';

  @override
  String assistantMisdirectedTransferTwoPayments(String account) {
    return 'Dois pagamentos para $account';
  }

  @override
  String assistantMoreRows(String count) {
    return 'E mais $count';
  }

  @override
  String get assistantMoveOne => 'Converter em transferência…';

  @override
  String get assistantMoveOneQuestion =>
      'Converter esta transação em uma transferência para esta conta. As alterações ficam pendentes até você salvar.';

  @override
  String get assistantMoveToAccount => 'Converter em transferências…';

  @override
  String assistantMoveToAccountQuestion(String count) {
    return 'Converter estas $count transações em transferências para esta conta. As alterações ficam pendentes até você salvar.';
  }

  @override
  String get assistantMoveToAccountTitle => 'Converter em transferências';

  @override
  String get assistantNewAccount => 'Nova conta';

  @override
  String get assistantNewAccountName => 'Nome da conta';

  @override
  String get assistantNoStatementGaps => 'Nenhum extrato em falta: os extratos de cada conta estão em dia.';

  @override
  String get assistantNoSuggestions => 'Nenhuma sugestão: sua contabilidade está organizada.';

  @override
  String get assistantParentlessCategoryExplanation =>
      'Seus nomes indicam onde pertencem, por exemplo, Casa:Contas, mas eles não têm pai, então os relatórios contam cada um como uma categoria de nível superior separada. Anexá-los cria qualquer pai ausente.';

  @override
  String get assistantParentlessCategorySummary => 'Categorias não anexadas ao seu pai';

  @override
  String get assistantRecordBalanceTransfer => 'Registrar a transferência';

  @override
  String get assistantRecordCardPaymentOne => 'Registrar';

  @override
  String get assistantRecordCardPayments => 'Registrar como pagamentos de cartão';

  @override
  String get assistantSetTypeOne => 'Definir tipo';

  @override
  String get assistantSetTypes => 'Definir os tipos sugeridos';

  @override
  String get assistantShowInAccount => 'Mostrar na conta';

  @override
  String get assistantStatementsIntro =>
      'O que impede suas contas de baterem com os extratos. Primeiro os erros que o Assistente pode corrigir, como transações importadas duas vezes; depois os períodos que nenhum extrato bancário cobre, onde um extrato nunca foi baixado nem conciliado: baixe os que faltam e depois concilie-os.';

  @override
  String assistantStatementsTab(String count) {
    return 'Extratos ($count)';
  }

  @override
  String get assistantSuggestionsIntro =>
      'O Assistente verifica sua contabilidade em busca de coisas que distorcem seus relatórios. Correções são alterações pendentes: nada é salvo até você salvar.';

  @override
  String assistantTransferSideAdded(String account, String amount) {
    return 'Nenhuma transação correspondente em $account: $amount será adicionado lá';
  }

  @override
  String assistantTransfersTab(String count) {
    return 'Transferências ($count)';
  }

  @override
  String get assistantUncategorizedExplanation =>
      'Estas transações não têm categoria, mas o pagador geralmente tem esta. Dinheiro não categorizado está faltando em seus relatórios por categoria e do seu orçamento.';

  @override
  String get assistantUncategorizedSummary => 'Transações não categorizadas cujo pagador geralmente tem esta categoria';

  @override
  String get assistantUnlinkedTransferExplanation =>
      'O mesmo valor sai de uma conta e chega na outra em poucos dias, registrado como duas transações separadas. Ligado como uma transferência, permanece fora de suas receitas e despesas.';

  @override
  String get assistantUnlinkedTransferSummary => 'Pares que parecem uma única transferência registrada duas vezes';

  @override
  String get assistantUntypedCategoryExplanation =>
      'Transações nessas categorias estão fora dos totais de receita e despesa e orçamentos. O tipo sugerido vem da categoria pai, ou senão se o dinheiro vem ou sai mais.';

  @override
  String get assistantUntypedCategorySummary => 'Categorias que não são nem receita nem despesa';

  @override
  String get assistantUsualTransferExplanation =>
      'O mesmo pagador ou memo era registrado antes como uma transferência para esta conta, mas estas transações não. As que já têm categoria também repetem o valor das transferências anteriores. Registradas como transferências, mantêm corretos os saldos das duas contas. Se ia para mais de uma conta, escolha a certa para cada transação.';

  @override
  String get assistantUsualTransferSummary => 'Transações que antes eram transferências';

  @override
  String get assistantWealthMovementExplanation =>
      'A compra ou venda de uma casa, carro ou investimentos, ou o empréstimo e reembolso de um empréstimo, move riqueza entre o que você possui e o que você deve; não é renda nem despesa. Registrado em categorias de receita e despesa, isso infla ambos e esconde seu fluxo de caixa real. Registre estes como transferências para uma conta de ativo ou empréstimo.';

  @override
  String get assistantWealthMovementSummary => 'Grandes valores que parecem compra, venda ou empréstimo';

  @override
  String get availableOn => 'Disponível em';

  @override
  String get averageCost => 'Custo médio';

  @override
  String get averages => 'Médias';

  @override
  String get avgLabel => 'Média: ';

  @override
  String get badDateFormat => 'Formato de data inválido';

  @override
  String get banks => 'Bancos';

  @override
  String browserFileMissing(String fileName) {
    return '$fileName não existe mais.';
  }

  @override
  String browserOpenDenied(String fileName) {
    return 'O navegador não permitiu que o fMoney abrisse $fileName.';
  }

  @override
  String browserWriteDenied(String fileName) {
    return 'O navegador não permitiu que o fMoney salvasse em $fileName.';
  }

  @override
  String get budget => 'Orçamento';

  @override
  String get budgetAccuracyActualZero => 'O valor real é zero. Não é possível calcular percentuais.';

  @override
  String get budgetAccuracyBothZero => 'Os valores orçado e real são zero. A precisão é indefinida.';

  @override
  String budgetAccuracyPercent(String value) {
    return 'Precisão: $value%';
  }

  @override
  String get budgetedPerMonth => 'Orçado/M';

  @override
  String get budgetedPerYear => 'Orçado/A';

  @override
  String budgetVariancePercent(String value) {
    return 'Variação: $value%';
  }

  @override
  String get budgetVarianceUndefined => 'O valor orçado é zero. A variação é indefinida.';

  @override
  String get buildNumberLabel => 'Número da comp.:';

  @override
  String get buySellDividend => 'Registre uma transação ou um dividendo em uma conta de investimento.';

  @override
  String get cancel => 'Cancelar';

  @override
  String get cannotMoveCategoryUnderItself =>
      'Não é possível mover uma categoria para ela mesma ou para uma de suas subcategorias.';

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
    return 'Fatura de $from a $to: compras $charges, saldo $balance. O pagamento de $paid em $date difere em $difference: faltam transações ou há transações a mais.';
  }

  @override
  String cardStatementPaidSummary(String from, String to, String charges, String balance, String paid, String date) {
    return 'Fatura de $from a $to: compras $charges, saldo $balance. Paga $paid em $date.';
  }

  @override
  String cardStatementUnpaidSummary(String from, String to, String charges, String balance) {
    return 'Não paga desde $from: compras $charges, $balance devido em $to.';
  }

  @override
  String get cash => 'Dinheiro';

  @override
  String get cashFlow => 'Fluxo de caixa';

  @override
  String get categories => 'Categorias';

  @override
  String categoriesCount(String count) {
    return 'Encontramos $count categorias';
  }

  @override
  String get categoriesDescription => 'Classificação das suas transações financeiras.';

  @override
  String get category => 'Categoria';

  @override
  String get changeCategory => 'Alterar categoria';

  @override
  String get changePayee => 'Alterar beneficiário';

  @override
  String get chart => 'Gráfico';

  @override
  String get chartNet => 'Líquido';

  @override
  String get chartUpperSpacer => 'GRÁFICO ';

  @override
  String get chartViewBar => 'Barra';

  @override
  String get chartViewPie => 'Pizza';

  @override
  String get chatTruncatedSuffix => '\n...';

  @override
  String get checkForUpdatesMenuItem => 'Verificar atualizações...';

  @override
  String get checkingOllamaStatus => 'Verificando o status do Ollama...';

  @override
  String get chooseColumns => 'Escolher Colunas';

  @override
  String get claudeDesktop => 'Acesso do Claude Desktop';

  @override
  String get claudeDesktopConnected => 'Conectado. Reinicie o Claude Desktop se estiver aberto.';

  @override
  String get claudeDesktopSetupFailed =>
      'Não foi possível atualizar o arquivo de configurações do Claude Desktop; ele não foi alterado.';

  @override
  String get clearConversation => 'Limpar conversa';

  @override
  String get clearConversationQuestion => 'Limpar toda a conversa? Isso não pode ser desfeito.';

  @override
  String get clearedBalance => 'Saldo limpo';

  @override
  String get clearFilters => 'Limpar filtros';

  @override
  String get close => 'Fechar';

  @override
  String get closedLabel => 'Fechado';

  @override
  String get closeFile => 'Fechar arquivo';

  @override
  String get closePosition => 'Posição de Fechamento';

  @override
  String get collectionAccountAliases => 'Apelidos de contas';

  @override
  String get collectionCurrencies => 'Moedas';

  @override
  String get collectionLoanPayments => 'Pagamentos de empréstimo';

  @override
  String get collectionOnlineAccounts => 'Contas online';

  @override
  String get collectionRentBuildings => 'Imóveis para aluguel';

  @override
  String get collectionRentUnits => 'Unidades para aluguel';

  @override
  String get collectionSecurities => 'Títulos';

  @override
  String get collectionStockSplits => 'Desdobramentos de ações';

  @override
  String get collectionTransactionExtras => 'Extras de transações';

  @override
  String columnFilterName(String name) {
    return 'Filtro de Coluna ($name)';
  }

  @override
  String columnIndex(String index) {
    return 'Coluna $index';
  }

  @override
  String get confirm => 'Confirmar';

  @override
  String get connectClaudeDesktop => 'Conectar';

  @override
  String get connectClaudeDesktopDetails =>
      'Adiciona o fMoney ao Claude Desktop e ativa o acesso. Depois, reinicie o Claude Desktop.';

  @override
  String get content => 'Conteúdo:';

  @override
  String get contentGoesHere => 'O conteúdo vai aqui';

  @override
  String get continueLabel => 'Continuar';

  @override
  String get copiedToClipboard => 'Copiado para a área de transferência';

  @override
  String get copyChangesToClipboard => 'Copiar a lista de alterações para a área de transferência como texto';

  @override
  String get copyConversation => 'Copiar toda a conversa como texto simples';

  @override
  String get copyListToClipboard => 'Copiar lista para a área de transferência';

  @override
  String get copyToClipboard => 'Copiar para a área de transferência';

  @override
  String couldNotOpenUrl(String url) {
    return 'Não foi possível abrir $url';
  }

  @override
  String countSelected(String count) {
    return '$count selecionados';
  }

  @override
  String countYears(String count) {
    return '$count anos';
  }

  @override
  String get createAlias => 'Criar regra de nome';

  @override
  String get credit => 'Crédito';

  @override
  String get csvFileEmpty => 'O arquivo CSV está vazio.';

  @override
  String get csvHeadersAreMissingOrEmpty => 'Os cabeçalhos do CSV estão faltando ou vazios.';

  @override
  String get csvImportCancelled => 'Importação de CSV cancelada.';

  @override
  String get danglingTransfers => 'Transferências pendentes';

  @override
  String danglingTransfersFound(String count) {
    return '$count transferências pendentes foram encontradas';
  }

  @override
  String get darkMode => 'Modo escuro';

  @override
  String get dataPreviewFirst5Rows => 'Pré-visualização de dados (Primeiras 5 linhas):';

  @override
  String get date => 'Data';

  @override
  String get day => 'Dia';

  @override
  String get debit => 'Débito';

  @override
  String get delete => 'Excluir';

  @override
  String deleteBlockedByReferences(String count) {
    return 'Não é possível excluir: ainda usado por $count registro(s).';
  }

  @override
  String get deleteSelectedItems => 'Excluir item(s) selecionado(s)';

  @override
  String deleteSelectedItemsQuestion(String count, String items) {
    return 'Tem certeza de que deseja excluir os $count $items selecionados?';
  }

  @override
  String deleteThisItemQuestion(String item) {
    return 'Tem certeza de que deseja excluir este $item?';
  }

  @override
  String get description => 'Descrição';

  @override
  String get descriptionPayee => 'Descrição/Beneficiário';

  @override
  String get details => 'Detalhes';

  @override
  String get difference => 'Diferença';

  @override
  String get discardChanges => 'Não salvar';

  @override
  String get distribution => 'Distribuição';

  @override
  String get dividend => 'Dividendo';

  @override
  String get done => 'Concluído';

  @override
  String get download => 'Baixar';

  @override
  String get downloadAsCsvZip => 'Baixar como CSV-ZIP';

  @override
  String get downloadAsSqlite => 'Baixar como SQLite';

  @override
  String downloadingUpdate(String version) {
    return 'Descarregando a fMoney $version...';
  }

  @override
  String get dropFilesHere => 'Solte os arquivos aqui';

  @override
  String get duplicate => 'Duplicar';

  @override
  String get edit => 'Editar';

  @override
  String editedElapsed(String elapsed) {
    return 'Editado $elapsed';
  }

  @override
  String get editSelectedItems => 'Editar item(ns) selecionado(s)';

  @override
  String elapsedElapsed(String elapsed) {
    return 'Decorreu: $elapsed';
  }

  @override
  String emptyListDueToFilters(String items) {
    return 'Nada em $items corresponde a estes filtros:';
  }

  @override
  String emptyListMessage(String items) {
    return 'Nada a mostrar em $items';
  }

  @override
  String get emptyStateHintNoMatch => 'Experimente outras palavras ou limpe os filtros.';

  @override
  String get emptyStateHintNoSelection => 'Selecione um item na lista para visualizá-lo aqui.';

  @override
  String get emptyStateHintNoTransactions => 'Sem transações: importe um arquivo bancário ou digite-as.';

  @override
  String get enableBankingApplicationId => 'ID do Banco';

  @override
  String get enableBankingBankName => 'Nome do banco, como listado no Enable Banking (por exemplo Activo Bank)';

  @override
  String get enableBankingChoosePrivateKey => 'Escolha o arquivo da chave privada (.pem)';

  @override
  String get enableBankingConnecting => 'Conectando ao seu banco...';

  @override
  String get enableBankingCountry => 'Código do país do banco (por exemplo PT)';

  @override
  String get enableBankingDownloading => 'Descarregando transações do seu banco...';

  @override
  String enableBankingError(String error) {
    return 'O Enable Banking não conseguiu completar a solicitação: $error';
  }

  @override
  String get enableBankingNoAccounts =>
      'O banco não forneceu acesso a nenhuma conta. Vincule suas contas ao aplicativo no painel de controle do Enable Banking e tente novamente.';

  @override
  String get enableBankingNoAuthorizationCode =>
      'Esse endereço não possui código de autorização. Copie o endereço completo que o banco enviou a você.';

  @override
  String get enableBankingNoTransactions => 'O banco não retornou nenhuma transação registrada nos últimos 90 dias.';

  @override
  String get enableBankingPasteAddress => 'Endereço após aprovação';

  @override
  String get enableBankingPasteAddressHelp =>
      'Aproveite o acesso na página do banco que acabou de abrir no seu navegador. O banco, então, o enviará para a sua URL de redirecionamento: a página pode não carregar, mas copie o endereço completo da barra de endereços do navegador e cole-o aqui.';

  @override
  String get enableBankingPickAccount => 'Escolha a conta bancária para baixar';

  @override
  String get enableBankingPrivateKeyLoaded => 'Chave privada carregada (escolha novamente para substituí-la)';

  @override
  String get enableBankingRedirectUrl => 'URL de redirecionamento registrada para o aplicativo';

  @override
  String get enableBankingSettings => 'Habilitar conexão Bancária';

  @override
  String get enableBankingSettingsHelp =>
      '1. Cadastre-se em [enablebanking.com](https://enablebanking.com/sign-in/) e registre um aplicativo de **Produção**. Salve o arquivo de chave privada (.pem) que ele baixa.\n2. Adicione uma URL de redirecionamento ao aplicativo, por exemplo `https://localhost/`.\n3. Ative o aplicativo vinculando suas próprias contas bancárias a ele.\n4. Preencha os campos abaixo com os mesmos valores.';

  @override
  String get enableBankingSettingsIncomplete =>
      'Preencha todos os campos e escolha a chave privada para conectar ao seu banco.';

  @override
  String enterValueFor(String name) {
    return 'Insira $name';
  }

  @override
  String entriesCount(String count) {
    return '$count entradas';
  }

  @override
  String get error => 'Erro';

  @override
  String errorImportingCsvError(String error) {
    return 'Erro ao importar CSV: $error';
  }

  @override
  String errorImportingXlsxError(String error) {
    return 'Erro ao importar XLSX: $error';
  }

  @override
  String get errorInvalidResponseFromOllama => 'Erro: Resposta inválida do Ollama';

  @override
  String errorWithReason(String reason) {
    return 'Erro: $reason';
  }

  @override
  String get event => 'Evento';

  @override
  String get events => 'Eventos';

  @override
  String get eventTolerances => 'Tolerâncias de Evento';

  @override
  String get expenseLabel => 'Despesa';

  @override
  String get expensePredictions => 'Previsões de despesas';

  @override
  String get expenses => 'Despesas';

  @override
  String get failedToExtractTextFromImage => 'Falha ao extrair texto da imagem.';

  @override
  String get fieldAccount => 'Conta';

  @override
  String get fieldAccountId => 'ID da conta';

  @override
  String get fieldAccountIdentifier => 'ID da conta';

  @override
  String get fieldAccountIsOpen => 'Conta aberta';

  @override
  String get fieldActivity => 'Atividade';

  @override
  String get fieldActivityAmount => 'Valor da atividade';

  @override
  String get fieldActivityProfit => 'Lucro da atividade';

  @override
  String get fieldAddress => 'Endereço';

  @override
  String get fieldAmount => 'Valor';

  @override
  String get fieldAmountNormalized => 'Valor(USD)';

  @override
  String get fieldBalance => 'Saldo';

  @override
  String get fieldBalanceNative => 'SaldoN';

  @override
  String get fieldBalanceNormalized => 'Saldo(USD)';

  @override
  String get fieldBegins => 'Início';

  @override
  String get fieldBudget => 'Orçamento';

  @override
  String get fieldBudgetBalance => 'Saldo do orçamento';

  @override
  String get fieldBudgetBalanceDate => 'Data do saldo orçamentário';

  @override
  String get fieldBudgetedDate => 'Data orçada';

  @override
  String get fieldBuilding => 'Edifício';

  @override
  String get fieldCategories => 'Categorias';

  @override
  String get fieldCategory => 'Categoria';

  @override
  String get fieldCategoryForInterest => 'Categoria de juros';

  @override
  String get fieldCategoryForPrincipal => 'Categoria do principal';

  @override
  String get fieldColor => 'Cor';

  @override
  String get fieldCommission => 'Comissão';

  @override
  String get fieldCultureCode => 'Código de cultura';

  @override
  String get fieldCurrency => 'Moeda';

  @override
  String get fieldCuspid => 'CUSPID';

  @override
  String get fieldDate => 'Data';

  @override
  String get fieldDateReceived => 'Data de recebimento';

  @override
  String get fieldDates => 'Datas';

  @override
  String get fieldDenominator => 'Denominador';

  @override
  String get fieldDescription => 'Descrição';

  @override
  String get fieldDividend => 'Dividendo';

  @override
  String get fieldDuration => 'Duração';

  @override
  String get fieldEnds => 'Fim';

  @override
  String get fieldEstimatedValue => 'Valor estimado';

  @override
  String get fieldExpenseInterest => '  Despesa-Juros';

  @override
  String get fieldExpenseMaintenance => '  Despesa-Manutenção';

  @override
  String get fieldExpenseManagement => '  Despesa-Administração';

  @override
  String get fieldExpenseRepair => '  Despesa-Reparos';

  @override
  String get fieldExpenses => 'Despesas';

  @override
  String get fieldExpenseTaxes => '  Despesa-Impostos';

  @override
  String get fieldExpenseTransactionCount => 'D#';

  @override
  String get fieldFees => 'Taxas';

  @override
  String get fieldFitid => 'FITID';

  @override
  String get fieldFlags => 'Indicadores';

  @override
  String get fieldFrequency => 'Frequência';

  @override
  String get fieldHolding => 'Posição';

  @override
  String get fieldHoldingsValue => 'Valor das posições';

  @override
  String get fieldHoldingValue => 'Valor da posição';

  @override
  String get fieldIncomeTransactionCount => 'R#';

  @override
  String get fieldInterest => 'Juros';

  @override
  String get fieldLandValue => 'Valor do terreno';

  @override
  String get fieldLastBalance => 'Último saldo';

  @override
  String get fieldLastPrice => 'Último preço';

  @override
  String get fieldLastRatio => 'Última taxa';

  @override
  String get fieldLastSync => 'Última sincronização';

  @override
  String get fieldLatestPrice => 'Preço mais recente';

  @override
  String get fieldLevel => 'Nível';

  @override
  String get fieldLoad => 'Taxa de entrada';

  @override
  String get fieldMarkUpDown => 'Acréscimo/desconto';

  @override
  String get fieldMemo => 'Nota';

  @override
  String get fieldMergeDate => 'Data de mesclagem';

  @override
  String get fieldName => 'Nome';

  @override
  String get fieldNetValue => 'Valor líquido';

  @override
  String get fieldNote => 'Observação';

  @override
  String get fieldNumerator => 'Numerador';

  @override
  String get fieldOfxAccountId => 'ID da conta OFX';

  @override
  String get fieldOnlineAccount => 'Conta online';

  @override
  String get fieldOpeningBalance => 'Saldo inicial';

  @override
  String get fieldOriginalPayee => 'Beneficiário original';

  @override
  String get fieldOwnershipName1 => 'Proprietário 1';

  @override
  String get fieldOwnershipName2 => 'Proprietário 2';

  @override
  String get fieldOwnershipPercentage1 => 'Participação do proprietário 1';

  @override
  String get fieldOwnershipPercentage2 => 'Participação do proprietário 2';

  @override
  String get fieldPaidOn => 'Pago em';

  @override
  String get fieldParentId => 'ID do pai';

  @override
  String get fieldPattern => 'Padrão';

  @override
  String get fieldPatterns => 'Padrões';

  @override
  String get fieldPayee => 'Beneficiário';

  @override
  String get fieldPayeeOrTransfer => 'Beneficiário/Transferência';

  @override
  String get fieldPayment => 'Pagamento';

  @override
  String get fieldPeople => 'Pessoas';

  @override
  String get fieldPrice => 'Preço';

  @override
  String get fieldPriceAdjusted => 'Preço A.D.';

  @override
  String get fieldPrincipal => 'Principal';

  @override
  String get fieldProfit => 'Lucro';

  @override
  String get fieldPurchasedDate => 'Data de compra';

  @override
  String get fieldPurchasedPrice => 'Preço de compra';

  @override
  String get fieldRatePercent => 'Taxa %';

  @override
  String get fieldRatio => 'Taxa';

  @override
  String get fieldReceiverStatus => 'ED';

  @override
  String get fieldRecipientAccount => 'Conta do destinatário';

  @override
  String get fieldRecipientMemo => 'Nota do destinatário';

  @override
  String get fieldReconciledDate => 'Data de conciliação';

  @override
  String get fieldReconcileWarning => 'Aviso de conciliação';

  @override
  String get fieldRef => 'Ref.';

  @override
  String get fieldReference => 'Referência';

  @override
  String get fieldRentalCategoryForIncome => 'Categoria de receitas';

  @override
  String get fieldRentalCategoryForInterest => 'Categoria de juros';

  @override
  String get fieldRentalCategoryForMaintenance => 'Categoria de manutenção';

  @override
  String get fieldRentalCategoryForManagement => 'Categoria de administração';

  @override
  String get fieldRentalCategoryForRepairs => 'Categoria de reparos';

  @override
  String get fieldRentalCategoryForTaxes => 'Categoria de impostos';

  @override
  String get fieldRenter => 'Inquilino';

  @override
  String get fieldRevenue => 'Receita';

  @override
  String get fieldSalesTax => 'Imposto sobre vendas';

  @override
  String get fieldSecurity => 'Título';

  @override
  String get fieldSender => 'Remetente';

  @override
  String get fieldSenderMemo => 'Nota do remetente';

  @override
  String get fieldSenderStatus => 'EE';

  @override
  String get fieldSentOn => 'Enviado em';

  @override
  String get fieldSplit => 'Desdobramento';

  @override
  String get fieldStatus => 'Situação';

  @override
  String get fieldStockValue => 'Valor das ações';

  @override
  String get fieldSum => 'Soma';

  @override
  String get fieldSumRollup => 'Soma~';

  @override
  String get fieldSymbol => 'Símbolo';

  @override
  String get fieldSyncGuid => 'GUID de sincronização';

  @override
  String get fieldTaxable => 'Tributável';

  @override
  String get fieldTaxableUpper => 'TRIBUTÁVEL';

  @override
  String get fieldTaxDate => 'Data fiscal';

  @override
  String get fieldTaxes => 'Impostos';

  @override
  String get fieldTaxRefNum => 'Ref. fiscal';

  @override
  String get fieldTaxYear => 'Ano fiscal';

  @override
  String get fieldTrades => 'Operações';

  @override
  String get fieldTradeType => 'Tipo de operação';

  @override
  String get fieldTransaction => 'Transação';

  @override
  String get fieldTransactionCount => '#T';

  @override
  String get fieldTransactionCountRollup => '#T~';

  @override
  String get fieldTransactions => 'Transações';

  @override
  String get fieldTransfer => 'Transferência';

  @override
  String get fieldTransferSplit => 'Divisão da transferência';

  @override
  String get fieldTroubleshoot => 'Diagnóstico';

  @override
  String get fieldType => 'Tipo';

  @override
  String get fieldUnits => 'Unidades';

  @override
  String get fieldUnitsAdjusted => 'Unidades A.D.';

  @override
  String get fieldUpdated => 'Atualizado';

  @override
  String get fieldWebSite => 'Site';

  @override
  String get fieldWithholding => 'Retenção';

  @override
  String fileChangedOnDisk(String fileName) {
    return '$fileName foi alterado por outro aplicativo desde que foi aberto. Use Salvar Como para salvar suas alterações em um novo arquivo.';
  }

  @override
  String get fileLocationMenuItem => 'Local do arquivo...';

  @override
  String get fileLocationNotSupportedOnMobile => 'A localização do arquivo só é suportada em plataformas desktop.';

  @override
  String get fileMenuTooltip => 'Menu Arquivo';

  @override
  String fileNoLongerExists(String fileName) {
    return '$fileName não existe mais. Use Salvar Como para salvar suas alterações em um novo arquivo.';
  }

  @override
  String get filter => 'filtro';

  @override
  String get findMissingTransfers => 'Buscar transferências ausentes';

  @override
  String get findSimilarPayees => 'Buscar pagadores semelhantes';

  @override
  String get finish => 'Concluir';

  @override
  String get fmoney => 'fMoney';

  @override
  String get forAccessingTwelveData => 'para acessar https://twelvedata.com';

  @override
  String get forSpacer => ' para ';

  @override
  String get freeStyle => 'Estilo livre';

  @override
  String get fromAccount => 'Conta de';

  @override
  String get fromCategory => 'Categoria de';

  @override
  String get fromPayee => 'Pagador de';

  @override
  String get fullPromptSentToAi => 'Prompt completo enviado para a IA';

  @override
  String get general => 'Geral';

  @override
  String get getLatestPrice => 'Obter preço mais recente';

  @override
  String get hideClosedAccounts => 'Ocultar contas fechadas';

  @override
  String importedTransactionsIntoAccount(String count, String account) {
    return 'Importado - $count transações para \"$account';
  }

  @override
  String importFileHasMultipleAccounts(String fileType, String count) {
    return 'Este arquivo $fileType contém transações para $count contas. Exporte um arquivo por conta e importe cada um separadamente.';
  }

  @override
  String importFileType(String fileType) {
    return 'Importar $fileType';
  }

  @override
  String get importFromBank => 'Baixar do meu banco';

  @override
  String get importFromBankDescription =>
      'Baixe os últimos 90 dias de transações de um banco europeu, através do seu próprio aplicativo gratuito Enable Banking.';

  @override
  String get importFromQfxQifXlsxCsvDescription =>
      'Um extrato ou exportação do seu banco. CSV, Excel, OFX, QFX, QIF e PDF são reconhecidos automaticamente.';

  @override
  String get importFromQfxQifXlsxCsvFile => 'Importar um arquivo';

  @override
  String get importInvalidNumberEntered => 'Insira números válidos antes de gravar.';

  @override
  String importNoMatchingAccountsWithId(String fileType, String id) {
    return 'Importar - Nenhuma conta \"$fileType\" correspondente com ID \"$id';
  }

  @override
  String importRowsParsedAndSkipped(String fileType, String imported, String skipped) {
    return '$fileType importou $imported entradas e ignorou $skipped linhas ilegíveis.';
  }

  @override
  String get importTransactions => 'Adicionar transações';

  @override
  String get importTransactionToAccount => 'Importar transação para conta';

  @override
  String importUnableToReadFile(String error) {
    return 'Não foi possível ler o arquivo: $error';
  }

  @override
  String get importWord => 'Importar';

  @override
  String get includeAssetAccounts => 'Incluir contas de ativos';

  @override
  String get includeClosedAccountsInFinder => 'Incluir contas fechadas no localizador';

  @override
  String get incomeLabel => 'Renda';

  @override
  String get incomes => 'Rendas';

  @override
  String get info => 'Info';

  @override
  String get installAndRestart => 'Instalar e Reiniciar';

  @override
  String get installAppMenuItem => 'Instalar Aplicativo...';

  @override
  String get installOllamaNow => 'Instalar Ollama agora';

  @override
  String get interest => 'Juros';

  @override
  String get investment => 'Investimento';

  @override
  String get investments => 'Investimentos';

  @override
  String get investmentTransaction => 'Comprar, vender ou dividendo';

  @override
  String get investmentType => 'Tipo de Investimento';

  @override
  String get item => 'Item';

  @override
  String get keepAllTransactionsToTheirCurrentCategories => 'Manter todas as transações nas categorias atuais';

  @override
  String get language => 'Idioma';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageFrench => 'Français';

  @override
  String get languagePortuguese => 'Português';

  @override
  String get languageSpanish => 'Español';

  @override
  String get largestTransactions => 'Maiores transações';

  @override
  String get lastReconciled => 'Última conciliação';

  @override
  String get later => 'Mais tarde';

  @override
  String get licenses => 'Licenças';

  @override
  String get licensesDescription =>
      'fMoney é construído usando software de código aberto. Veja as licenças de todos os pacotes usados neste aplicativo.';

  @override
  String get lifeTimePnl => 'Lucros e perdas totais';

  @override
  String get list => 'Lista';

  @override
  String get loanPayment => 'Pagamento do Empréstimo';

  @override
  String get loss => 'Perda';

  @override
  String get maintenance => 'Manutenção';

  @override
  String get management => 'Gestão';

  @override
  String get manualBulkTextInput => 'Colar ou digitar transações';

  @override
  String get manualBulkTextInputDescription => 'Copie as datas, descrições e valores do seu extrato online e cole-os.';

  @override
  String get marketPrice => 'Preço de mercado';

  @override
  String get matchingTransaction => 'Transações correspondentes encontradas';

  @override
  String get maxLabel => 'Máx: ';

  @override
  String get memo => 'Memo';

  @override
  String get menuFile => 'Arquivo';

  @override
  String get menuView => 'Visualizar';

  @override
  String get menuWindow => 'Janela';

  @override
  String get merge => 'Mesclar';

  @override
  String get mergeItems => 'Mesclar item(s)';

  @override
  String mergeTransactionsCount(String count) {
    return 'Mesclar $count transações';
  }

  @override
  String mergeTransactionsIntoCategory(String from, String to) {
    return 'Use esta opção para mesclar transações de \"$from\" em \"$to\".';
  }

  @override
  String get messageDetails => 'Detalhes da mensagem';

  @override
  String get minLabel => 'Mín: ';

  @override
  String get missingTransfer => 'Transferência ausente';

  @override
  String get month => 'Mês';

  @override
  String get monthlyActual => 'Real mensal';

  @override
  String get monthlyBudgeted => 'Orçado mensal';

  @override
  String get moveCategory => 'Mover Categoria';

  @override
  String moveCategoryAsChild(String from, String to) {
    return 'Use esta opção para mover \"$from\" como uma subcategoria de \"$to\".';
  }

  @override
  String multipleSelectionCount(String count) {
    return 'Múltipla seleção.($count)';
  }

  @override
  String get mutationAdded => 'adicionado';

  @override
  String get mutationDeleted => 'excluído';

  @override
  String get mutationModified => 'modificado';

  @override
  String get navAccounts => 'Contas';

  @override
  String get navAccountsTooltip => 'Suas contas bancárias, de cartão de crédito, empréstimos e investimentos';

  @override
  String get navAliases => 'Regras de nomes';

  @override
  String get navAliasesTooltip => 'Regras que transformam o nome do banco em nome de beneficiário';

  @override
  String get navAssistant => 'Assistente';

  @override
  String get navAssistantTooltip => 'Verifica sua contabilidade e sugere correções';

  @override
  String get navCashflow => 'Fluxo de caixa';

  @override
  String get navCashflowTooltip => 'De onde seu dinheiro vem e para onde ele vai';

  @override
  String get navCategories => 'Categorias';

  @override
  String get navCategoriesTooltip => 'Grupos como Supermercado ou Salário que organizam seu dinheiro';

  @override
  String get navEvents => 'Eventos';

  @override
  String get navEventsTooltip => 'Os eventos da sua vida';

  @override
  String get navInvestments => 'Investimentos';

  @override
  String get navInvestmentsTooltip => 'Compras, vendas e dividendos';

  @override
  String get navPayees => 'Beneficiários';

  @override
  String get navPayeesTooltip => 'As pessoas e empresas para quem você paga ou que o pagam';

  @override
  String get navRentals => 'Aluguéis';

  @override
  String get navRentalsDetails =>
      'Mostrar a visualização Aluguéis, para acompanhar as receitas e despesas dos imóveis que você aluga.';

  @override
  String get navRentalsTooltip => 'Renda e despesas de suas propriedades de aluguel';

  @override
  String get navStocks => 'Ações';

  @override
  String get navStocksTooltip => 'Suas ações e fundos, com seus preços';

  @override
  String get navTransactions => 'Transações';

  @override
  String get navTransactionsTooltip => 'Cada transação, de todas as suas contas';

  @override
  String get navTransfers => 'Transferências';

  @override
  String get navTransfersTooltip => 'Dinheiro movimentado entre suas próprias contas';

  @override
  String get networth => 'Patrimônio líquido';

  @override
  String get never => 'Nunca';

  @override
  String get newBankAccount => 'Nova Conta Bancária';

  @override
  String get newFile => 'Novo Arquivo...';

  @override
  String newItemLabel(String item) {
    return 'Novo $item';
  }

  @override
  String get newMenuItem => 'Novo';

  @override
  String get noAccounts => 'Nenhuma conta';

  @override
  String get noAccountSelected => 'Nenhuma conta selecionada';

  @override
  String get noBudgetIncomeCategoryFound => 'Nenhuma categoria de renda orçamentária encontrada';

  @override
  String get noDataRowsToPreview => 'Nenhuma linha de dados para pré-visualização.';

  @override
  String get noDataToDisplay => 'Nenhum dado para exibir';

  @override
  String get noDateRangeYet => 'Nenhum intervalo de datas ainda';

  @override
  String noFieldsFoundForItem(String item) {
    return 'Nenhum campo encontrado para $item';
  }

  @override
  String get noImageFoundInClipboard => 'Nenhuma imagem encontrada na área de transferência.';

  @override
  String get noItems => 'Nenhum item';

  @override
  String get noItemSelected => 'Nenhum item selecionado';

  @override
  String get noItemsToDelete => 'Nenhum item para excluir';

  @override
  String noItemsWereTitle(String title) {
    return 'Nenhum item foi $title';
  }

  @override
  String get noMatchingAliases => 'Nenhuma regra de nome corresponde às transações selecionadas';

  @override
  String get noMatchingTransactions => 'Nenhuma transação correspondente';

  @override
  String get noneLabel => 'Nenhum';

  @override
  String noneWithTitle(String title) {
    return 'Nenhum $title';
  }

  @override
  String get noPicker => 'nenhum seletor';

  @override
  String get noRelatedTransactions => 'Nenhuma transação relacionada';

  @override
  String get noRowsFoundWith3OrMoreColumns => 'Nenhuma linha encontrada com 3 ou mais colunas.';

  @override
  String get noSecuritySelected => 'Nenhuma cotação selecionada';

  @override
  String get noSheetXmlFoundInXlsxFile => 'Nenhum XML de planilha encontrado no arquivo XLSX.';

  @override
  String get noSimilarPayeesFound => 'Nenhum beneficiário semelhante encontrado';

  @override
  String get noStockSelected => 'Nenhum estoque selecionado';

  @override
  String get notFound => '- não encontrado -';

  @override
  String get nothingToImport => 'Nada para importar';

  @override
  String get noTransactions => 'Nenhuma transação';

  @override
  String get noValidEntriesFoundInCsvToImport => 'Nenhum registro válido encontrado no CSV para importar.';

  @override
  String get noValidEntriesFoundInXlsxToImport => 'Nenhum registro válido encontrado no XLSX para importar.';

  @override
  String get ocr => 'OCR';

  @override
  String get ollamaAiAssistant => 'Assistente de IA Ollama';

  @override
  String get ollamaIsRequiredToUseTheAiAssistantClickBelowToInstallIt =>
      'O Ollama é necessário para usar o assistente de IA. Clique abaixo para instalá-lo.';

  @override
  String get openFile => 'Abrir Arquivo...';

  @override
  String get openMenuItem => 'Abrir...';

  @override
  String get optional => 'opcional';

  @override
  String get orChangeToCategory => 'ou mudar para categoria';

  @override
  String get packageNameLabel => 'Nome do Pacote:';

  @override
  String get payee => 'Pagador';

  @override
  String get payeeAliasesDescription => 'Regras que transformam o texto bancário em um nome de pagador.';

  @override
  String get payeeMatch => 'Correspondência de Pagador';

  @override
  String get payees => 'Pagadores';

  @override
  String payeesSimilarTo(String payee) {
    return 'Pagadores semelhantes a \"$payee';
  }

  @override
  String get pendingChanges => 'Alterações não salvas';

  @override
  String get pickAccountToImportTo => 'Escolher conta para importar';

  @override
  String pickDifferentCategoryThan(String category) {
    return 'Escolher uma categoria diferente de \"$category\".';
  }

  @override
  String get platformAndroid => 'Android';

  @override
  String get platformDesktop64bitSoftware => 'Software Desktop 64bit.';

  @override
  String get platformDesktopIntelSiliconSoftware => 'Software Desktop Intel & Silicon.';

  @override
  String get platformDesktopSoftware => 'Software Desktop.';

  @override
  String get platformIos => 'iOS';

  @override
  String get platformLinux => 'Linux';

  @override
  String get platformMacos => 'macOS';

  @override
  String get platformMobileComingSoon =>
      'Em breve. Desenvolvedores podem compilá-lo a partir do código-fonte no GitHub.';

  @override
  String get platformRunOnAnyOsWithMostBrowsers => 'Executar em qualquer SO com a maioria dos navegadores.';

  @override
  String get platformWebBrowser => 'Navegador Web';

  @override
  String get platformWindows => 'Windows';

  @override
  String get pleaseMapAllFieldsDateDescriptionAmount => 'Por favor, mapeie todos os campos (Data, Descrição, Valor).';

  @override
  String get pleaseSelectDifferentAccounts => 'Por favor, selecione contas diferentes';

  @override
  String get pnl => 'Lucros e perdas';

  @override
  String get policy => 'Política';

  @override
  String get possibleTransferMatches => 'Correspondências de transferência possíveis';

  @override
  String get preview => 'Pré-visualização';

  @override
  String get price => 'Preço';

  @override
  String get privacyPolicy => 'Política de Privacidade';

  @override
  String get privacyPolicyMarkdown =>
      '**Política de Privacidade do fMoney App**\n\n## 1. Nenhuma Informação Coletada:\nO fMoney não coleta nenhuma informação pessoal de seus usuários. Não exigimos que os usuários forneçam quaisquer dados pessoais, como nome, endereço de e-mail ou qualquer outra informação de identificação.\n\n## 2. Uso de Informações:\nComo não coletamos nenhuma informação pessoal, não usamos nem compartilhamos nenhuma informação sobre nossos usuários.\n\n## 3. Nenhum Dado Registrado:\nO fMoney não registra nenhum dado de seus usuários.\n\n## 4. Contate-nos:\nSe você tiver alguma dúvida ou sugestão sobre nossa Política de Privacidade, não hesite em entrar em contato conosco em questions@vteam.com.\n\n_________________\n\n\nAo usar o fMoney, você sinaliza sua aceitação desta Política de Privacidade. Se você não concorda com esta política, por favor, não use nosso aplicativo. O uso continuado do aplicativo após a publicação de alterações nesta política será considerado sua aceitação dessas alterações.\n';

  @override
  String get profit => 'Lucro';

  @override
  String get propertiesToRentDescription => 'Propriedades para alugar.';

  @override
  String get quantity => 'Quantidade';

  @override
  String questionsQuestioncountTokensTokencount(String questionCount, String tokenCount) {
    return 'Perguntas: $questionCount | Tokens: $tokenCount';
  }

  @override
  String get range => 'Intervalo';

  @override
  String get readLess => 'Ler Menos';

  @override
  String get readMore => 'Ler Mais';

  @override
  String get rebalanceMenuItem => 'Recalcular saldos';

  @override
  String get receiver => 'Beneficiário';

  @override
  String get reconcileAllMatches => 'Tudo corresponde ao saldo até a data do extrato: marque tudo e conclua.';

  @override
  String get reconcileAllToDate => 'Tudo até hoje';

  @override
  String get reconcileClearAll => 'Marcar tudo';

  @override
  String get reconciledBalance => 'Saldo conciliado';

  @override
  String get reconciledStatusLocked => 'As transações conciliadas não podem mudar de status.';

  @override
  String reconciledTransactionsCount(String count) {
    return '$count transações conciliadas';
  }

  @override
  String get reconcileFinishAndNext => 'Concluir e próximo';

  @override
  String get reconcileInstructions => 'Defina cada transação no extrato como C até que a diferença seja zero.';

  @override
  String get reconcileNextStatement => 'Próximo extrato';

  @override
  String get reconcileUndoClearAll => 'Desfazer marcar tudo';

  @override
  String get reconcileWithStatement => 'Conciliar com um extrato';

  @override
  String get recordATransferBetweenTwoAccounts => 'Registrar uma transferência entre duas contas';

  @override
  String get recordTransfer => 'Transferir dinheiro entre contas';

  @override
  String get recurring => 'Recorrente';

  @override
  String get refreshList => 'Atualizar lista';

  @override
  String get refreshPrice => 'Atualizar preço';

  @override
  String get rental => 'Aluguel';

  @override
  String get rentalPropertyNotFound => 'Propriedade para aluguel não encontrada';

  @override
  String get rentals => 'Aluguéis';

  @override
  String get renters => 'Inquilinos';

  @override
  String get repairs => 'Reparos';

  @override
  String get requestWasCancelled => 'A solicitação foi cancelada.';

  @override
  String rowIndex(String index) {
    return 'Linha $index';
  }

  @override
  String get runOllama => 'Executar Ollama';

  @override
  String get sankey => 'Fluxo de dinheiro';

  @override
  String get sankeyAllCategories => 'Todas as categorias';

  @override
  String get sankeyAveragePerMonth => 'Por mês';

  @override
  String get sankeyAveragePerYear => 'Por ano';

  @override
  String get sankeyBankAndCash => 'Banco e caixa';

  @override
  String get sankeyChangeVsPrevious => 'vs período anterior';

  @override
  String sankeyCoverage(String percent) {
    return '$percent do dinheiro movido é categorizado';
  }

  @override
  String get sankeyDebtPaydown => 'Amortização de dívida';

  @override
  String get sankeyEarnedIncome => 'Renda obtida';

  @override
  String get sankeyHint =>
      'Clique em uma categoria para ver suas subcategorias, dê um duplo clique para ver suas transações';

  @override
  String get sankeyInvestmentIncome => 'Renda de investimentos';

  @override
  String get sankeyMoneyIn => 'Dinheiro recebido';

  @override
  String get sankeyMoneyOut => 'Dinheiro gasto';

  @override
  String sankeyOfIncome(String percent) {
    return '$percent% da renda';
  }

  @override
  String sankeyOther(String count) {
    return 'Outro ($count)';
  }

  @override
  String get sankeyOverspent => 'Gastou em excesso';

  @override
  String get sankeySaved => 'Economizado';

  @override
  String get sankeyShare => 'Compartilhar';

  @override
  String get sankeyUncategorized => 'Não categorizado';

  @override
  String get sankeyUntrackedTransfers => 'Transferências não rastreadas';

  @override
  String get save => 'Salvar';

  @override
  String get saveAs => 'Salvar Como...';

  @override
  String get saveAsCsvZip => 'Salvar Como CSV-ZIP...';

  @override
  String get saveAsSqlite => 'Salvar Como SQLite...';

  @override
  String get savingFile => 'Salvando…';

  @override
  String get savingLabel => 'Economizando';

  @override
  String get searchForPayee => 'Buscar Pagador';

  @override
  String securitySymbolInvalid(String symbol) {
    return 'O ativo \"$symbol\" não é válido';
  }

  @override
  String selectAllCount(String count) {
    return 'Selecione todos os $count';
  }

  @override
  String get selectARentalPropertyToSeeItsPL => 'Selecione uma propriedade para aluguel para ver seu lucro e prejuízo';

  @override
  String get selectCategory => 'Selecione uma categoria';

  @override
  String get selectColumn => 'Selecione a coluna';

  @override
  String get selectDate => 'Selecione a data';

  @override
  String get selectHeaderRow => 'Selecione a linha do cabeçalho';

  @override
  String get selectTheRowThatContainsTheColumnHeadersAutomaticallySelectedBasedOnContent =>
      'Selecione a linha que contém os cabeçalhos das colunas (selecionada automaticamente com base no conteúdo):';

  @override
  String get selectValidAccounts => 'Selecione contas válidas.';

  @override
  String get send => 'Enviar';

  @override
  String get sender => 'Remetente';

  @override
  String get setApiKey => 'Definir Chave de API';

  @override
  String get settings => 'Configurações';

  @override
  String get settingsMenuItem => 'Configurações...';

  @override
  String get setUpClaudeDesktop => 'Configurar o Claude Desktop';

  @override
  String get shares => 'Participações';

  @override
  String get shortcutZoomDecrease => 'Cmd/Ctrl -';

  @override
  String get shortcutZoomIncrease => 'Cmd/Ctrl +';

  @override
  String get shortcutZoomReset => 'Cmd/Ctrl 0';

  @override
  String get showEveryPattern => 'Mostrar todos os padrões';

  @override
  String showingFirstMaxrowsOfRowcountEligibleRows(String maxRows, String rowCount) {
    return 'Mostrando os primeiros $maxRows de $rowCount linhas elegíveis';
  }

  @override
  String showingRowcountEligibleRowsExcludedRowsWith3Columns(String rowCount) {
    return 'Exibindo $rowCount linhas elegíveis (linhas excluídas com < 3 colunas)';
  }

  @override
  String get showList => 'Mostrar lista';

  @override
  String get showOneRowPerPayee => 'Mostrar uma linha por beneficiário';

  @override
  String get showPayeeTransactions => 'Mostrar transações deste beneficiário';

  @override
  String get sidePanelExpandCollapseTooltip => 'Expandir/colapsar painel';

  @override
  String get skippingDuplicate => ' Pulando Duplicado ';

  @override
  String get smallScreenContentGoesHere => 'O conteúdo da tela pequena vai aqui';

  @override
  String get split => 'Dividir';

  @override
  String splitRatio(String numerator, String denominator) {
    return '*$numerator para $denominator';
  }

  @override
  String get splits => 'Divisões';

  @override
  String get start => 'Iniciar';

  @override
  String get statementDate => 'Data do extrato';

  @override
  String get stock => 'Ações';

  @override
  String get stocks => 'Ações';

  @override
  String get stocksTrackingDescription => 'Rastreamento de ações.';

  @override
  String get stop => 'Parar';

  @override
  String get success => 'Sucesso';

  @override
  String get suggestion => 'Sugestão';

  @override
  String get switchView => 'Alternar visualização';

  @override
  String get symbol => 'Símbolo';

  @override
  String get taxes => 'Impostos';

  @override
  String get themeColor => 'Cor do tema';

  @override
  String get themeColorBlue => 'Azul';

  @override
  String get themeColorGreen => 'Verde';

  @override
  String get themeColorOrange => 'Laranja';

  @override
  String get themeColorPink => 'Rosa';

  @override
  String get themeColorPurple => 'Roxo';

  @override
  String get themeColorTeal => 'Ciano';

  @override
  String get themeColorYellow => 'Amarelo';

  @override
  String get thinking => 'Pensando...';

  @override
  String get timeline => 'Linha do tempo';

  @override
  String timestampTimestamp(String timestamp) {
    return 'Timestamp: $timestamp';
  }

  @override
  String get toAccount => 'Para Conta';

  @override
  String get toCategory => 'Para categoria';

  @override
  String get toggleBrightness => 'Alternar brilho';

  @override
  String get toPayee => 'Para beneficiário';

  @override
  String get total => 'Total';

  @override
  String get totalTransactionAmount => 'Valor Total da Transação';

  @override
  String get trackYourStockPortfolioDescription => 'Rastreie seu portfólio de ações.';

  @override
  String get transaction => 'Transação';

  @override
  String get transactions => 'Transações';

  @override
  String transactionsAddedCount(String count) {
    return '$count transações adicionadas';
  }

  @override
  String transactionsAveraging(String count) {
    return '$count transações em média';
  }

  @override
  String get transactionsDescription => 'Detalhes das ações de suas contas.';

  @override
  String transactionsFoundInFileToImport(String count, String fileType, String account) {
    return 'Encontradas $count transações no arquivo $fileType, para serem importadas para \"$account';
  }

  @override
  String get transactionSplit => 'Divisão de transação';

  @override
  String transactionsUpdatedCount(String count) {
    return '$count transações atualizadas';
  }

  @override
  String get transfer => 'Transferência';

  @override
  String get transfers => 'Transferências';

  @override
  String get transfersBetweenAccountsDescription => 'Transferências entre contas.';

  @override
  String transferScanSummary(String candidates, String accounts) {
    return 'Foram encontradas $candidates possíveis transferências em $accounts transações';
  }

  @override
  String get trend => 'Tendência';

  @override
  String unableToOpenFile(String fileName) {
    return 'Não foi possível abrir o arquivo $fileName';
  }

  @override
  String get units => 'Unidades';

  @override
  String get unknown => 'Desconhecido';

  @override
  String get unsavedChanges => 'Alterações não salvas';

  @override
  String unsavedChangesDownloadMessage(String count) {
    return 'Você tem $count alterações não salvas. Deseja baixar uma cópia do arquivo com elas antes de continuar?';
  }

  @override
  String unsavedChangesMessage(String count) {
    return 'Você tem $count alterações não salvas. Deseja salvá-las antes de continuar?';
  }

  @override
  String unselectAllCount(String count) {
    return 'Desselecionar todos os $count';
  }

  @override
  String unsupportedFileType(String fileType) {
    return 'Tipo de arquivo não suportado $fileType';
  }

  @override
  String unsupportedImportFile(String fileName) {
    return 'o fMoney não pode importar \"$fileName\". Use um arquivo CSV, Excel, OFX, QFX, QIF ou PDF.';
  }

  @override
  String updateAvailableMessage(String version, String currentVersion) {
    return 'O fMoney $version está disponível (versão atual: $currentVersion).';
  }

  @override
  String get updateCannotInstallHere =>
      'Esta cópia do fMoney não pode se substituir no local onde está instalada. Baixe a nova versão e substitua esta.';

  @override
  String get updateCheckFailed =>
      'Não foi possível verificar as atualizações. Verifique sua conexão com a internet e tente novamente.';

  @override
  String updateFailed(String error) {
    return 'Não foi possível instalar a atualização: $error';
  }

  @override
  String get useDemoData => 'Usar Dados de Demonstração';

  @override
  String get value => 'Valor';

  @override
  String get versionInformation => 'Informações da Versão';

  @override
  String get versionLabel => 'Versão:';

  @override
  String get viewClosedAccounts => 'Visualizar contas fechadas';

  @override
  String get viewLicenses => 'Visualizar Licenças';

  @override
  String get viewMessageDetails => 'Visualizar detalhes da mensagem';

  @override
  String get viewPromptDetails => 'Visualizar detalhes do prompt';

  @override
  String get warning => 'Atenção';

  @override
  String get welcomeTagline => 'Seu dinheiro, privado e no seu dispositivo.';

  @override
  String get welcomeToFmoney => 'Bem-vindo ao fMoney';

  @override
  String get welcomeToYourAiAccountant => 'Bem-vindo ao seu Contador de IA';

  @override
  String get whoIsGettingYourMoney => 'Quem está recebendo seu dinheiro.';

  @override
  String get xlsxFileContainsNoDataRows => 'O arquivo XLSX não contém linhas de dados.';

  @override
  String get xlsxFileContainsNoValidData => 'O arquivo XLSX não contém dados válidos.';

  @override
  String get xlsxImportCancelled => 'Importação XLSX cancelada.';

  @override
  String get year => 'Ano';

  @override
  String get yearsUnit => 'anos';

  @override
  String get yearUnit => 'ano';

  @override
  String get zoom => 'Zoom';

  @override
  String get zoomActualSize => 'Tamanho real';

  @override
  String get zoomIn => 'Ampliar';

  @override
  String get zoomOut => 'Reduzir';
}
