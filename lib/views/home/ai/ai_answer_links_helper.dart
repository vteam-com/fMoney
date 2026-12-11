import 'package:markdown/markdown.dart' as md;
import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/data/models/field_filter_model.dart';
import 'package:money/data/models/field_filters_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/presentation/helpers/menu_entry_model.dart';
import 'package:money/widgets/state/preferences_controller.dart';

/// Start of the target of an account link, followed by the account id.
const String _accountHref = 'fmoney-account:';

/// Start of the target of a date range link, followed by its two dates joined by [_datesSeparator].
const String _datesHref = 'fmoney-dates:';

/// Joins the two dates of a date range link's target.
const String _datesSeparator = '/';

/// A date as the AI tools write it, such as 2022-11-16.
const String _isoDate = r'\d{4}-\d{2}-\d{2}';

/// Two dates joined on one line by a dash or a short word, such as "2022-11-16 to 2026-12-11" or
/// "2022-11-16 au 2026-12-11"; the dates are groups 1 and 2.
const String _dateRange = '($_isoDate)[ \\t]*[^\\s\\d,;.()]{1,8}[ \\t]*($_isoDate)';

/// The group of [_dateRange] holding its first date.
const int _fromGroup = 1;

/// The group of [_dateRange] holding its last date.
const int _toGroup = 2;

/// Matches where no letter or digit comes before, so a name is linked only as a whole word.
const String _wordStart = r'(?<!\w)';

/// Matches where no letter or digit comes after, so a name is linked only as a whole word.
const String _wordEnd = r'(?!\w)';

/// The Markdown element of a link.
const String _linkTag = 'a';

/// The Markdown attribute holding a link's target.
const String _hrefAttribute = 'href';

/// Turns the account names and date ranges of an AI answer into links the user can tap: an account opens the
/// Accounts view on it, a date range opens the Transactions view on those dates (see [openAiAnswerLink]).
/// Done when the answer is shown, so it needs nothing from the model, and works on answers saved before.
class AiAnswerLinkSyntax extends md.InlineSyntax {
  /// Creates the syntax linking the names of [accounts], whole and in any case, and date ranges.
  AiAnswerLinkSyntax(Iterable<Account> accounts) : this._(_accountIdsByName(accounts));

  AiAnswerLinkSyntax._(this._accountIds) : super(_pattern(_accountIds.keys), caseSensitive: false);

  /// Account ids by lowercase account name.
  final Map<String, int> _accountIds;

  /// Adds the link for [match]: a date range, or an account name.
  @override
  bool onMatch(md.InlineParser parser, Match match) {
    final String text = match[0]!;
    final String? from = match[_fromGroup];
    final String href = from == null
        ? '$_accountHref${_accountIds[text.toLowerCase()]}'
        : '$_datesHref$from$_datesSeparator${match[_toGroup]}';
    parser.addNode(md.Element(_linkTag, <md.Node>[md.Text(text)])..attributes[_hrefAttribute] = href);
    return true;
  }

  /// Returns the ids of [accounts] by lowercase name; the first account of a name wins.
  static Map<String, int> _accountIdsByName(Iterable<Account> accounts) {
    final Map<String, int> ids = <String, int>{};
    for (final Account account in accounts) {
      final String name = account.fieldName.value.trim().toLowerCase();
      if (name.isNotEmpty) {
        ids.putIfAbsent(name, () => account.uniqueId);
      }
    }
    return ids;
  }

  /// Returns the pattern matching a date range, or one of [names] standing as whole words, longest first so a
  /// name is not cut short by another it starts with.
  static String _pattern(Iterable<String> names) {
    if (names.isEmpty) {
      return _dateRange;
    }
    final List<String> longestFirst = names.toList()..sort((String a, String b) => b.length.compareTo(a.length));
    return '$_dateRange|$_wordStart(?:${longestFirst.map(RegExp.escape).join('|')})$_wordEnd';
  }
}

/// Opens what a link made by [AiAnswerLinkSyntax] and shown as [text] points to, by its [href]: the Accounts view
/// on the account, or the Transactions view on the date range, captioned with [text].
/// Returns false for any other link, which the caller opens as usual.
bool openAiAnswerLink(String text, String href) {
  if (href.startsWith(_accountHref)) {
    final int? accountId = int.tryParse(href.substring(_accountHref.length));
    if (accountId != null) {
      MenuEntry.toAccounts(accountId: accountId).onPressed();
    }
    return true;
  }
  if (href.startsWith(_datesHref)) {
    final List<String> dates = href.substring(_datesHref.length).split(_datesSeparator)..sort();
    PreferenceController.to.jumpToView(
      viewId: ViewId.viewTransactions,
      selectedId: -1,
      columnFilters: FieldFilters()..add(FieldFilter(fieldName: columnIdDate, byDateRange: true, strings: dates)),
      caption: AppL10n.tr(AppTranslationKeys.aiListCaption, params: <String, String>{'label': text}),
    );
    return true;
  }
  return false;
}
