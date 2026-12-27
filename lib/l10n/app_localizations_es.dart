// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get about => 'Acerca de';

  @override
  String get aboutMenuItem => 'Acerca de...';

  @override
  String get account => 'Cuenta';

  @override
  String get accountNames => 'Nombres de cuentas';

  @override
  String get accounts => 'Cuentas';

  @override
  String get accountsDescription => 'Tus principales activos.';

  @override
  String get activeLabel => 'Activas';

  @override
  String get actualPerMonth => 'Real/M';

  @override
  String get actualPerYear => 'Real/A';

  @override
  String get add => 'Agregar';

  @override
  String get addInvestment => 'Agregar inversión';

  @override
  String get addInvestmentTransaction => 'Agregar transacción de inversión';

  @override
  String get addNewAccount => 'Agregar nueva cuenta';

  @override
  String get addNewAlias => 'Agregar regla de nombre';

  @override
  String get addNewCategory => 'Agregar nueva categoría';

  @override
  String get addNewEvent => 'Agregar nuevo evento';

  @override
  String get addNewTransactions => 'Agregar transacciones';

  @override
  String get addTransactionBetweenTwoAccounts => 'Una transferencia de una de tus cuentas a otra.';

  @override
  String get addTransactionsMenuItem => 'Agregar transacciones...';

  @override
  String aiChangeAddAccount(String name) {
    return 'Agregar la cuenta \"$name\":';
  }

  @override
  String aiChangeAddEvent(String name) {
    return 'Agregar el evento \"$name\":';
  }

  @override
  String aiChangeCreateAlias(String pattern, String payee, String count) {
    return 'Crear la regla de nombre \"$pattern\" para el beneficiario \"$payee\". Transacciones que renombra ($count):';
  }

  @override
  String get aiChangeLinkTransfer => 'Vincular estas dos transacciones como una sola transferencia:';

  @override
  String aiChangeMakeTransfer(String account, String count) {
    return 'Convertir estas transacciones ($count) en transferencias a \"$account\":';
  }

  @override
  String aiChangeMergePayees(String payee, String count) {
    return 'Fusionar estos beneficiarios en \"$payee\" ($count transacciones se mueven):';
  }

  @override
  String aiChangeSetCategory(String category, String count) {
    return 'Poner la categoría \"$category\" en estas transacciones ($count):';
  }

  @override
  String aiChangeUpdateEvent(String name) {
    return 'Cambiar el evento \"$name\":';
  }

  @override
  String get aiConfirmChangePendingNote =>
      'Nada se guarda: el cambio queda pendiente hasta que guarde, y todavía puede descartarlo.';

  @override
  String get aiConfirmChangeTitle => '¿Aplicar el cambio de la IA?';

  @override
  String aiListCaption(String label) {
    return 'IA: $label';
  }

  @override
  String get aiNoMatchingAccountFound => 'No se encontró una cuenta coincidente. Selecciona una cuenta para continuar.';

  @override
  String get aiNoOpenAccountsAvailableForImport => 'No hay cuentas abiertas disponibles para importar.';

  @override
  String get aiPdfNotBankStatement => 'No se detectaron transacciones de estado de cuenta bancario en este PDF.';

  @override
  String get aiReadingPdfStatement => 'Leyendo estado de cuenta PDF...';

  @override
  String aiShowFoundTransactions(String count) {
    return 'Mostrar las $count transacciones encontradas';
  }

  @override
  String get aiStatementAccountFoundLabel => 'Cuenta encontrada';

  @override
  String get aiStatementAccountNotFoundSelectDestinationAccount =>
      'no se encontró en tus cuentas. Selecciona la cuenta de destino.';

  @override
  String get aiStatementBalance => 'Saldo del estado de cuenta';

  @override
  String get aiUnableToReadPdf => 'No se puede leer este archivo PDF.';

  @override
  String get alias => 'Regla de nombre';

  @override
  String get aliases => 'Reglas de nombres';

  @override
  String get aliasPatternAnyCharacter => 'Cualquier carácter';

  @override
  String get aliasPatternAnyText => 'Cualquier texto';

  @override
  String get aliasPatternAnyTextOrNothing => 'Cualquier texto, o nada';

  @override
  String aliasPatternAtLeast(String item, String min) {
    return '$item, $min o más veces';
  }

  @override
  String aliasPatternBetween(String item, String min, String max) {
    return '$item, de $min a $max veces';
  }

  @override
  String aliasPatternCharacterSet(String set) {
    return 'Uno de los caracteres «$set»';
  }

  @override
  String aliasPatternChoice(String number) {
    return 'Opción $number';
  }

  @override
  String aliasPatternChoices(String count) {
    return 'Una de estas $count opciones';
  }

  @override
  String get aliasPatternDigit => 'Un dígito';

  @override
  String get aliasPatternEnd => 'El final del texto';

  @override
  String aliasPatternExactly(String item, String min) {
    return '$item, $min veces';
  }

  @override
  String aliasPatternExactText(String text) {
    return 'Coincide con un texto bancario o nombre de beneficiario igual a «$text», sin distinguir mayúsculas';
  }

  @override
  String get aliasPatternGroup => 'Este grupo';

  @override
  String get aliasPatternIgnoreCase => 'Mayúsculas y minúsculas se tratan igual';

  @override
  String get aliasPatternInvalid => 'No es una expresión regular válida';

  @override
  String get aliasPatternMatchCase => 'Las mayúsculas y minúsculas deben coincidir';

  @override
  String aliasPatternNoBetter(String count) {
    return 'No se encontró un patrón mejor. Este coincide con $count transacciones.';
  }

  @override
  String aliasPatternNotCharacterSet(String set) {
    return 'Un carácter distinto de «$set»';
  }

  @override
  String get aliasPatternNumber => 'Un número (uno o más dígitos)';

  @override
  String aliasPatternOneOrMore(String item) {
    return '$item, una o más veces';
  }

  @override
  String get aliasPatternOptimize => 'Optimizar';

  @override
  String aliasPatternOptional(String item) {
    return '$item, opcional';
  }

  @override
  String aliasPatternOther(String part) {
    return 'El patrón «$part»';
  }

  @override
  String get aliasPatternSpace => 'Un espacio';

  @override
  String get aliasPatternStart => 'El inicio del texto';

  @override
  String aliasPatternSuggested(String count, String current) {
    return 'Patrón sugerido, coincide con $count transacciones (ahora $current):';
  }

  @override
  String aliasPatternText(String text) {
    return 'El texto «$text»';
  }

  @override
  String get aliasPatternUseSuggestion => 'Usar';

  @override
  String get aliasPatternWholeText => 'Debe coincidir con todo el texto bancario o el nombre del beneficiario';

  @override
  String get aliasPatternWordCharacter => 'Una letra, un dígito o un guion bajo';

  @override
  String aliasPatternZeroOrMore(String item) {
    return '$item, cualquier número de veces, o ninguna';
  }

  @override
  String get allLabel => 'Todo';

  @override
  String get allowClaudeDesktop => 'Permitir que Claude Desktop use fMoney';

  @override
  String get allowClaudeDesktopDetails =>
      'Mientras fMoney esté abierto, Claude Desktop puede consultar sus cuentas, transacciones y eventos, y proponer cambios que usted confirma en fMoney. Lo que lee se envía a Anthropic a través de su cuenta de Claude.';

  @override
  String get allTime => 'Todo el tiempo';

  @override
  String get allYourMajorLifeEventsDescription => 'Todos tus principales eventos de vida';

  @override
  String get amount => 'Monto';

  @override
  String get amountIsMatching => 'El importe coincide';

  @override
  String get amountIsOffBy => 'El importe difiere en';

  @override
  String get amountPerUnit => 'Monto por unidad';

  @override
  String get analyzeSpending => 'Analizar gastos';

  @override
  String get appCopyright => '© 2024 fMoney Team. Todos los derechos reservados.';

  @override
  String get appDescription => 'Aplicación gratuita de gestión financiera personal Flutter de código abierto';

  @override
  String get appearance => 'Apariencia';

  @override
  String get append => 'Anexar';

  @override
  String appIsUpToDate(String version) {
    return 'fMoney está actualizado (versión $version).';
  }

  @override
  String get appLongDescription =>
      'Una solución completa de gestión de dinero para seguir gastos, administrar presupuestos y monitorear inversiones.';

  @override
  String get apply => 'Aplicar';

  @override
  String get applyAliasToTransactions => 'Aplicar la regla a las transacciones existentes';

  @override
  String get appName => 'fMoney';

  @override
  String get approveCategory => 'Aprobar categoría';

  @override
  String get appTitle => 'fMoney de VTeam';

  @override
  String get assets => 'Activos';

  @override
  String get assistantApplyCategory => 'Aplicar categoría';

  @override
  String assistantApplyCategoryQuestion(String count) {
    return 'Dar a estas $count transacciones la categoría de abajo. Elija otra si la sugerencia es incorrecta. Los cambios quedan pendientes hasta que guarde.';
  }

  @override
  String assistantApplyFixQuestion(String fix, String count) {
    return '$fix: se modificarán $count elementos. Los cambios quedan pendientes hasta que guarde.';
  }

  @override
  String assistantAssetsAndLoansTab(String count) {
    return 'Activos y préstamos ($count)';
  }

  @override
  String get assistantAttachOne => 'Adjuntar';

  @override
  String get assistantAttachToParent => 'Adjuntar al padre';

  @override
  String get assistantCardBalanceTransferExplanation =>
      'Esta tarjeta aún debe un saldo después de su última transacción, y el primer pago de la tarjeta que la reemplazó paga sus propias compras más exactamente este saldo: el saldo pasó a la nueva tarjeta, pero ninguna transferencia lo registra. Registrar la transferencia salda la tarjeta antigua y completa el primer extracto de la nueva.';

  @override
  String get assistantCardBalanceTransferSummary => 'Saldo pendiente en una tarjeta reemplazada';

  @override
  String get assistantCardPaymentExplanation =>
      'Cada uno de estos pagos es igual al saldo de esta tarjeta poco antes, como lo hace un pago automático del extracto, pero se registró como una transacción normal. La tarjeta nunca lo muestra como pagado, así que su saldo no deja de crecer. Registrados como transferencias a la tarjeta, cada extracto vuelve a quedar saldado.';

  @override
  String get assistantCardPaymentSummary => 'Pagos de tarjeta registrados como transacciones normales';

  @override
  String assistantCategoriesTab(String count) {
    return 'Categorías ($count)';
  }

  @override
  String assistantCategoryTransactionCount(String count) {
    return '$count movimientos';
  }

  @override
  String get assistantChangeTransferAccountOne => 'Cambiar de cuenta';

  @override
  String get assistantChangeTransferAccounts => 'Cambiar a la cuenta correcta';

  @override
  String get assistantChatDesktopOnlyMessage =>
      'Haz preguntas sobre tus finanzas a una IA que funciona en tu propia computadora, así tus datos nunca salen de ella. El chat está disponible en la aplicación de escritorio fMoney para macOS y Windows.';

  @override
  String get assistantChatDesktopOnlyTitle => 'Chatea con una IA en tu computadora';

  @override
  String get assistantChatTab => 'Conversación';

  @override
  String get assistantDanglingTransferExplanation =>
      'Cada una apunta a una transferencia que ya no existe, o que apunta a otra parte, así que las dos cuentas ya no coinciden. Convertirlas en transacciones normales conserva sus importes; después puede categorizarlas o vincularlas de nuevo.';

  @override
  String get assistantDanglingTransferSummary => 'Transferencias a las que les falta su otra mitad';

  @override
  String get assistantDeleteCopies => 'Eliminar las copias';

  @override
  String get assistantDismiss => 'Descartar';

  @override
  String get assistantDuplicateImportExplanation =>
      'Cada una de estas transacciones tiene el mismo identificador bancario y el mismo importe que otra importada unos días antes en la misma cuenta: la misma descarga se importó dos veces. Las copias descuadran el saldo, y los extractos ya no coinciden con los pagos. Eliminar las copias conserva los originales.';

  @override
  String get assistantDuplicateImportSummary => 'Transacciones importadas dos veces';

  @override
  String get assistantGapNotPaidOff => 'Saldo de tarjeta sin pagar';

  @override
  String get assistantGapNoTransactions => 'Ninguna transacción descargada';

  @override
  String get assistantGapNotReconciled => 'Sin conciliar';

  @override
  String assistantGapPeriod(String from, String to) {
    return 'Del $from al $to';
  }

  @override
  String assistantGapStatements(String count) {
    return 'Extractos que faltan: $count';
  }

  @override
  String assistantGapUnpaidStatements(String count) {
    return 'Extractos sin pagar: $count';
  }

  @override
  String assistantInstallOnPlatform(String platform) {
    return 'Instalar en $platform';
  }

  @override
  String get assistantLinkAsTransfers => 'Vincular todo como transferencias';

  @override
  String assistantLinkAsTransfersQuestion(String count) {
    return '¿Vincular estos $count pares como transferencias? Los cambios quedan pendientes hasta que guarde.';
  }

  @override
  String get assistantLinkPair => 'Vincular';

  @override
  String get assistantMakeRegular => 'Convertir en transacciones normales';

  @override
  String get assistantMakeRegularOne => 'Hacer normal';

  @override
  String assistantMisdirectedTransferExplanation(String from, String payee, String to) {
    return 'El extracto de una tarjeta se paga una vez, pero cada uno de estos días $from recibió dos pagos $payee y $to, que suele pagarse el mismo día, ninguno. El pago que coincide con los cargos de $from se queda. El otro no coincide con ninguno, así que muy probablemente pagó $to: cambie su cuenta y ambos saldos quedan correctos.';
  }

  @override
  String assistantMisdirectedTransferKept(String amount) {
    return '$amount coincide con sus cargos: se queda';
  }

  @override
  String assistantMisdirectedTransferMoved(String amount, String account) {
    return '$amount no coincide con ninguno de sus cargos: pertenece a $account';
  }

  @override
  String get assistantMisdirectedTransferSummary => 'Tarjeta pagada dos veces el mismo día';

  @override
  String assistantMisdirectedTransferTwoPayments(String account) {
    return 'Dos pagos a $account';
  }

  @override
  String assistantMoreRows(String count) {
    return 'Y $count más';
  }

  @override
  String get assistantMoveOne => 'Convertir en transferencia…';

  @override
  String get assistantMoveOneQuestion =>
      'Convertir esta transacción en una transferencia a esta cuenta. Los cambios quedan pendientes hasta que guarde.';

  @override
  String get assistantMoveToAccount => 'Convertir en transferencias…';

  @override
  String assistantMoveToAccountQuestion(String count) {
    return 'Convertir estas $count transacciones en transferencias a esta cuenta. Los cambios quedan pendientes hasta que guarde.';
  }

  @override
  String get assistantMoveToAccountTitle => 'Convertir en transferencias';

  @override
  String get assistantNewAccount => 'Cuenta nueva';

  @override
  String get assistantNewAccountName => 'Nombre de la cuenta';

  @override
  String get assistantNoStatementGaps => 'No faltan extractos: los extractos de cada cuenta están al día.';

  @override
  String get assistantNoSuggestions => 'Sin sugerencias: su contabilidad se ve ordenada.';

  @override
  String get assistantParentlessCategoryExplanation =>
      'Sus nombres indican dónde van, por ejemplo Casa:Facturas, pero no tienen padre, así que los informes cuentan cada una como categoría principal aparte. Adjuntarlas crea cualquier padre que falte.';

  @override
  String get assistantParentlessCategorySummary => 'Categorías no adjuntas a su padre';

  @override
  String get assistantRecordBalanceTransfer => 'Registrar la transferencia';

  @override
  String get assistantRecordCardPaymentOne => 'Registrar';

  @override
  String get assistantRecordCardPayments => 'Registrar como pagos de tarjeta';

  @override
  String get assistantSetTypeOne => 'Definir tipo';

  @override
  String get assistantSetTypes => 'Aplicar los tipos sugeridos';

  @override
  String get assistantShowInAccount => 'Mostrar en la cuenta';

  @override
  String get assistantStatementsIntro =>
      'Lo que impide que sus cuentas cuadren con sus extractos. Primero los errores que el Asistente puede corregir, como transacciones importadas dos veces; luego los periodos que ningún extracto bancario cubre, donde un extracto nunca se descargó ni se concilió: descargue los que faltan y luego concílielos.';

  @override
  String assistantStatementsTab(String count) {
    return 'Extractos ($count)';
  }

  @override
  String get assistantSuggestionsIntro =>
      'El Asistente revisa su contabilidad en busca de lo que distorsiona sus informes. Las correcciones son cambios pendientes: nada se guarda hasta que usted guarde.';

  @override
  String assistantTransferSideAdded(String account, String amount) {
    return 'Ninguna transacción coincidente en $account: se añadirá $amount allí';
  }

  @override
  String assistantTransfersTab(String count) {
    return 'Transferencias ($count)';
  }

  @override
  String get assistantUncategorizedExplanation =>
      'Estas transacciones no tienen categoría, pero su beneficiario suele tener esta. El dinero sin categoría falta en sus informes por categoría y en su presupuesto.';

  @override
  String get assistantUncategorizedSummary =>
      'Transacciones sin categoría cuyo beneficiario suele tener esta categoría';

  @override
  String get assistantUnlinkedTransferExplanation =>
      'El mismo importe sale de una cuenta y llega a la otra en pocos días, registrado como dos transacciones separadas. Vinculado como una sola transferencia, queda fuera de sus ingresos y gastos.';

  @override
  String get assistantUnlinkedTransferSummary => 'Pares que parecen una transferencia registrada dos veces';

  @override
  String get assistantUntypedCategoryExplanation =>
      'Las transacciones de estas categorías quedan fuera de los totales de ingresos y gastos y de los presupuestos. El tipo sugerido viene de la categoría padre, o si no, de si el dinero sobre todo entra o sale.';

  @override
  String get assistantUntypedCategorySummary => 'Categorías que no son ni ingreso ni gasto';

  @override
  String get assistantUsualTransferExplanation =>
      'El mismo beneficiario o nota se registraba antes como una transferencia a esta cuenta, pero estas transacciones no. Las que ya tienen categoría repiten además el importe de las transferencias anteriores. Registradas como transferencias, mantienen correctos los saldos de ambas cuentas. Si iba a más de una cuenta, elija la correcta para cada transacción.';

  @override
  String get assistantUsualTransferSummary => 'Transacciones que antes eran transferencias';

  @override
  String get assistantWealthMovementExplanation =>
      'Comprar o vender una casa, un coche o inversiones, o pedir y devolver un préstamo, mueve patrimonio entre lo que posee y lo que debe; no es ingreso ni gasto. Registrado en categorías de ingresos y gastos, infla ambos y oculta su flujo de caja real. Regístrelos como transferencias a una cuenta de activo o de préstamo.';

  @override
  String get assistantWealthMovementSummary => 'Importes grandes que parecen una compra, una venta o un préstamo';

  @override
  String get availableOn => 'Disponible en';

  @override
  String get averageCost => 'Costo promedio';

  @override
  String get averages => 'Promedios';

  @override
  String get avgLabel => 'Prom.: ';

  @override
  String get badDateFormat => 'Formato de fecha incorrecto';

  @override
  String get banks => 'Bancos';

  @override
  String browserFileMissing(String fileName) {
    return '$fileName ya no existe.';
  }

  @override
  String browserOpenDenied(String fileName) {
    return 'El navegador no permitió que fMoney abriera $fileName.';
  }

  @override
  String browserWriteDenied(String fileName) {
    return 'El navegador no permitió que fMoney guardara en $fileName.';
  }

  @override
  String get budget => 'Presupuesto';

  @override
  String get budgetAccuracyActualZero => 'El monto real es cero. No se pueden calcular porcentajes.';

  @override
  String get budgetAccuracyBothZero =>
      'Tanto el monto presupuestado como el real son cero. La precisión no está definida.';

  @override
  String budgetAccuracyPercent(String value) {
    return 'Precisión:    $value%';
  }

  @override
  String get budgetedPerMonth => 'Presup./M';

  @override
  String get budgetedPerYear => 'Presup./A';

  @override
  String budgetVariancePercent(String value) {
    return 'Variación:    $value%';
  }

  @override
  String get budgetVarianceUndefined => 'El monto presupuestado es cero. La variación no está definida.';

  @override
  String get buildNumberLabel => 'Número de compilación:';

  @override
  String get buySellDividend => 'Registrar una operación o un dividendo en una cuenta de inversión.';

  @override
  String get cancel => 'Cancelar';

  @override
  String get cannotMoveCategoryUnderItself =>
      'No se puede mover una categoría debajo de sí misma o de una de sus subcategorías.';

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
    return 'Extracto del $from al $to: cargos $charges, saldo $balance. El pago de $paid del $date difiere en $difference: faltan transacciones o sobran.';
  }

  @override
  String cardStatementPaidSummary(String from, String to, String charges, String balance, String paid, String date) {
    return 'Extracto del $from al $to: cargos $charges, saldo $balance. Pagado $paid el $date.';
  }

  @override
  String cardStatementUnpaidSummary(String from, String to, String charges, String balance) {
    return 'Sin pagar desde el $from: cargos $charges, $balance adeudado al $to.';
  }

  @override
  String get cash => 'Efectivo';

  @override
  String get cashFlow => 'Flujo de caja';

  @override
  String get categories => 'Categorías';

  @override
  String categoriesCount(String count) {
    return '$count categorías';
  }

  @override
  String get categoriesDescription => 'Clasificación de tus transacciones de dinero.';

  @override
  String get category => 'Categoría';

  @override
  String get changeCategory => 'Cambiar categoría';

  @override
  String get changePayee => 'Cambiar beneficiario';

  @override
  String get chart => 'Gráfico';

  @override
  String get chartNet => 'Neto';

  @override
  String get chartUpperSpacer => 'GRÁFICO';

  @override
  String get chartViewBar => 'Barras';

  @override
  String get chartViewPie => 'Circular';

  @override
  String get chatTruncatedSuffix => '\n(...)';

  @override
  String get checkForUpdatesMenuItem => 'Buscar actualizaciones...';

  @override
  String get checkingOllamaStatus => 'Verificando estado de Ollama...';

  @override
  String get chooseColumns => 'Elegir columnas';

  @override
  String get claudeDesktop => 'Acceso de Claude Desktop';

  @override
  String get claudeDesktopConnected => 'Conectado. Reinicie Claude Desktop si está abierto.';

  @override
  String get claudeDesktopSetupFailed =>
      'No se pudo actualizar el archivo de configuración de Claude Desktop; no se modificó.';

  @override
  String get clearConversation => 'Borrar conversación';

  @override
  String get clearConversationQuestion => '¿Borrar toda la conversación? Esta acción no se puede deshacer.';

  @override
  String get clearedBalance => 'Saldo compensado';

  @override
  String get clearFilters => 'Limpiar filtros';

  @override
  String get close => 'Cerrar';

  @override
  String get closedLabel => 'Cerradas';

  @override
  String get closeFile => 'Cerrar archivo';

  @override
  String get closePosition => 'Cerrar posición';

  @override
  String get collectionAccountAliases => 'Alias de cuentas';

  @override
  String get collectionCurrencies => 'Monedas';

  @override
  String get collectionLoanPayments => 'Pagos de préstamo';

  @override
  String get collectionOnlineAccounts => 'Cuentas en línea';

  @override
  String get collectionRentBuildings => 'Edificios de alquiler';

  @override
  String get collectionRentUnits => 'Unidades de alquiler';

  @override
  String get collectionSecurities => 'Valores';

  @override
  String get collectionStockSplits => 'Divisiones de acciones';

  @override
  String get collectionTransactionExtras => 'Extras de transacciones';

  @override
  String columnFilterName(String name) {
    return 'Filtro de columna ($name)';
  }

  @override
  String columnIndex(String index) {
    return 'Columna $index';
  }

  @override
  String get confirm => 'Confirmar';

  @override
  String get connectClaudeDesktop => 'Conectar';

  @override
  String get connectClaudeDesktopDetails =>
      'Agrega fMoney a Claude Desktop y activa el acceso. Luego reinicie Claude Desktop.';

  @override
  String get content => 'Contenido:';

  @override
  String get contentGoesHere => 'El contenido va aquí';

  @override
  String get continueLabel => 'Continuar';

  @override
  String get copiedToClipboard => 'Copiado al portapapeles';

  @override
  String get copyChangesToClipboard => 'Copiar la lista de cambios al portapapeles como texto';

  @override
  String get copyConversation => 'Copiar toda la conversación como texto sin formato';

  @override
  String get copyListToClipboard => 'Copiar lista al portapapeles';

  @override
  String get copyToClipboard => 'Copiar al portapapeles';

  @override
  String couldNotOpenUrl(String url) {
    return 'No se pudo abrir $url';
  }

  @override
  String countSelected(String count) {
    return '$count seleccionado(s)';
  }

  @override
  String countYears(String count) {
    return '$count año(s)';
  }

  @override
  String get createAlias => 'Crear regla de nombre';

  @override
  String get credit => 'Crédito';

  @override
  String get csvFileEmpty => 'El archivo CSV está vacío.';

  @override
  String get csvHeadersAreMissingOrEmpty => 'Los encabezados CSV faltan o están vacíos.';

  @override
  String get csvImportCancelled => 'Importación CSV cancelada.';

  @override
  String get danglingTransfers => 'Transferencias huérfanas';

  @override
  String danglingTransfersFound(String count) {
    return 'Se encontraron $count transferencias huérfanas';
  }

  @override
  String get darkMode => 'Modo oscuro';

  @override
  String get dataPreviewFirst5Rows => 'Vista previa de datos (primeras 5 filas):';

  @override
  String get date => 'Fecha';

  @override
  String get day => 'Día';

  @override
  String get debit => 'Débito';

  @override
  String get delete => 'Eliminar';

  @override
  String deleteBlockedByReferences(String count) {
    return 'No se puede eliminar: todavía lo usan $count registro(s).';
  }

  @override
  String get deleteSelectedItems => 'Eliminar elemento(s) seleccionado(s)';

  @override
  String deleteSelectedItemsQuestion(String count, String items) {
    return '¿Seguro que deseas eliminar los $count $items seleccionados?';
  }

  @override
  String deleteThisItemQuestion(String item) {
    return '¿Seguro que deseas eliminar este $item?';
  }

  @override
  String get description => 'Descripción';

  @override
  String get descriptionPayee => 'Descripción/Beneficiario';

  @override
  String get details => 'Detalles';

  @override
  String get difference => 'Diferencia';

  @override
  String get discardChanges => 'No guardar';

  @override
  String get distribution => 'Distribución';

  @override
  String get dividend => 'Dividendo';

  @override
  String get done => 'Listo';

  @override
  String get download => 'Descargar';

  @override
  String get downloadAsCsvZip => 'Descargar como CSV-ZIP';

  @override
  String get downloadAsSqlite => 'Descargar como SQLite';

  @override
  String downloadingUpdate(String version) {
    return 'Descargando fMoney $version...';
  }

  @override
  String get dropFilesHere => 'Arrastra archivos aquí';

  @override
  String get duplicate => 'Duplicar';

  @override
  String get edit => 'Editar';

  @override
  String editedElapsed(String elapsed) {
    return 'Editado $elapsed';
  }

  @override
  String get editSelectedItems => 'Editar elemento(s) seleccionado(s)';

  @override
  String elapsedElapsed(String elapsed) {
    return 'Transcurrido: $elapsed';
  }

  @override
  String emptyListDueToFilters(String items) {
    return 'Ningún elemento de $items coincide con estos filtros:';
  }

  @override
  String emptyListMessage(String items) {
    return 'Nada que mostrar en $items';
  }

  @override
  String get emptyStateHintNoMatch => 'Pruebe otras palabras o borre los filtros.';

  @override
  String get emptyStateHintNoSelection => 'Seleccione un elemento de la lista para verlo aquí.';

  @override
  String get emptyStateHintNoTransactions => 'Importe un archivo bancario o escríbalas.';

  @override
  String get enableBankingApplicationId => 'ID de la aplicación';

  @override
  String get enableBankingBankName => 'Nombre del banco, como lo muestra Enable Banking (por ejemplo Activo Bank)';

  @override
  String get enableBankingChoosePrivateKey => 'Elegir el archivo de clave privada (.pem)';

  @override
  String get enableBankingConnecting => 'Conectando con tu banco...';

  @override
  String get enableBankingCountry => 'Código de país del banco (por ejemplo PT)';

  @override
  String get enableBankingDownloading => 'Descargando las transacciones de tu banco...';

  @override
  String enableBankingError(String error) {
    return 'Enable Banking no pudo completar la solicitud: $error';
  }

  @override
  String get enableBankingNoAccounts =>
      'El banco no dio acceso a ninguna cuenta. Vincula tus cuentas a la aplicación en el panel de control de Enable Banking y vuelve a intentarlo.';

  @override
  String get enableBankingNoAuthorizationCode =>
      'Esa dirección no tiene código de autorización. Copia la dirección completa a la que te envió el banco.';

  @override
  String get enableBankingNoTransactions =>
      'El banco no devolvió ninguna transacción contabilizada de los últimos 90 días.';

  @override
  String get enableBankingPasteAddress => 'Dirección tras la aprobación';

  @override
  String get enableBankingPasteAddressHelp =>
      'Aprueba el acceso en la página del banco que se abrió en tu navegador. El banco te envía luego a tu URL de redirección: puede que la página no cargue, pero copia la dirección completa de la barra de direcciones y pégala aquí.';

  @override
  String get enableBankingPickAccount => 'Elige la cuenta bancaria que quieres descargar';

  @override
  String get enableBankingPrivateKeyLoaded => 'Clave privada cargada (elige otra vez para reemplazarla)';

  @override
  String get enableBankingRedirectUrl => 'URL de redirección registrada para la aplicación';

  @override
  String get enableBankingSettings => 'Conexión de Enable Banking';

  @override
  String get enableBankingSettingsHelp =>
      '1. Regístrate en [enablebanking.com](https://enablebanking.com/sign-in/) y registra una aplicación de **Production**. Guarda el archivo de clave privada (`.pem`) que se descarga.\n2. Añade una URL de redirección a la aplicación, por ejemplo `https://localhost/`.\n3. Activa la aplicación vinculando tus propias cuentas bancarias.\n4. Completa los campos de abajo con los mismos valores.';

  @override
  String get enableBankingSettingsIncomplete =>
      'Completa todos los campos y elige la clave privada para conectarte a tu banco.';

  @override
  String enterValueFor(String name) {
    return 'Introducir $name';
  }

  @override
  String entriesCount(String count) {
    return '$count entradas';
  }

  @override
  String get error => 'Error';

  @override
  String errorImportingCsvError(String error) {
    return 'Error al importar CSV: $error';
  }

  @override
  String errorImportingXlsxError(String error) {
    return 'Error al importar XLSX: $error';
  }

  @override
  String get errorInvalidResponseFromOllama => 'Error: respuesta inválida de Ollama';

  @override
  String errorWithReason(String reason) {
    return 'Error de IA: $reason';
  }

  @override
  String get event => 'Evento';

  @override
  String get events => 'Eventos';

  @override
  String get eventTolerances => 'Tolerancias de eventos';

  @override
  String get expenseLabel => 'Gasto';

  @override
  String get expensePredictions => 'Predicciones de gastos';

  @override
  String get expenses => 'Gastos';

  @override
  String get failedToExtractTextFromImage => 'No se pudo extraer el texto de la imagen.';

  @override
  String get fieldAccount => 'Cuenta';

  @override
  String get fieldAccountId => 'ID de cuenta';

  @override
  String get fieldAccountIdentifier => 'ID de cuenta';

  @override
  String get fieldAccountIsOpen => 'Cuenta abierta';

  @override
  String get fieldActivity => 'Actividad';

  @override
  String get fieldActivityAmount => 'Importe de la actividad';

  @override
  String get fieldActivityProfit => 'Ganancia de la actividad';

  @override
  String get fieldAddress => 'Dirección';

  @override
  String get fieldAmount => 'Importe';

  @override
  String get fieldAmountNormalized => 'Importe(USD)';

  @override
  String get fieldBalance => 'Saldo';

  @override
  String get fieldBalanceNative => 'SaldoN';

  @override
  String get fieldBalanceNormalized => 'Saldo(USD)';

  @override
  String get fieldBegins => 'Inicio';

  @override
  String get fieldBudget => 'Presupuesto';

  @override
  String get fieldBudgetBalance => 'Saldo del presupuesto';

  @override
  String get fieldBudgetBalanceDate => 'Fecha del saldo presupuestario';

  @override
  String get fieldBudgetedDate => 'Fecha presupuestada';

  @override
  String get fieldBuilding => 'Edificio';

  @override
  String get fieldCategories => 'Categorías';

  @override
  String get fieldCategory => 'Categoría';

  @override
  String get fieldCategoryForInterest => 'Categoría de intereses';

  @override
  String get fieldCategoryForPrincipal => 'Categoría del capital';

  @override
  String get fieldColor => 'Color';

  @override
  String get fieldCommission => 'Comisión';

  @override
  String get fieldCultureCode => 'Código de cultura';

  @override
  String get fieldCurrency => 'Moneda';

  @override
  String get fieldCuspid => 'CUSPID';

  @override
  String get fieldDate => 'Fecha';

  @override
  String get fieldDateReceived => 'Fecha de recepción';

  @override
  String get fieldDates => 'Fechas';

  @override
  String get fieldDenominator => 'Denominador';

  @override
  String get fieldDescription => 'Descripción';

  @override
  String get fieldDividend => 'Dividendo';

  @override
  String get fieldDuration => 'Duración';

  @override
  String get fieldEnds => 'Fin';

  @override
  String get fieldEstimatedValue => 'Valor estimado';

  @override
  String get fieldExpenseInterest => '  Gasto-Intereses';

  @override
  String get fieldExpenseMaintenance => '  Gasto-Mantenimiento';

  @override
  String get fieldExpenseManagement => '  Gasto-Administración';

  @override
  String get fieldExpenseRepair => '  Gasto-Reparaciones';

  @override
  String get fieldExpenses => 'Gastos';

  @override
  String get fieldExpenseTaxes => '  Gasto-Impuestos';

  @override
  String get fieldExpenseTransactionCount => 'G#';

  @override
  String get fieldFees => 'Comisiones';

  @override
  String get fieldFitid => 'FITID';

  @override
  String get fieldFlags => 'Indicadores';

  @override
  String get fieldFrequency => 'Frecuencia';

  @override
  String get fieldHolding => 'Tenencia';

  @override
  String get fieldHoldingsValue => 'Valor de las tenencias';

  @override
  String get fieldHoldingValue => 'Valor de la tenencia';

  @override
  String get fieldIncomeTransactionCount => 'I#';

  @override
  String get fieldInterest => 'Intereses';

  @override
  String get fieldLandValue => 'Valor del terreno';

  @override
  String get fieldLastBalance => 'Último saldo';

  @override
  String get fieldLastPrice => 'Último precio';

  @override
  String get fieldLastRatio => 'Última tasa';

  @override
  String get fieldLastSync => 'Última sincronización';

  @override
  String get fieldLatestPrice => 'Precio más reciente';

  @override
  String get fieldLevel => 'Nivel';

  @override
  String get fieldLoad => 'Comisión de entrada';

  @override
  String get fieldMarkUpDown => 'Recargo/descuento';

  @override
  String get fieldMemo => 'Nota';

  @override
  String get fieldMergeDate => 'Fecha de fusión';

  @override
  String get fieldName => 'Nombre';

  @override
  String get fieldNetValue => 'Valor neto';

  @override
  String get fieldNote => 'Nota';

  @override
  String get fieldNumerator => 'Numerador';

  @override
  String get fieldOfxAccountId => 'ID de cuenta OFX';

  @override
  String get fieldOnlineAccount => 'Cuenta en línea';

  @override
  String get fieldOpeningBalance => 'Saldo inicial';

  @override
  String get fieldOriginalPayee => 'Beneficiario original';

  @override
  String get fieldOwnershipName1 => 'Propietario 1';

  @override
  String get fieldOwnershipName2 => 'Propietario 2';

  @override
  String get fieldOwnershipPercentage1 => 'Participación del propietario 1';

  @override
  String get fieldOwnershipPercentage2 => 'Participación del propietario 2';

  @override
  String get fieldPaidOn => 'Pagado el';

  @override
  String get fieldParentId => 'ID del padre';

  @override
  String get fieldPattern => 'Patrón';

  @override
  String get fieldPatterns => 'Patrones';

  @override
  String get fieldPayee => 'Beneficiario';

  @override
  String get fieldPayeeOrTransfer => 'Beneficiario/Transferencia';

  @override
  String get fieldPayment => 'Pago';

  @override
  String get fieldPeople => 'Personas';

  @override
  String get fieldPrice => 'Precio';

  @override
  String get fieldPriceAdjusted => 'Precio A.D.';

  @override
  String get fieldPrincipal => 'Capital';

  @override
  String get fieldProfit => 'Ganancia';

  @override
  String get fieldPurchasedDate => 'Fecha de compra';

  @override
  String get fieldPurchasedPrice => 'Precio de compra';

  @override
  String get fieldRatePercent => 'Tasa %';

  @override
  String get fieldRatio => 'Tasa';

  @override
  String get fieldReceiverStatus => 'ED';

  @override
  String get fieldRecipientAccount => 'Cuenta del destinatario';

  @override
  String get fieldRecipientMemo => 'Nota del destinatario';

  @override
  String get fieldReconciledDate => 'Fecha de conciliación';

  @override
  String get fieldReconcileWarning => 'Aviso de conciliación';

  @override
  String get fieldRef => 'Ref';

  @override
  String get fieldReference => 'Referencia';

  @override
  String get fieldRentalCategoryForIncome => 'Categoría de ingresos';

  @override
  String get fieldRentalCategoryForInterest => 'Categoría de intereses';

  @override
  String get fieldRentalCategoryForMaintenance => 'Categoría de mantenimiento';

  @override
  String get fieldRentalCategoryForManagement => 'Categoría de administración';

  @override
  String get fieldRentalCategoryForRepairs => 'Categoría de reparaciones';

  @override
  String get fieldRentalCategoryForTaxes => 'Categoría de impuestos';

  @override
  String get fieldRenter => 'Inquilino';

  @override
  String get fieldRevenue => 'Ingresos';

  @override
  String get fieldSalesTax => 'Impuesto sobre ventas';

  @override
  String get fieldSecurity => 'Valor';

  @override
  String get fieldSender => 'Remitente';

  @override
  String get fieldSenderMemo => 'Nota del remitente';

  @override
  String get fieldSenderStatus => 'EE';

  @override
  String get fieldSentOn => 'Enviado el';

  @override
  String get fieldSplit => 'División';

  @override
  String get fieldStatus => 'Estado';

  @override
  String get fieldStockValue => 'Valor de las acciones';

  @override
  String get fieldSum => 'Suma';

  @override
  String get fieldSumRollup => 'Suma~';

  @override
  String get fieldSymbol => 'Símbolo';

  @override
  String get fieldSyncGuid => 'GUID de sincronización';

  @override
  String get fieldTaxable => 'Gravable';

  @override
  String get fieldTaxableUpper => 'GRAVABLE';

  @override
  String get fieldTaxDate => 'Fecha fiscal';

  @override
  String get fieldTaxes => 'Impuestos';

  @override
  String get fieldTaxRefNum => 'Ref. fiscal';

  @override
  String get fieldTaxYear => 'Año fiscal';

  @override
  String get fieldTrades => 'Operaciones';

  @override
  String get fieldTradeType => 'Tipo de operación';

  @override
  String get fieldTransaction => 'Transacción';

  @override
  String get fieldTransactionCount => '#T';

  @override
  String get fieldTransactionCountRollup => '#T~';

  @override
  String get fieldTransactions => 'Transacciones';

  @override
  String get fieldTransfer => 'Transferencia';

  @override
  String get fieldTransferSplit => 'División de la transferencia';

  @override
  String get fieldTroubleshoot => 'Diagnóstico';

  @override
  String get fieldType => 'Tipo';

  @override
  String get fieldUnits => 'Unidades';

  @override
  String get fieldUnitsAdjusted => 'Unidades A.D.';

  @override
  String get fieldUpdated => 'Actualizado';

  @override
  String get fieldWebSite => 'Sitio web';

  @override
  String get fieldWithholding => 'Retención';

  @override
  String fileChangedOnDisk(String fileName) {
    return '$fileName fue modificado por otra aplicación desde que se abrió. Use Guardar como para guardar sus cambios en un archivo nuevo.';
  }

  @override
  String get fileLocationMenuItem => 'Ubicación del archivo...';

  @override
  String get fileLocationNotSupportedOnMobile =>
      'Abrir la ubicación del archivo solo está disponible en plataformas de escritorio.';

  @override
  String get fileMenuTooltip => 'Menú de archivo';

  @override
  String fileNoLongerExists(String fileName) {
    return '$fileName ya no existe. Use Guardar como para guardar sus cambios en un archivo nuevo.';
  }

  @override
  String get filter => 'Filtro';

  @override
  String get findMissingTransfers => 'Encontrar transferencias faltantes';

  @override
  String get findSimilarPayees => 'Buscar beneficiarios similares';

  @override
  String get finish => 'Finalizar';

  @override
  String get fmoney => 'fMoney';

  @override
  String get forAccessingTwelveData => 'para acceder a https://twelvedata.com';

  @override
  String get forSpacer => ' para ';

  @override
  String get freeStyle => 'Libre';

  @override
  String get fromAccount => 'Desde cuenta';

  @override
  String get fromCategory => 'De categoría';

  @override
  String get fromPayee => 'De beneficiario';

  @override
  String get fullPromptSentToAi => 'Prompt completo enviado a la IA';

  @override
  String get general => 'Ajustes generales';

  @override
  String get getLatestPrice => 'Obtener último precio';

  @override
  String get hideClosedAccounts => 'Ocultar cuentas cerradas';

  @override
  String importedTransactionsIntoAccount(String count, String account) {
    return 'Importado - $count transacciones en \"$account\"';
  }

  @override
  String importFileHasMultipleAccounts(String fileType, String count) {
    return 'Este archivo $fileType contiene transacciones de $count cuentas. Exporte un archivo por cuenta e impórtelos por separado.';
  }

  @override
  String importFileType(String fileType) {
    return 'Importar $fileType';
  }

  @override
  String get importFromBank => 'Descargar de mi banco';

  @override
  String get importFromBankDescription =>
      'Descargar los últimos 90 días de transacciones de un banco europeo, con tu propia aplicación gratuita de Enable Banking.';

  @override
  String get importFromQfxQifXlsxCsvDescription =>
      'Un extracto o una exportación de tu banco. Los formatos CSV, Excel, OFX, QFX, QIF y PDF se reconocen automáticamente.';

  @override
  String get importFromQfxQifXlsxCsvFile => 'Importar un archivo';

  @override
  String get importInvalidNumberEntered => 'Introduzca números válidos antes de registrar.';

  @override
  String importNoMatchingAccountsWithId(String fileType, String id) {
    return 'Importar - No hay cuentas \"$fileType\" con ID \"$id\"';
  }

  @override
  String importRowsParsedAndSkipped(String fileType, String imported, String skipped) {
    return 'La importación $fileType procesó $imported entradas y omitió $skipped filas ilegibles.';
  }

  @override
  String get importTransactions => 'Agregar transacciones';

  @override
  String get importTransactionToAccount => 'Importar transacción a cuenta';

  @override
  String importUnableToReadFile(String error) {
    return 'No se puede leer el archivo: $error';
  }

  @override
  String get importWord => 'Importar';

  @override
  String get includeAssetAccounts => 'Incluir cuentas de activos';

  @override
  String get includeClosedAccountsInFinder => 'Incluir cuentas cerradas';

  @override
  String get incomeLabel => 'Ingreso';

  @override
  String get incomes => 'Ingresos';

  @override
  String get info => 'Información';

  @override
  String get installAndRestart => 'Instalar y reiniciar';

  @override
  String get installAppMenuItem => 'Instalar aplicación...';

  @override
  String get installOllamaNow => 'Instalar Ollama ahora';

  @override
  String get interest => 'Interés';

  @override
  String get investment => 'Inversión';

  @override
  String get investments => 'Inversiones';

  @override
  String get investmentTransaction => 'Compra, venta o dividendo';

  @override
  String get investmentType => 'Tipo de inversión';

  @override
  String get item => 'Elemento';

  @override
  String get keepAllTransactionsToTheirCurrentCategories =>
      'Mantener todas las transacciones en sus categorías actuales';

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
  String get largestTransactions => 'Transacciones más grandes';

  @override
  String get lastReconciled => 'Última conciliación';

  @override
  String get later => 'Más tarde';

  @override
  String get licenses => 'Licencias';

  @override
  String get licensesDescription =>
      'fMoney está construido con software de código abierto. Consulta las licencias de todos los paquetes utilizados en esta aplicación.';

  @override
  String get lifeTimePnl => 'Ganancias y pérdidas acumuladas';

  @override
  String get list => 'Lista';

  @override
  String get loanPayment => 'Pago de préstamo';

  @override
  String get loss => 'Pérdida';

  @override
  String get maintenance => 'Mantenimiento';

  @override
  String get management => 'Gestión';

  @override
  String get manualBulkTextInput => 'Pegar o escribir transacciones';

  @override
  String get manualBulkTextInputDescription =>
      'Copia las fechas, descripciones e importes de tu extracto en línea y luego pégalos.';

  @override
  String get marketPrice => 'Precio de mercado';

  @override
  String get matchingTransaction => 'Transacciones coincidentes encontradas';

  @override
  String get maxLabel => 'Máx: ';

  @override
  String get memo => 'Nota';

  @override
  String get menuFile => 'Archivo';

  @override
  String get menuView => 'Visualización';

  @override
  String get menuWindow => 'Ventana';

  @override
  String get merge => 'Combinar';

  @override
  String get mergeItems => 'Combinar elemento(s)';

  @override
  String mergeTransactionsCount(String count) {
    return 'Combinar $count transacciones';
  }

  @override
  String mergeTransactionsIntoCategory(String from, String to) {
    return 'Usa esta opción para combinar transacciones de \"$from\" en \"$to\".';
  }

  @override
  String get messageDetails => 'Detalles del mensaje';

  @override
  String get minLabel => 'Mín: ';

  @override
  String get missingTransfer => 'Transferencia faltante';

  @override
  String get month => 'Mes';

  @override
  String get monthlyActual => 'Real mensual';

  @override
  String get monthlyBudgeted => 'Presupuestado mensual';

  @override
  String get moveCategory => 'Mover categoría';

  @override
  String moveCategoryAsChild(String from, String to) {
    return 'Usa esta opción para mover \"$from\" como categoría hija de \"$to\".';
  }

  @override
  String multipleSelectionCount(String count) {
    return 'Selección múltiple.($count)';
  }

  @override
  String get mutationAdded => 'agregado';

  @override
  String get mutationDeleted => 'eliminado';

  @override
  String get mutationModified => 'modificado';

  @override
  String get navAccounts => 'Cuentas';

  @override
  String get navAccountsTooltip => 'Tus cuentas bancarias, tarjetas de crédito, préstamos e inversiones';

  @override
  String get navAliases => 'Reglas de nombres';

  @override
  String get navAliasesTooltip => 'Reglas que convierten el texto del banco en un nombre de beneficiario';

  @override
  String get navAssistant => 'Asistente';

  @override
  String get navAssistantTooltip => 'Revisa tu contabilidad y sugiere correcciones';

  @override
  String get navCashflow => 'Flujo de caja';

  @override
  String get navCashflowTooltip => 'De dónde viene tu dinero y a dónde va';

  @override
  String get navCategories => 'Categorías';

  @override
  String get navCategoriesTooltip => 'Grupos como Supermercado o Salario que ordenan tu dinero';

  @override
  String get navEvents => 'Eventos';

  @override
  String get navEventsTooltip => 'Tus eventos de vida';

  @override
  String get navInvestments => 'Inversiones';

  @override
  String get navInvestmentsTooltip => 'Compras, ventas y dividendos';

  @override
  String get navPayees => 'Beneficiarios';

  @override
  String get navPayeesTooltip => 'Las personas y empresas a las que pagas o que te pagan';

  @override
  String get navRentals => 'Alquileres';

  @override
  String get navRentalsDetails =>
      'Mostrar la vista Alquileres, para seguir los ingresos y gastos de las propiedades que alquila.';

  @override
  String get navRentalsTooltip => 'Ingresos y gastos de tus propiedades de alquiler';

  @override
  String get navStocks => 'Acciones';

  @override
  String get navStocksTooltip => 'Tus acciones y fondos, con sus precios';

  @override
  String get navTransactions => 'Transacciones';

  @override
  String get navTransactionsTooltip => 'Todas las transacciones de todas tus cuentas';

  @override
  String get navTransfers => 'Transferencias';

  @override
  String get navTransfersTooltip => 'Dinero movido entre tus propias cuentas';

  @override
  String get networth => 'Patrimonio neto';

  @override
  String get never => 'Nunca';

  @override
  String get newBankAccount => 'Nueva cuenta bancaria';

  @override
  String get newFile => 'Nuevo archivo...';

  @override
  String newItemLabel(String item) {
    return 'Nuevo $item';
  }

  @override
  String get newMenuItem => 'Nuevo';

  @override
  String get noAccounts => 'Ninguna cuenta';

  @override
  String get noAccountSelected => 'Ninguna cuenta seleccionada';

  @override
  String get noBudgetIncomeCategoryFound => 'No se encontró categoría de ingresos en el presupuesto';

  @override
  String get noDataRowsToPreview => 'No hay filas de datos para previsualizar.';

  @override
  String get noDataToDisplay => 'Sin datos para mostrar';

  @override
  String get noDateRangeYet => 'Aún sin rango de fechas';

  @override
  String noFieldsFoundForItem(String item) {
    return 'No se encontraron campos para $item';
  }

  @override
  String get noImageFoundInClipboard => 'No hay ninguna imagen en el portapapeles.';

  @override
  String get noItems => 'Sin elementos';

  @override
  String get noItemSelected => 'Ningún elemento seleccionado';

  @override
  String get noItemsToDelete => 'No hay elementos para eliminar';

  @override
  String noItemsWereTitle(String title) {
    return 'Ningún elemento fue $title';
  }

  @override
  String get noMatchingAliases => 'Ninguna regla de nombre coincide con las transacciones seleccionadas';

  @override
  String get noMatchingTransactions => 'No hay transacciones coincidentes';

  @override
  String get noneLabel => 'Ninguno';

  @override
  String noneWithTitle(String title) {
    return 'Ninguno $title';
  }

  @override
  String get noPicker => 'sin selector';

  @override
  String get noRelatedTransactions => 'Sin transacciones relacionadas';

  @override
  String get noRowsFoundWith3OrMoreColumns => 'No se encontraron filas con 3 o más columnas.';

  @override
  String get noSecuritySelected => 'Ningún valor seleccionado';

  @override
  String get noSheetXmlFoundInXlsxFile => 'No se encontró XML de hoja en el archivo XLSX.';

  @override
  String get noSimilarPayeesFound => 'No se encontraron beneficiarios similares';

  @override
  String get noStockSelected => 'Ninguna acción seleccionada';

  @override
  String get notFound => '- no encontrado -';

  @override
  String get nothingToImport => 'Nada para importar';

  @override
  String get noTransactions => 'Sin transacciones';

  @override
  String get noValidEntriesFoundInCsvToImport => 'No se encontraron entradas válidas en el CSV para importar.';

  @override
  String get noValidEntriesFoundInXlsxToImport => 'No se encontraron entradas válidas en el XLSX para importar.';

  @override
  String get ocr => 'OCR';

  @override
  String get ollamaAiAssistant => 'Asistente IA Ollama';

  @override
  String get ollamaIsRequiredToUseTheAiAssistantClickBelowToInstallIt =>
      'Se requiere Ollama para usar el asistente de IA. Haz clic abajo para instalarlo.';

  @override
  String get openFile => 'Abrir archivo...';

  @override
  String get openMenuItem => 'Abrir...';

  @override
  String get optional => 'opcional';

  @override
  String get orChangeToCategory => 'o cambiar a categoría';

  @override
  String get packageNameLabel => 'Nombre del paquete:';

  @override
  String get payee => 'Beneficiario';

  @override
  String get payeeAliasesDescription => 'Reglas que convierten el texto del banco en un nombre de beneficiario.';

  @override
  String get payeeMatch => 'Coincidencia de beneficiario';

  @override
  String get payees => 'Beneficiarios';

  @override
  String payeesSimilarTo(String payee) {
    return 'Beneficiarios similares a \"$payee\"';
  }

  @override
  String get pendingChanges => 'Cambios sin guardar';

  @override
  String get pickAccountToImportTo => 'Elige cuenta para importar';

  @override
  String pickDifferentCategoryThan(String category) {
    return 'Elige una categoría diferente de \"$category\".';
  }

  @override
  String get platformAndroid => 'Android';

  @override
  String get platformDesktop64bitSoftware => 'Software de escritorio de 64 bits.';

  @override
  String get platformDesktopIntelSiliconSoftware => 'Software de escritorio para Intel y Silicon.';

  @override
  String get platformDesktopSoftware => 'Software de escritorio.';

  @override
  String get platformIos => 'iOS';

  @override
  String get platformLinux => 'Linux';

  @override
  String get platformMacos => 'macOS';

  @override
  String get platformMobileComingSoon =>
      'Próximamente. Los desarrolladores pueden compilarla desde el código fuente en GitHub.';

  @override
  String get platformRunOnAnyOsWithMostBrowsers => 'Funciona en cualquier SO con la mayoría de navegadores.';

  @override
  String get platformWebBrowser => 'Navegador web';

  @override
  String get platformWindows => 'Windows';

  @override
  String get pleaseMapAllFieldsDateDescriptionAmount => 'Por favor mapea todos los campos (Fecha, Descripción, Monto).';

  @override
  String get pleaseSelectDifferentAccounts => 'Por favor selecciona cuentas diferentes';

  @override
  String get pnl => 'Ganancias y pérdidas';

  @override
  String get policy => 'Política';

  @override
  String get possibleTransferMatches => 'Posibles coincidencias de transferencias';

  @override
  String get preview => 'Vista previa';

  @override
  String get price => 'Precio';

  @override
  String get privacyPolicy => 'Política de privacidad';

  @override
  String get privacyPolicyMarkdown =>
      '# Política de privacidad de la aplicación fMoney\n\n## 1. No se recopila información:\nfMoney no recopila ninguna información personal de sus usuarios. No requerimos que los usuarios proporcionen datos personales como nombre, dirección de correo electrónico u otra información identificativa.\n\n## 2. Uso de la información:\nComo no recopilamos información personal, no usamos ni compartimos información sobre nuestros usuarios.\n\n## 3. No se registran datos:\nfMoney no registra ningún dato de sus usuarios.\n\n## 4. Contacto:\nSi tienes preguntas o sugerencias sobre nuestra política de privacidad, no dudes en contactarnos en questions@vteam.com.\n\n_________________\n\n\nAl usar fMoney, aceptas esta política de privacidad. Si no estás de acuerdo con esta política, no utilices nuestra aplicación. El uso continuado de la aplicación después de publicar cambios en esta política se considerará como aceptación de dichos cambios.\n';

  @override
  String get profit => 'Ganancia';

  @override
  String get propertiesToRentDescription => 'Propiedades para alquilar.';

  @override
  String get quantity => 'Cantidad';

  @override
  String questionsQuestioncountTokensTokencount(String questionCount, String tokenCount) {
    return 'Preguntas: $questionCount | Tokens: $tokenCount';
  }

  @override
  String get range => 'Rango';

  @override
  String get readLess => 'Leer menos';

  @override
  String get readMore => 'Leer más';

  @override
  String get rebalanceMenuItem => 'Recalcular saldos';

  @override
  String get receiver => 'Receptor';

  @override
  String get reconcileAllMatches => 'Todo coincide con el saldo hasta la fecha del extracto: marque todo y finalice.';

  @override
  String get reconcileAllToDate => 'Todo hasta hoy';

  @override
  String get reconcileClearAll => 'Marcar todo';

  @override
  String get reconciledBalance => 'Saldo conciliado';

  @override
  String get reconciledStatusLocked => 'El estado de una transacción conciliada no se puede cambiar.';

  @override
  String reconciledTransactionsCount(String count) {
    return '$count transacciones conciliadas';
  }

  @override
  String get reconcileFinishAndNext => 'Finalizar y siguiente';

  @override
  String get reconcileInstructions => 'Marque con C cada transacción del extracto hasta que la diferencia sea cero.';

  @override
  String get reconcileNextStatement => 'Próximo extracto';

  @override
  String get reconcileUndoClearAll => 'Deshacer marcar todo';

  @override
  String get reconcileWithStatement => 'Conciliar con un extracto';

  @override
  String get recordATransferBetweenTwoAccounts => 'Convertir como transferencia';

  @override
  String get recordTransfer => 'Mover dinero entre cuentas';

  @override
  String get recurring => 'Recurrente';

  @override
  String get refreshList => 'Actualizar lista';

  @override
  String get refreshPrice => 'Actualizar precio';

  @override
  String get rental => 'Alquiler';

  @override
  String get rentalPropertyNotFound => 'Propiedad de alquiler no encontrada';

  @override
  String get rentals => 'Alquileres';

  @override
  String get renters => 'Inquilinos';

  @override
  String get repairs => 'Reparaciones';

  @override
  String get requestWasCancelled => 'La solicitud fue cancelada.';

  @override
  String rowIndex(String index) {
    return 'Fila $index';
  }

  @override
  String get runOllama => 'Ejecutar Ollama';

  @override
  String get sankey => 'Flujo de dinero';

  @override
  String get sankeyAllCategories => 'Todas las categorías';

  @override
  String get sankeyAveragePerMonth => 'Por mes';

  @override
  String get sankeyAveragePerYear => 'Por año';

  @override
  String get sankeyBankAndCash => 'Banco y efectivo';

  @override
  String get sankeyChangeVsPrevious => 'vs período anterior';

  @override
  String sankeyCoverage(String percent) {
    return '$percent del dinero movido está categorizado';
  }

  @override
  String get sankeyDebtPaydown => 'Pago de deudas';

  @override
  String get sankeyEarnedIncome => 'Ingresos ganados';

  @override
  String get sankeyHint =>
      'Haga clic en una categoría para ver sus subcategorías, doble clic para ver sus transacciones';

  @override
  String get sankeyInvestmentIncome => 'Ingresos de inversión';

  @override
  String get sankeyMoneyIn => 'Entradas';

  @override
  String get sankeyMoneyOut => 'Salidas';

  @override
  String sankeyOfIncome(String percent) {
    return '$percent de los ingresos';
  }

  @override
  String sankeyOther(String count) {
    return 'Otros ($count)';
  }

  @override
  String get sankeyOverspent => 'Gasto excesivo';

  @override
  String get sankeySaved => 'Ahorrado';

  @override
  String get sankeyShare => 'Proporción';

  @override
  String get sankeyUncategorized => 'Sin categoría';

  @override
  String get sankeyUntrackedTransfers => 'Transferencias no registradas';

  @override
  String get save => 'Guardar';

  @override
  String get saveAs => 'Guardar como...';

  @override
  String get saveAsCsvZip => 'Guardar como CSV-ZIP...';

  @override
  String get saveAsSqlite => 'Guardar como SQLite...';

  @override
  String get savingFile => 'Guardando…';

  @override
  String get savingLabel => 'Ahorro';

  @override
  String get searchForPayee => 'Buscar beneficiario';

  @override
  String securitySymbolInvalid(String symbol) {
    return 'El símbolo \"$symbol\" no es válido';
  }

  @override
  String selectAllCount(String count) {
    return 'Seleccionar todo $count';
  }

  @override
  String get selectARentalPropertyToSeeItsPL =>
      'Selecciona una propiedad de alquiler para ver sus ganancias y pérdidas';

  @override
  String get selectCategory => 'Seleccionar una categoría';

  @override
  String get selectColumn => 'Seleccionar columna';

  @override
  String get selectDate => 'Seleccionar fecha';

  @override
  String get selectHeaderRow => 'Seleccionar fila de encabezado';

  @override
  String get selectTheRowThatContainsTheColumnHeadersAutomaticallySelectedBasedOnContent =>
      'Selecciona la fila que contiene los encabezados de columna (seleccionada automáticamente según el contenido):';

  @override
  String get selectValidAccounts => 'Selecciona cuentas válidas.';

  @override
  String get send => 'Enviar';

  @override
  String get sender => 'Emisor';

  @override
  String get setApiKey => 'Establecer clave API';

  @override
  String get settings => 'Configuración';

  @override
  String get settingsMenuItem => 'Configuración...';

  @override
  String get setUpClaudeDesktop => 'Configurar Claude Desktop';

  @override
  String get shares => 'Acciones';

  @override
  String get shortcutZoomDecrease => 'Comando/Ctrl -';

  @override
  String get shortcutZoomIncrease => 'Comando/Ctrl +';

  @override
  String get shortcutZoomReset => 'Comando/Ctrl 0';

  @override
  String get showEveryPattern => 'Mostrar todos los patrones';

  @override
  String showingFirstMaxrowsOfRowcountEligibleRows(String maxRows, String rowCount) {
    return 'Mostrando las primeras $maxRows de $rowCount filas elegibles';
  }

  @override
  String showingRowcountEligibleRowsExcludedRowsWith3Columns(String rowCount) {
    return 'Mostrando $rowCount filas elegibles (excluidas filas con < 3 columnas)';
  }

  @override
  String get showList => 'Mostrar lista';

  @override
  String get showOneRowPerPayee => 'Mostrar una fila por beneficiario';

  @override
  String get showPayeeTransactions => 'Mostrar las transacciones de este beneficiario';

  @override
  String get sidePanelExpandCollapseTooltip => 'Expandir/contraer panel';

  @override
  String get skippingDuplicate => ' Omitiendo duplicado ';

  @override
  String get smallScreenContentGoesHere => 'El contenido de pantalla pequeña va aquí';

  @override
  String get split => 'División';

  @override
  String splitRatio(String numerator, String denominator) {
    return '$numerator por $denominator';
  }

  @override
  String get splits => 'Desdoblamientos';

  @override
  String get start => 'Comenzar';

  @override
  String get statementDate => 'Fecha del extracto';

  @override
  String get stock => 'Acción';

  @override
  String get stocks => 'Acciones';

  @override
  String get stocksTrackingDescription => 'Seguimiento de acciones.';

  @override
  String get stop => 'Detener';

  @override
  String get success => 'Éxito';

  @override
  String get suggestion => 'Sugerencia';

  @override
  String get switchView => 'Cambiar de vista';

  @override
  String get symbol => 'Símbolo';

  @override
  String get taxes => 'Impuestos';

  @override
  String get themeColor => 'Color del tema';

  @override
  String get themeColorBlue => 'Azul';

  @override
  String get themeColorGreen => 'Verde';

  @override
  String get themeColorOrange => 'Naranja';

  @override
  String get themeColorPink => 'Rosa';

  @override
  String get themeColorPurple => 'Púrpura';

  @override
  String get themeColorTeal => 'Verde azulado';

  @override
  String get themeColorYellow => 'Amarillo';

  @override
  String get thinking => 'Pensando...';

  @override
  String get timeline => 'Línea de tiempo';

  @override
  String timestampTimestamp(String timestamp) {
    return 'Marca de tiempo: $timestamp';
  }

  @override
  String get toAccount => 'A cuenta';

  @override
  String get toCategory => 'A categoría';

  @override
  String get toggleBrightness => 'Cambiar brillo';

  @override
  String get toPayee => 'A beneficiario';

  @override
  String get total => 'Total';

  @override
  String get totalTransactionAmount => 'Monto total de la transacción';

  @override
  String get trackYourStockPortfolioDescription => 'Sigue tu cartera de acciones.';

  @override
  String get transaction => 'Transacción';

  @override
  String get transactions => 'Transacciones';

  @override
  String transactionsAddedCount(String count) {
    return '$count transacciones agregadas';
  }

  @override
  String transactionsAveraging(String count) {
    return '$count transacciones en promedio';
  }

  @override
  String get transactionsDescription => 'Detalla las acciones de tus cuentas.';

  @override
  String transactionsFoundInFileToImport(String count, String fileType, String account) {
    return '$count transacciones encontradas en el archivo $fileType, para importar en \"$account\"';
  }

  @override
  String get transactionSplit => 'División de transacción';

  @override
  String transactionsUpdatedCount(String count) {
    return '$count transacciones actualizadas';
  }

  @override
  String get transfer => 'Transferencia';

  @override
  String get transfers => 'Transferencias';

  @override
  String get transfersBetweenAccountsDescription => 'Transferencias entre cuentas.';

  @override
  String transferScanSummary(String candidates, String accounts) {
    return 'Se encontraron $candidates posibles transferencias en $accounts transacciones';
  }

  @override
  String get trend => 'Tendencia';

  @override
  String unableToOpenFile(String fileName) {
    return 'No se puede abrir $fileName';
  }

  @override
  String get units => 'Unidades';

  @override
  String get unknown => 'Desconocido';

  @override
  String get unsavedChanges => 'Cambios sin guardar';

  @override
  String unsavedChangesDownloadMessage(String count) {
    return 'Tiene $count cambios sin guardar. ¿Descargar una copia del archivo con ellos antes de continuar?';
  }

  @override
  String unsavedChangesMessage(String count) {
    return 'Tiene $count cambios sin guardar. ¿Guardarlos antes de continuar?';
  }

  @override
  String unselectAllCount(String count) {
    return 'Deseleccionar todo $count';
  }

  @override
  String unsupportedFileType(String fileType) {
    return 'Tipo de archivo no compatible: $fileType';
  }

  @override
  String unsupportedImportFile(String fileName) {
    return 'fMoney no puede importar \"$fileName\". Usa un archivo CSV, Excel, OFX, QFX, QIF o PDF.';
  }

  @override
  String updateAvailableMessage(String version, String currentVersion) {
    return 'fMoney $version está disponible (versión actual: $currentVersion).';
  }

  @override
  String get updateCannotInstallHere =>
      'Esta copia de fMoney no puede reemplazarse donde está instalada. Descargue la nueva versión y reemplace esta.';

  @override
  String get updateCheckFailed =>
      'No se pudieron buscar actualizaciones. Compruebe su conexión a Internet y vuelva a intentarlo.';

  @override
  String updateFailed(String error) {
    return 'No se pudo instalar la actualización: $error';
  }

  @override
  String get useDemoData => 'Usar datos de demostración';

  @override
  String get value => 'Valor';

  @override
  String get versionInformation => 'Información de Versión';

  @override
  String get versionLabel => 'Versión de la app:';

  @override
  String get viewClosedAccounts => 'Ver cuentas cerradas';

  @override
  String get viewLicenses => 'Ver Licencias';

  @override
  String get viewMessageDetails => 'Ver detalles del mensaje';

  @override
  String get viewPromptDetails => 'Ver detalles del prompt';

  @override
  String get warning => 'Advertencia';

  @override
  String get welcomeTagline => 'Tu dinero, privado y en tu dispositivo.';

  @override
  String get welcomeToFmoney => 'Bienvenido a fMoney';

  @override
  String get welcomeToYourAiAccountant => 'Bienvenido a tu contador con IA';

  @override
  String get whoIsGettingYourMoney => 'Quién recibe tu dinero.';

  @override
  String get xlsxFileContainsNoDataRows => 'El archivo XLSX no contiene filas de datos.';

  @override
  String get xlsxFileContainsNoValidData => 'El archivo XLSX no contiene datos válidos.';

  @override
  String get xlsxImportCancelled => 'Importación XLSX cancelada.';

  @override
  String get year => 'Año';

  @override
  String get yearsUnit => 'años';

  @override
  String get yearUnit => 'año';

  @override
  String get zoom => 'Zoom';

  @override
  String get zoomActualSize => 'Tamaño real';

  @override
  String get zoomIn => 'Ampliar';

  @override
  String get zoomOut => 'Reducir';
}
