import 'package:material_ui/material_ui.dart';
import 'package:money/shared/domain/transfer_entity.dart';
import 'package:money/shared/presentation/entity_widgets/category_suggestion_provider_interface.dart';
import 'package:money/shared/presentation/entity_widgets/merge_payee_provider_interface.dart';

/// Presentation providers used by entity widgets, bound at startup by the data file controller.
class EntityWidgetProviders {
  /// Builds the category suggestion widget shown in transaction category cells.
  static CategorySuggestionProvider? categorySuggestion;

  /// Shows the merge-payee flow from the payee picker.
  static MergePayeeProvider? mergePayee;

  /// Builds the app's view of a transfer's two legs, for the potential-transfer sheet; bound to the shared widget
  /// that the Transfers view shows, so every transfer looks the same.
  static Widget Function(Transfer transfer)? transferPreview;
}
