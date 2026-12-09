import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/data/models/ai_chat_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/widgets/pure/icon_button.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';

const double _footerOpacity = 0.7;

/// A stateless widget for chat message footer.
class ChatMessageFooter extends StatelessWidget {
  const ChatMessageFooter({
    super.key,
    required this.message,
    required this.onToggleExpanded,
    required this.onViewDetails,
    required this.shouldTruncate,
  });

  final ChatMessage message;
  final VoidCallback onToggleExpanded;
  final VoidCallback onViewDetails;
  final bool shouldTruncate;

  @override
  Widget build(BuildContext context) {
    final bool isUser = message.type == ChatFrom.user;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        // Left side: read more/read less and elapsed time
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: SizeForPadding.large,
          children: <Widget>[
            if (shouldTruncate)
              TextButton(
                onPressed: onToggleExpanded,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  message.isExpanded
                      ? AppL10n.tr(AppTranslationKeys.readLess)
                      : AppL10n.tr(AppTranslationKeys.readMore),
                  style: TextStyle(
                    color: getColorTheme(context).primary,
                    fontSize: SizeForText.small,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            Opacity(
              opacity: _footerOpacity,
              child: Text(
                getElapsedTime(message.timestamp),
                style: const TextStyle(fontSize: SizeForText.small),
              ),
            ),
          ],
        ),

        // Right side: copy and view details
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: SizeForPadding.normal,
          children: <Widget>[
            buildCopyButton(
              () => copyToClipboardAndInformUser(context, message.message),
              tooltip: AppL10n.tr(AppTranslationKeys.copyToClipboard),
              compact: true,
            ),
            MyIconButton(
              onPressed: onViewDetails,
              icon: isUser ? CupertinoIcons.chat_bubble_text : CupertinoIcons.info_circle_fill,
              compact: true,
              tooltip: isUser
                  ? AppL10n.tr(AppTranslationKeys.viewPromptDetails)
                  : AppL10n.tr(AppTranslationKeys.viewMessageDetails),
            ),
          ],
        ),
      ],
    );
  }
}
