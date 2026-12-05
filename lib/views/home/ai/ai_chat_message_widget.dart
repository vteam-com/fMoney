import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:money/data/models/ai_chat_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/views/home/ai/ai_chat_actions_widget.dart';
import 'package:money/views/home/ai/ai_chat_message_footer_widget.dart';
import 'package:money/widgets/components/chat_bubble_widget.dart';
import 'package:money/widgets/dialogs/dialog_button.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';

const int _maxLinesBeforeTruncate = 100;
const int _truncatePreviewLines = 50;
const double _bubbleMaxWidthFactor = 0.50;
const double _detailsWidthFactor = 0.8;
const double _detailsHeightFactor = 0.6;
const int _dividerAlpha = 60;
const double _footerOpacity = 0.7;

/// A stateful widget for chat message widget.
class ChatMessageWidget extends StatefulWidget {
  const ChatMessageWidget({
    super.key,
    required this.message,
    required this.onToggleExpanded,
  });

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
                  MarkdownBody(
                    data: shouldTruncate && !message.isExpanded
                        ? '${message.message.trim().split('\n').take(_truncatePreviewLines).join('\n')}'
                              '${AppL10n.tr(AppTranslationKeys.chatTruncatedSuffix)}'
                        : message.message.trim(),
                    styleSheet: MarkdownStyleSheet(
                      p: TextStyle(
                        color: isUser ? getColorTheme(context).onPrimaryContainer : getColorTheme(context).onSurface,
                      ),
                    ),
                    selectable: true,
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
      showDialog<void>(
        context: context,
        builder: (BuildContext context) {
          return MyAlertDialog(
            title: AppL10n.tr(AppTranslationKeys.messageDetails),
            actions: <Widget>[
              IconButton(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: widget.message.message));
                },
                icon: const Icon(Icons.copy_all),
                tooltip: AppL10n.tr(AppTranslationKeys.copyMessage),
              ),
              DialogActionButton(
                text: AppL10n.tr(AppTranslationKeys.close),
                onPressed: () {
                  Navigator.of(context).pop();
                },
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
                    gapMedium(),
                    Text(
                      AppL10n.tr(
                        AppTranslationKeys.elapsedElapsed,
                        params: <String, String>{
                          'elapsed': getElapsedTime(widget.message.timestamp),
                        },
                      ),
                      style: const TextStyle(fontStyle: FontStyle.italic),
                    ),
                    gapMedium(),
                    Text(
                      AppL10n.tr(AppTranslationKeys.content),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    gapSmall(),
                    SelectableText(widget.message.message),
                  ],
                ),
              ),
            ),
          );
        },
      );
    }
  }

  /// Shows a popup with the full JSON prompt payload sent to the AI.
  void _showPromptPopup(Map<String, dynamic> jsonAsTextPayloadSentToOllama) {
    final String jsonAsText = const JsonEncoder.withIndent('  ').convert(jsonAsTextPayloadSentToOllama);

    showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return MyAlertDialog(
          title: AppL10n.tr(AppTranslationKeys.fullPromptSentToAi),
          actions: <Widget>[
            IconButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: jsonAsText));
              },
              tooltip: AppL10n.tr(AppTranslationKeys.copyToClipboard),
              icon: const Icon(Icons.copy),
            ),
            DialogActionButton(
              text: AppL10n.tr(AppTranslationKeys.close),
              onPressed: () {
                Navigator.of(context).pop();
              },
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
      },
    );
  }
}
