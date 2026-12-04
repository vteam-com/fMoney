import 'package:money/data/models/ranges_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/presentation/entity_widgets/account_widgets_helper.dart';
import 'package:money/views/imports/shared/import_duplicate_helper.dart';
import 'package:money/views/imports/shared/transactions_import_list_preview_widget.dart';
import 'package:money/widgets/columns/columns_input_widget.dart';
import 'package:money/widgets/columns/value_parser.dart';
import 'package:money/widgets/columns/value_quality.dart';
import 'package:money/widgets/components/my_segment_widget.dart';
import 'package:money/widgets/pickers/account_picker_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/theme_custom_model.dart';
import 'package:money/widgets/widgets_domain/widget_from_data.dart';

const double _panelWidth = 800.0;
const int _listPreviewFlex = 2;
const int _unsetId = -1;
const int _currencyFormatNative = 0;
const int _currencyFormatUsd = 1;

/// A whole US amount (1,234.56 or 1234.56): it must not start or end inside a longer number, so the
/// "1.23" in the European "1.234,56" does not count.
final RegExp _usAmountPattern = RegExp(r'(?<![\d.,])(?:\d{1,3}(?:,\d{3})+|\d+)\.\d{2}(?![\d]|[.,]\d)');

/// A whole European amount (1.234,56 or 1234,56), bounded like [_usAmountPattern].
final RegExp _europeanAmountPattern = RegExp(r'(?<![\d.,])(?:\d{1,3}(?:\.\d{3})+|\d+),\d{2}(?![\d]|[.,]\d)');

/// use for free style text to transaction import
class ImportTransactionsPanel extends StatefulWidget {
  const ImportTransactionsPanel({
    required this.account,
    required this.inputText,
    required this.onAccountChanged,
    required this.onTransactionsFound,
    this.preferredCurrencyCode,
    super.key,
  });
  final Account account;
  final String inputText;
  final void Function(Account accountSelected) onAccountChanged;
  final void Function(ValuesParser parser) onTransactionsFound;

  /// Optional ISO-4217 currency code used to initialize the import amount format toggle.
  final String? preferredCurrencyCode;
  @override
  State<ImportTransactionsPanel> createState() => _ImportTransactionsPanelState();
}

/// State for import transactions panel.
class _ImportTransactionsPanelState extends State<ImportTransactionsPanel> {
  late Account _account;
  bool _allowCurrencyAutoDetection = true;
  final List<String> _possibleDateFormats = <String>[
    // Dash
    'yyyy-MM-dd',
    'yy-MM-dd',
    'yyyy-dd-MM',
    'yy-dd-MM',
    'MM-dd-yyyy',
    'MM-dd-yy',
    'dd-MM-yyyy',
    'dd-MM-yy',
    // Slash
    'yyyy/MM/dd',
    'yy/MM/dd',
    'yyyy/dd/MM',
    'yy/dd/MM',
    'MM/dd/yyyy',
    'MM/dd/yy',
    'dd/MM/yyyy',
    'dd/MM/yy',
  ];
  late String _textToParse;
  int _userChoiceDebitVsCredit = 0;
  int _userChoiceNativeVsUSD = 0;
  List<ValuesQuality> _values = <ValuesQuality>[];
  late String userChoiceOfDateFormat = _possibleDateFormats.first;
  @override
  void initState() {
    super.initState();
    _account = widget.account;
    _textToParse = widget.inputText;

    // The preferred currency is only the starting choice: detection from the amounts still runs.
    final int? preferredCurrencyFormat = _resolvePreferredCurrencyFormat(widget.preferredCurrencyCode);
    if (preferredCurrencyFormat != null) {
      _userChoiceNativeVsUSD = preferredCurrencyFormat;
    }

    convertAndNotify(context, _textToParse);
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _panelWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _buildHeaderAndAccountPicker(),

          gapMedium(),

          Expanded(
            flex: 1,
            child: InputByColumnsOrFreeStyle(
              inputText: _textToParse,
              dateFormat: userChoiceOfDateFormat,
              currency: _userChoiceNativeVsUSD == 0 ? _account.getAccountCurrencyAsText() : Constants.defaultCurrency,
              reverseAmountValue: _userChoiceDebitVsCredit == 1,
              onChanged: (String newTextInput) {
                setState(() {
                  convertAndNotify(context, newTextInput);
                  _textToParse = newTextInput;
                });
              },
            ),
          ),

          ///
          /// Date Format | Credit/Debit | Currency
          ///
          if (_values.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: SizeForPadding.large),
              child: Row(
                children: <Widget>[
                  _buildChoiceOfDateFormat(),
                  const Spacer(),
                  _buildChoiceOfDebitVsCredit(),
                  gapLarge(),
                  _buildChoiceOfAmountFormat(),
                ],
              ),
            ),

