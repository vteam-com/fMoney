import 'dart:convert';

import 'package:markdown/markdown.dart' as md;
import 'package:money/data/models/ai_chat_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/shared/domain/data_abstract_interface.dart';
import 'package:money/views/home/ai/ai_answer_links_helper.dart';
import 'package:money/views/home/ai/ai_chat_actions_widget.dart';
import 'package:money/views/home/ai/ai_chat_message_footer_widget.dart';
import 'package:money/widgets/components/chat_bubble_widget.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/icon_button.dart';
import 'package:money/widgets/pure/my_markdown_widget.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';

const int _maxLinesBeforeTruncate = 100;
const int _truncatePreviewLines = 50;
const double _bubbleMaxWidthFactor = 0.50;
const double _detailsWidthFactor = 0.8;
const double _detailsHeightFactor = 0.6;
const int _dividerAlpha = 60;
const double _footerOpacity = 0.7;

/// A stateful widget for chat message widget.
class ChatMessageWidget extends StatefulWidget {
  /// Creates the bubble of [message], linking the account names of [data] it mentions.
  const ChatMessageWidget({
    super.key,
    required this.message,
    required this.data,
    required this.onToggleExpanded,
  });

  /// The data whose account names the answer links to.
  final DataAbstract data;

  /// The message to display.
  final ChatMessage message;

  /// Called when the user toggles the expanded/collapsed state.
  final VoidCallback onToggleExpanded;

  /// Creates state for the chat message widget.
  @override
  State<ChatMessageWidget> createState() => _ChatMessageWidgetState();
}

class _ChatMessageWidgetState extends State<ChatMessageWidget> {
  /// Builds the chat message bubble with footer actions.
  @override
  Widget build(BuildContext context) {
    final ChatMessage message = widget.message;
    final bool isUser = message.type == ChatFrom.user;

    // Only apply truncation to AI messages, not user messages
    final bool shouldTruncate = message.message.trim().split('\n').length > _maxLinesBeforeTruncate;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * _bubbleMaxWidthFactor,
        ),
        child: Column(
          crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: <Widget>[
            // Message bubble
            ChatBubble(
              color: isUser ? getColorTheme(context).primaryContainer : getColorTheme(context).surfaceContainerHighest,
              isFromUser: isUser,
              child: Column(
                crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  MyMarkdown(
                    shouldTruncate && !message.isExpanded
                        ? '${message.message.trim().split('\n').take(_truncatePreviewLines).join('\n')}'
                              '${AppL10n.tr(AppTranslationKeys.chatTruncatedSuffix)}'
                        : message.message.trim(),
                    textColor: isUser ? getColorTheme(context).onPrimaryContainer : getColorTheme(context).onSurface,
                    // The AI's account names and date ranges open the matching view when tapped
                    inlineSyntaxes: isUser ? null : <md.InlineSyntax>[AiAnswerLinkSyntax(widget.data.getAccounts())],
                    onTapLink: isUser ? null : openAiAnswerLink,
                  ),
                  if (message.actions.isNotEmpty) AiChatActions(actions: message.actions),
                  Divider(color: getColorTheme(context).onPrimaryContainer.withAlpha(_dividerAlpha)),
                  Opacity(
                    opacity: _footerOpacity,
                    child: ChatMessageFooter(
                      message: message,
                      onToggleExpanded: widget.onToggleExpanded,
                      onViewDetails: _showMessageDetails,
                      shouldTruncate: shouldTruncate,
                    ),
                  ),
                ],
              ),
            ),

            // Footer with read more/less, time, copy, and details
          ],
        ),
      ),
    );
  }

  /// Shows message details, including timestamp and full content.
  void _showMessageDetails() {
    final bool isUser = widget.message.type == ChatFrom.user;

    if (isUser) {
      // Show prompt details for user messages
      _showPromptPopup(widget.message.payloadSentToOllama);
    } else {
      // Show message details for AI messages
      adaptiveScreenSizeDialog(
        context: context,
        title: AppL10n.tr(AppTranslationKeys.messageDetails),
        actionButtons: <Widget>[
          buildCopyButton(
            () => copyToClipboardAndInformUser(context, widget.message.message),
            tooltip: AppL10n.tr(AppTranslationKeys.copyToClipboard),
          ),
        ],
        child: SizedBox(
          width: MediaQuery.of(context).size.width * _detailsWidthFactor,
          height: MediaQuery.of(context).size.height * _detailsHeightFactor,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  AppL10n.tr(
                    AppTranslationKeys.timestampTimestamp,
                    params: <String, String>{
                      'timestamp': widget.message.timestamp.toString(),
                    },
                  ),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                gapNormal(),
                Text(
                  AppL10n.tr(
                    AppTranslationKeys.elapsedElapsed,
                    params: <String, String>{
                      'elapsed': getElapsedTime(widget.message.timestamp),
                    },
                  ),
                  style: const TextStyle(fontStyle: FontStyle.italic),
                ),
                gapNormal(),
                Text(
                  AppL10n.tr(AppTranslationKeys.content),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                gapMedium(),
                SelectableText(widget.message.message),
              ],
            ),
          ),
        ),
      );
    }
  }

  /// Shows a popup with the full JSON prompt payload sent to the AI.
  void _showPromptPopup(Map<String, dynamic> jsonAsTextPayloadSentToOllama) {
    final String jsonAsText = const JsonEncoder.withIndent('  ').convert(jsonAsTextPayloadSentToOllama);

    adaptiveScreenSizeDialog(
      context: context,
      title: AppL10n.tr(AppTranslationKeys.fullPromptSentToAi),
      actionButtons: <Widget>[
        buildCopyButton(
          () => copyToClipboardAndInformUser(context, jsonAsText),
          tooltip: AppL10n.tr(AppTranslationKeys.copyToClipboard),
        ),
      ],
      child: SizedBox(
        width: MediaQuery.of(context).size.width * _detailsWidthFactor,
        height: MediaQuery.of(context).size.height * _detailsHeightFactor,
        child: SingleChildScrollView(
          child: SelectableText(
            jsonAsText,
            style: const TextStyle(fontFamily: 'monospace', fontSize: SizeForText.small),
          ),
        ),
      ),
    );
  }
}
