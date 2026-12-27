import 'package:money/helpers/amount_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/helpers/misc_helpers.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/data_abstract_interface.dart';
import 'package:money/shared/domain/reconcile_service.dart';
import 'package:money/widgets/components/my_segment_widget.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pickers/edit_box_date_picker_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/my_button_widget.dart';
import 'package:money/widgets/pure/my_text_input_widget.dart';
import 'package:money/widgets/pure/name_value_flow_widget.dart';
import 'package:money/widgets/widgets_domain/widget_from_data.dart';

/// The statement a reconciliation checks against: its date and ending balance, null until the user enters a valid one.
typedef ReconcileStatement = ({DateTime? date, double? balance});

/// Segment for the next statement only, to follow the bank's statements one by one.
const int _nextStatementSegment = 0;

/// Segment for everything up to today, to catch up in one session.
const int _allToDateSegment = 1;

/// No segment: the user entered another date.
const int _noSegment = -1;

/// Shows the dialog that starts reconciling [account], on its next statement at first; [onStart] receives the new
/// reconciliation once the user has entered the statement date and ending balance.
void showReconcileDialog({
  required BuildContext context,
  required Account account,
  required DataAbstract data,
  required void Function(ReconcileService session) onStart,
}) {
  final ValueNotifier<ReconcileStatement> statement = ValueNotifier<ReconcileStatement>((
    date: ReconcileService.nextStatementDateOf(account, data, today: DateTime.now()),
    balance: null,
  ));
  adaptiveScreenSizeDialog(
    context: context,
    title: AppL10n.tr(AppTranslationKeys.reconcileWithStatement),
    captionForClose: AppL10n.tr(AppTranslationKeys.cancel),
    actionButtons: <Widget>[
      // Start is enabled once the statement date and balance are valid
      ValueListenableBuilder<ReconcileStatement>(
        valueListenable: statement,
        builder: (BuildContext _, ReconcileStatement value, Widget? _) {
          final DateTime? date = value.date;
          final double? balance = value.balance;
          return MyButton(
            text: AppL10n.tr(AppTranslationKeys.start),
            isPrimary: true,
            onPressed: date == null || balance == null
                ? null
                : () {
                    onStart(
                      ReconcileService(account: account, data: data, statementDate: date, statementBalance: balance),
                    );
                    Navigator.pop(context);
                  },
          );
        },
      ),
    ],
    child: ReconcileDialog(account: account, data: data, statement: statement),
  );
}

/// Form asking for the statement date and ending balance before reconciling [account].
class ReconcileDialog extends StatefulWidget {
  /// Creates the form for [account], keeping what the user enters in [statement], which it disposes.
  const ReconcileDialog({
    super.key,
    required this.account,
    required this.data,
    required this.statement,
  });

  /// The account to reconcile.
  final Account account;

  /// Data access used to compute the reconciled balance.
  final DataAbstract data;

  /// The statement date and ending balance entered, null while not valid.
  final ValueNotifier<ReconcileStatement> statement;

  @override
  State<ReconcileDialog> createState() => _ReconcileDialogState();
}

/// State of [ReconcileDialog]: offers the usual statement dates, and disposes the statement once the dialog has gone.
class _ReconcileDialogState extends State<ReconcileDialog> {
  /// Closing date of the next statement.
  late final DateTime _nextStatement = ReconcileService.nextStatementDateOf(widget.account, widget.data, today: _today);

  /// Today, the closing date to reconcile everything.
  final DateTime _today = DateTime.now().startOfDay;
  @override
  void dispose() {
    widget.statement.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final DateTime? lastReconciled = widget.account.fieldLastBalance.value;
    final ValueNotifier<ReconcileStatement> statement = widget.statement;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(widget.account.fieldName.value, style: getTextTheme(context).titleMedium),
        gapHuge(),
        // With a single statement left, both choices are the same
        if (_nextStatement != _today) ...<Widget>[_buildPeriodSelector(), gapHuge()],
        NameValueFlow(
          entries: <NameValueEntry>[
            (
              label: AppL10n.tr(AppTranslationKeys.lastReconciled),
              value: Text(lastReconciled == null ? AppL10n.tr(AppTranslationKeys.never) : dateToString(lastReconciled)),
            ),
            (
              label: AppL10n.tr(AppTranslationKeys.reconciledBalance),
              value: WidgetFromData(
                amountModel: AmountModel(
                  amount: ReconcileService.reconciledBalanceOf(widget.account, widget.data),
                  iso4217: widget.account.getAccountCurrencyAsText(),
                ),
              ),
            ),
            (
              label: AppL10n.tr(AppTranslationKeys.statementDate),
              value: ValueListenableBuilder<ReconcileStatement>(
                valueListenable: statement,
                builder: (BuildContext _, ReconcileStatement value, Widget? _) => PickerEditBoxDate(
                  initialValue: dateToString(value.date),
                  onChanged: (String text) => _setDate(attemptToGetDateFromText(text)),
                ),
              ),
            ),
            (
              label: AppL10n.tr(AppTranslationKeys.aiStatementBalance),
              value: MyTextInput(
                onChanged: (String text) =>
                    statement.value = (date: statement.value.date, balance: parseAmountFlexible(text)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Builds the choice between the next statement and everything to date, which sets the statement date.
  Widget _buildPeriodSelector() {
    return ValueListenableBuilder<ReconcileStatement>(
      valueListenable: widget.statement,
      builder: (BuildContext context, ReconcileStatement value, Widget? _) => Center(
        child: mySegmentSelector(
          context: context,
          segments: <ButtonSegment<int>>[
            ButtonSegment<int>(
              value: _nextStatementSegment,
              label: Text(AppL10n.tr(AppTranslationKeys.reconcileNextStatement)),
            ),
            ButtonSegment<int>(
              value: _allToDateSegment,
              label: Text(AppL10n.tr(AppTranslationKeys.reconcileAllToDate)),
            ),
          ],
          selectedId: value.date == _nextStatement
              ? _nextStatementSegment
              : value.date == _today
              ? _allToDateSegment
              : _noSegment,
          onSelectionChanged: (int segment) => _setDate(segment == _nextStatementSegment ? _nextStatement : _today),
        ),
      ),
    );
  }

  /// Sets the statement date to [date], keeping the balance entered.
  void _setDate(DateTime? date) {
    widget.statement.value = (date: date, balance: widget.statement.value.balance);
  }
}
