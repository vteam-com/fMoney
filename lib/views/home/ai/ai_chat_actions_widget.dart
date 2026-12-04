import 'package:material_ui/material_ui.dart';
import 'package:money/data/models/ai_chat_action_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/state/preferences_controller.dart';

/// The buttons under an AI answer that open the views it offered; nothing opens until the user clicks.
class AiChatActions extends StatelessWidget {
  /// Creates the buttons for [actions].
  const AiChatActions({super.key, required this.actions});

  /// The views offered, one button each.
  final List<AiChatAction> actions;

  /// Builds one outlined button per action, wrapping onto new lines when narrow.
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: SizeForPadding.normal),
      child: Wrap(
        spacing: SizeForPadding.normal,
        runSpacing: SizeForPadding.normal,
        children: <Widget>[
          for (final AiChatAction action in actions)
            OutlinedButton.icon(
              icon: Icon(action.viewId.getIconData()),
              label: Text(action.label),
              onPressed: () => PreferenceController.to.jumpToView(
                viewId: action.viewId,
                selectedId: action.selectedId,
                textFilter: action.textFilter,
                columnFilters: action.columnFilters,
                caption: AppL10n.tr(AppTranslationKeys.aiListCaption, params: <String, String>{'label': action.label}),
              ),
            ),
        ],
      ),
    );
  }
}