          const Divider(),
          gapMedium(),

          // Results
          Expanded(
            flex: _listPreviewFlex,
            child: Center(
              child: ImportTransactionsListPreview(
                accountId: _account.uniqueId,
                values: _values,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Converts input text and notifies about detected currency format.
  void convertAndNotify(BuildContext context, String inputText) {
    if (_allowCurrencyAutoDetection) {
      // Detect currency format from input text if any amounts exist
      final int detectedFormat = detectCurrencyFormat(inputText);
      if (detectedFormat != _unsetId) {
        _userChoiceNativeVsUSD = detectedFormat;
      }
    }

    ValuesParser parser = _parseWithCurrentChoices(context, inputText);

    // Keep the date format valid for the new text, and parse again with it when it changes.
    final List<String> validDateFormats = _getValidDateFormats(parser.lines);
    if (validDateFormats.isNotEmpty && !validDateFormats.contains(userChoiceOfDateFormat)) {
      userChoiceOfDateFormat = validDateFormats.first;
      parser = _parseWithCurrentChoices(context, inputText);
    }

    _values = parser.lines;
    markExistingImportValues(accountId: _account.uniqueId, values: _values);
    widget.onTransactionsFound(parser);
  }

  /// Detects the currency format from input text
  /// Returns: 0 for native currency format, 1 for USD format, -1 if no amounts found
  int detectCurrencyFormat(String input) {
    if (input.isEmpty) {
      return _unsetId;
    }

    // Split input into lines
    final List<String> lines = input.split('\n');
    for (String line in lines) {
      // Look for number patterns with currency symbols
      if (line.contains(RegExp(r'[€£¥]'))) {
        return _currencyFormatNative; // Native currency detected
      }
      if (line.contains('\$')) {
        return _currencyFormatUsd; // USD detected
      }
    }

    // If no explicit currency symbols, try to detect format based on number patterns
    for (final String line in lines) {
      // US format (1,234.56 or 1234.56)
      if (line.contains(_usAmountPattern)) {
        return _currencyFormatUsd;
      }
      // European format (1.234,56 or 1234,56)
      if (line.contains(_europeanAmountPattern)) {
        return _currencyFormatNative;
      }
    }

    return _unsetId; // No clear format detected
  }

  /// Offer assistance for the currency format
  Widget _buildChoiceOfAmountFormat() {
    if (_account.getAccountCurrencyAsText() == Constants.defaultCurrency) {
      // No need to offer switching currency input format
      return buildCurrencyWidget(Constants.defaultCurrency);
    }

    return mySegmentSelector(
      context: context,
      segments: <ButtonSegment<int>>[
        ButtonSegment<int>(
          value: 0,
          label: buildAccountCurrencyWidget(_account),
        ),
        ButtonSegment<int>(
          value: 1,
          label: buildCurrencyWidget(Constants.defaultCurrency),
        ),
      ],
      selectedId: _userChoiceNativeVsUSD,
      onSelectionChanged: (int newSelection) {
        setState(() {
          // An explicit user choice wins over auto-detection from now on.
          _allowCurrencyAutoDetection = false;
          _userChoiceNativeVsUSD = newSelection;
          convertAndNotify(context, _textToParse);
        });
      },
    );
  }

  /// Builds a dropdown to choose the date format used to parse imported transactions.
  Widget _buildChoiceOfDateFormat() {
    if (_values.isEmpty) {
      return const SizedBox();
    }

    final List<String> choiceOfDateFormat = _getValidDateFormats(_values);

    if (choiceOfDateFormat.isEmpty) {
      return Text(
        AppL10n.tr(AppTranslationKeys.badDateFormat),
        style: TextStyle(
          color: context.colorTheme.getColorForState(ColorState.error),
        ),
      );
    }

    // convertAndNotify keeps the choice valid; never switch it here without parsing again
    if (!choiceOfDateFormat.contains(userChoiceOfDateFormat)) {
      return Text(
        AppL10n.tr(AppTranslationKeys.badDateFormat),
        style: TextStyle(
          color: context.colorTheme.getColorForState(ColorState.error),
        ),
      );
    }

    return DropdownButton<String>(
      dropdownColor: getColorTheme(context).secondaryContainer,
      value: userChoiceOfDateFormat,
      items: choiceOfDateFormat
          .map(
            (String item) => DropdownMenuItem<String>(
              value: item,
              child: Text(
                item,
                style: TextStyle(
                  color: getColorTheme(context).onSecondaryContainer,
                ),
              ),
            ),
          )
          .toList(),
      onChanged: (String? value) {
        setState(() {
          userChoiceOfDateFormat = value!;
          convertAndNotify(context, _textToParse);
        });
      },
    );
  }

  /// Builds a selector to interpret amounts as debit vs credit.
  Widget _buildChoiceOfDebitVsCredit() {
    return mySegmentSelector(
      context: context,
      segments: <ButtonSegment<int>>[
        ButtonSegment<int>(value: 0, label: Text(AppL10n.tr(AppTranslationKeys.credit))),
        ButtonSegment<int>(value: 1, label: Text(AppL10n.tr(AppTranslationKeys.debit))),
      ],
      selectedId: _userChoiceDebitVsCredit,
      onSelectionChanged: (int newSelection) {
        setState(() {
          _userChoiceDebitVsCredit = newSelection;
          convertAndNotify(context, _textToParse);
        });
      },
    );
  }

  /// Builds the header row showing import target account selection.
  Widget _buildHeaderAndAccountPicker() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Text(
          AppL10n.tr(AppTranslationKeys.importTransactionToAccount),
          style: getTextTheme(context).bodyLarge,
        ),
        gapLarge(),
        Expanded(
          child: pickerAccount(
            accountNames: Data().accounts.getSortedAccountNames(),
            selectedName: _account.fieldName.value,
            onSelected: (String? name) {
              final Account? accountSelected = name != null ? Data().accounts.getByName(name) : null;
              if (accountSelected != null) {
                setState(() {
                  _account = accountSelected;
                  widget.onAccountChanged(_account);
                  // Amounts parse with the account's currency, and duplicates are checked against its transactions.
                  convertAndNotify(context, _textToParse);
                });
              }
            },
          ),
        ),
      ],
    );
  }

