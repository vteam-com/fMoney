import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/string_helper.dart';
import 'package:money/widgets/components/text_title_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/icon_button.dart';
import 'package:money/widgets/pure/my_svg_widget.dart';
import 'package:money/widgets/pure/scale_down_widget.dart';

const double _modelMenuMinWidth = 400.0;
const int _modelSelectedAlpha = 100;
const double _modelSizeFont = 10.0;

/// A stateless widget for view ai header.
class ViewAiHeader extends StatelessWidget {
  const ViewAiHeader({
    required this.availableModels,
    required this.selectedModel,
    required this.onModelSelected,
    required this.onClearChat,
    required this.questionCount,
    required this.contextTokensCount,
    super.key,
  });

  final List<Map<String, dynamic>> availableModels;

  final int contextTokensCount;

  final VoidCallback onClearChat;

  final ValueChanged<String> onModelSelected;

  final int questionCount;

  final String selectedModel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(SizeForPadding.normal),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            spacing: SizeForPadding.large,
            children: <Widget>[
              TextTitle(AppL10n.tr(AppTranslationKeys.aiAssistant)),
              if (availableModels.isNotEmpty)
                PopupMenuButton<String>(
                  constraints: const BoxConstraints(minWidth: _modelMenuMinWidth),
                  onSelected: onModelSelected,
                  itemBuilder: (BuildContext context) => availableModels.map<PopupMenuEntry<String>>((
                    Map<String, dynamic> model,
                  ) {
                    final String modelName = model['name'] as String;
                    final String size = formatByteSize(model['size'] as int);

                    final bool isSelected = modelName == selectedModel;
                    return PopupMenuItem<String>(
                      value: modelName,
                      child: Container(
                        padding: const EdgeInsets.all(SizeForPadding.normal),
                        decoration: isSelected
                            ? BoxDecoration(
                                color: Theme.of(context).colorScheme.primaryContainer.withAlpha(_modelSelectedAlpha),
                                borderRadius: BorderRadius.circular(SizeForRadius.small),
                              )
                            : null,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          spacing: SizeForPadding.medium,
                          children: <Widget>[
                            Expanded(
                              child: scaleDown(
                                Text(
                                  modelName,
                                  textAlign: TextAlign.left,
                                  style: TextStyle(
                                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                    color: isSelected
                                        ? Theme.of(context).colorScheme.primary
                                        : Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                                Alignment.centerLeft,
                              ),
                            ),
                            if (isSelected)
                              Icon(
                                CupertinoIcons.checkmark,
                                size: SizeForIcon.small,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            Padding(
                              padding: const EdgeInsets.only(left: SizeForPadding.normal),
                              child: Chip(
                                padding: const EdgeInsets.all(0),
                                backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
                                label: Text(
                                  size,
                                  style: TextStyle(
                                    fontSize: _modelSizeFont,
                                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      MySvg(
                        assetName: 'ollama.svg',
                        size: SizeForIcon.medium,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      gapSmall(),
                      Text(
                        selectedModel,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      Icon(
                        CupertinoIcons.chevron_down,
                        color: Theme.of(context).colorScheme.primary,
                        size: SizeForIcon.small,
                      ),
                    ],
                  ),
                ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              MyIconButton(
                onPressed: onClearChat,
                tooltip: AppL10n.tr(AppTranslationKeys.clearConversation),
                icon: CupertinoIcons.trash_slash,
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
