import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/mutation_type_enum.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/transaction_split_entity.dart';
import 'package:money/shared/presentation/widgets/transaction_splits_list_view_widget.dart';
import 'package:money/widgets/dialogs/dialog_button.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/icon_button.dart';
import 'package:money/widgets/pure/scale_down_widget.dart';
import 'package:money/widgets/pure/theme_custom_model.dart';
import 'package:money/widgets/pure/working_indicator_widget.dart';

const int _unsetId = -1;
const int _zeroInt = 0;
const double _zeroDouble = 0.0;
const double _oneDouble = 1.0;
const int _approvalFadeDurationMs = 400;
const int _approvalDelayMs = 10;
const double _workingIndicatorSize = 10.0;
const double _splitDialogHeight = 300.0;
const double _splitDialogWidth = 800.0;

/// A stateful widget for suggestion approval.
class SuggestionApproval extends StatefulWidget {
  const SuggestionApproval({
    super.key,
    required this.onApproved,
    required this.onChooseCategory,
    required this.isSplit,
    required this.transactionString,
    required this.splits,
    required this.uniqueId,
    required this.totalAmount,
    required this.child,
  });

  final Widget child;

  /// Data for showing splits
  final bool isSplit;

  /// Optional - Approval button will show if there's a callback function
  final void Function()? onApproved;

  /// Optional - Dropdown button
  final void Function(BuildContext)? onChooseCategory;

  final List<TransactionSplit> splits;

  final double totalAmount;

  final String transactionString;

  final int uniqueId;

  @override
  State<SuggestionApproval> createState() => _SuggestionApprovalState();
}

/// State for suggestion approval.
class _SuggestionApprovalState extends State<SuggestionApproval> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;

  late Animation<double> _opacityAnimation;

  bool approved = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _approvalFadeDurationMs),
    );

    _opacityAnimation = Tween<double>(begin: _oneDouble, end: _zeroDouble).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(_zeroDouble, _oneDouble, curve: Curves.ease),
      ),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isSplit) {
      return InkWell(
        onTap: () => _showTransactionSplits(context),
        child: widget.child,
      );
    }

    final double opacity = widget.onApproved == null ? 1 : 0.6;

    if (approved) {
      return const WorkingIndicator(size: _workingIndicatorSize);
    }
    return FadeTransition(
      opacity: _opacityAnimation,
      child: Opacity(
        opacity: opacity,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: scaleDown(IntrinsicWidth(child: widget.child), Alignment.centerLeft),
            ),

            /// Optional Accept Suggestion
            if (widget.onApproved != null)
              MyIconButton(
                icon: Icons.thumb_up,
                tooltip: AppL10n.tr(AppTranslationKeys.approveCategory),
                hoverColor: context.colorTheme.success,
                onPressed: _fadeOutAndApproved,
              ),

            // Optional Dropdown button
            if (widget.onChooseCategory != null)
              MyIconButton(
                icon: Icons.arrow_drop_down,
                tooltip: AppL10n.tr(AppTranslationKeys.selectCategory),
                hoverColor: context.colorTheme.info,
                onPressed: () {
                  if (context.mounted) {
                    widget.onChooseCategory?.call(context);
                  }
                },
              ),
          ],
        ),
      ),
    );
  }

  /// Animates the row out and invokes the approve callback after a short delay.
  void _fadeOutAndApproved() {
    _animationController.forward().then((_) {
      setState(() {
        approved = true;
      });
      if (widget.onApproved != null) {
        Future<void>.delayed(
          const Duration(milliseconds: _approvalDelayMs),
          () => widget.onApproved!(),
        );
      }
    });
  }

  /// Shows a dialog with the transaction split list and an option to add a split.
  void _showTransactionSplits(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => MyAlertDialog(
        title: AppL10n.tr(AppTranslationKeys.transactionSplit),
        actions: <Widget>[
          DialogActionButton(
            text: AppL10n.tr(AppTranslationKeys.close),
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
          DialogActionButton(
            text: AppL10n.tr(AppTranslationKeys.add),
            onPressed: () {
              final TransactionSplit newSplit = TransactionSplit(
                id: nextSplitIdForTransaction(Data().splits.iterableList(includeDeleted: true), widget.uniqueId),
                transactionId: widget.uniqueId,
                categoryId: _unsetId,
                payeeId: _unsetId,
                amount: _zeroDouble,
                transferId: _unsetId,
                memo: '',
                flags: _zeroInt,
                budgetBalanceDate: null,
                data: Data(),
              );
              Data().splits.appendMoneyObject(newSplit);

              DataObject.onMutationChanged?.call(
                mutation: MutationType.inserted,
                moneyObject: newSplit,
                recalculateBalances: false,
              );
            },
          ),
        ],
        child: IntrinsicHeight(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(widget.transactionString),
              gapLarge(),
              SizedBox(
                height: _splitDialogHeight,
                width: _splitDialogWidth,
                child: ListViewTransactionSplits(
                  splits: widget.splits,
                  totalAmount: widget.totalAmount,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Returns the next free split id of [transactionId]: one more than the highest id among its [splits], or 0.
int nextSplitIdForTransaction(Iterable<TransactionSplit> splits, int transactionId) {
  int maxId = _unsetId;
  for (final TransactionSplit split in splits) {
    if (split.fieldTransactionId.value == transactionId && split.uniqueId > maxId) {
      maxId = split.uniqueId;
    }
  }
  return maxId + 1;
}