  /// Returns the date formats that read every date of [values]; rows whose date has no digit (headers) are ignored.
  List<String> _getValidDateFormats(List<ValuesQuality> values) {
    final List<String> dates = values
        .map((ValuesQuality entry) => entry.date.asString())
        .where((String date) => date.contains(RegExp(r'\d')))
        .toList();
    return dates.isEmpty ? <String>[] : getPossibleDateFormatsForAllValues(dates);
  }

  /// Parses [inputText] with the current date format, currency and debit/credit choices.
  ValuesParser _parseWithCurrentChoices(BuildContext context, String inputText) {
    final ValuesParser parser = ValuesParser(
      dateFormat: userChoiceOfDateFormat,
      currency: _userChoiceNativeVsUSD == _currencyFormatNative
          ? _account.getAccountCurrencyAsText()
          : Constants.defaultCurrency,
      reverseAmountValue: _userChoiceDebitVsCredit == _currencyFormatUsd,
    );
    parser.convertInputTextToTransactionList(context, inputText);
    return parser;
  }

  /// Resolves the initial currency format selector value from [preferredCurrencyCode].
  int? _resolvePreferredCurrencyFormat(String? preferredCurrencyCode) {
    if (preferredCurrencyCode == null) {
      return null;
    }

    final String normalizedCurrencyCode = preferredCurrencyCode.trim().toUpperCase();
    if (normalizedCurrencyCode.isEmpty) {
      return null;
    }

    return normalizedCurrencyCode == Constants.defaultCurrency ? _currencyFormatUsd : _currencyFormatNative;
  }
}
