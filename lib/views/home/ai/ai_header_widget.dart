import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/string_helper.dart';
import 'package:money/widgets/components/text_title_widget.dart';
import 'package:money/widgets/pure/glass_group_widget.dart';
import 'package:money/widgets/pure/icon_button.dart';
import 'package:money/widgets/pure/my_dropdown_widget.dart';
import 'package:money/widgets/pure/my_svg_widget.dart';

/// A stateless widget for view ai header.
class ViewAiHeader extends StatelessWidget {
  const ViewAiHeader({
    required this.availableModels,
    required this.selectedModel,
    required this.onModelSelected,
    required this.onClearChat,
    required this.questionCount,
    required this.contextTokensCount,
    this.onCopyConversation,
    this.showChatControls = true,
    super.key,
  });

  final List<Map<String, dynamic>> availableModels;

  final int contextTokensCount;

  final VoidCallback onClearChat;

  /// Copies the whole conversation as plain text; the copy button is hidden when null.
  final VoidCallback? onCopyConversation;

  final ValueChanged<String> onModelSelected;

  final int questionCount;

  final String selectedModel;

  /// Whether the model picker, the conversation buttons and counts show; off while a suggestion group is shown.
  final bool showChatControls;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(SizeForPadding.normal),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          // The title and model picker take what the buttons leave; on a narrow panel the model name is shortened
          Flexible(
            child: Row(
              spacing: SizeForPadding.large,
              children: <Widget>[
                Flexible(child: TextTitle(AppL10n.tr(AppTranslationKeys.navAssistant))),
                if (showChatControls && availableModels.isNotEmpty)
                  Flexible(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: SizeForPadding.medium,
                      children: <Widget>[
                        MySvg(
                          assetName: 'ollama.svg',
                          size: SizeForIcon.medium,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        Flexible(
                          child: MyDropdown<String>(
                            value: selectedModel,
                            items: <String, String>{
                              for (final Map<String, dynamic> model in availableModels)
                                model['name'] as String: model['name'] as String,
                            },
                            itemDetails: <String, String>{
                              for (final Map<String, dynamic> model in availableModels)
                                model['name'] as String: formatByteSize(model['size'] as int),
                            },
                            onChanged: onModelSelected,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (showChatControls)
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                GlassGroup(
                  children: <Widget>[
                    if (onCopyConversation != null)
                      buildCopyButton(
                        onCopyConversation!,
                        tooltip: AppL10n.tr(AppTranslationKeys.copyConversation),
                      ),
                    MyIconButton(
                      onPressed: onClearChat,
                      tooltip: AppL10n.tr(AppTranslationKeys.clearConversation),
                      icon: CupertinoIcons.trash,
                    ),
                  ],
                ),
                if (questionCount > 0 || contextTokensCount > 0)
                  Text(
                    AppL10n.tr(
                      AppTranslationKeys.questionsQuestioncountTokensTokencount,
                      params: <String, String>{
                        'questionCount': questionCount.toString(),
                        'tokenCount': formatByteSize(contextTokensCount),
                      },
                    ),
                    style: TextStyle(
                      fontSize: SizeForText.small,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
