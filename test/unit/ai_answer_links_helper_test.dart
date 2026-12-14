import 'package:flutter_test/flutter_test.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:money/data/models/field_filters_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/presentation/providers/data_file_controller_provider.dart';
import 'package:money/views/home/ai/ai_answer_links_helper.dart';
import 'package:money/widgets/state/navigation_controller.dart';
import 'package:money/widgets/state/preferences_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_fixtures_helper.dart';

/// Returns the HTML of the answer [markdown] with the links of [accounts].
String _html(String markdown, List<Account> accounts) =>
    md.markdownToHtml(markdown, inlineSyntaxes: <md.InlineSyntax>[AiAnswerLinkSyntax(accounts)]).trim();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late PreferenceController preferences;
  late Account amazon;
  late Account visa;

  setUp(() async {
    resetTestData();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    preferences = PreferenceController();
    NavigationController(preferences: preferences);
    await preferences.init();
    amazon = createTestAccount('cc:VISA:CHASE:Amazon');
    visa = createTestAccount('VISA');
  });

  tearDown(() {
    Data().clearExistingData();
    PreferenceController.instance = null;
    NavigationController.instance = null;
    DataFileController.instance = null;
  });

  group('links in the answer', () {
    test('account names, even in bold or another case, link to their account; the longest name wins', () {
      expect(
        _html('The gap is in the **cc:VISA:CHASE:Amazon** account, not visa.', <Account>[visa, amazon]),
        '<p>The gap is in the <strong><a href="fmoney-account:${amazon.uniqueId}">cc:VISA:CHASE:Amazon</a></strong> '
        'account, not <a href="fmoney-account:${visa.uniqueId}">visa</a>.</p>',
      );
    });

    test('a name inside a word or in code is left alone', () {
      expect(_html('VISAS and `VISA`', <Account>[visa]), '<p>VISAS and <code>VISA</code></p>');
    });

    test('a date range in any language links to its dates; a single date or a list does not', () {
      expect(
        _html('From 2022-11-16 to 2026-12-11', <Account>[]),
        '<p>From <a href="fmoney-dates:2022-11-16/2026-12-11">2022-11-16 to 2026-12-11</a></p>',
      );
      expect(
        _html('du 2022-11-16 au 2026-12-11', <Account>[]),
        '<p>du <a href="fmoney-dates:2022-11-16/2026-12-11">2022-11-16 au 2026-12-11</a></p>',
      );
      expect(_html('2022-11-16 – 2026-12-11', <Account>[]), contains('href="fmoney-dates:2022-11-16/2026-12-11"'));
      expect(_html('On 2022-11-16, 2026-12-11', <Account>[]), isNot(contains('<a')));
    });
  });

  group('tapping a link', () {
    test('an account opens the Accounts view on it, showing closed accounts when it is closed', () async {
      amazon.isOpen = false;
      preferences.includeClosedAccounts = false;

      expect(openAiAnswerLink('cc:VISA:CHASE:Amazon', 'fmoney-account:${amazon.uniqueId}'), isTrue);
      await pumpEventQueue();

      expect(NavigationController.to.currentView, ViewId.viewAccounts);
      expect(
        preferences.getInt(ViewId.viewAccounts.getViewPreferenceId(settingKeySelectedListItemId)),
        amazon.uniqueId,
      );
      expect(preferences.includeClosedAccounts, isTrue);
    });

    test('a date range opens the Transactions view on those dates, captioned with them', () async {
      final Transaction inside = createTestTransaction(amazon, 'Store')..fieldDateTime.value = DateTime(2023, 1, 5);
      final Transaction outside = createTestTransaction(amazon, 'Store')..fieldDateTime.value = DateTime(2021, 1, 5);
      const String text = '2022-11-16 to 2026-12-11';

      expect(openAiAnswerLink(text, 'fmoney-dates:2026-12-11/2022-11-16'), isTrue);
      await pumpEventQueue();

      expect(NavigationController.to.currentView, ViewId.viewTransactions);
      expect(
        preferences.getString(ViewId.viewTransactions.getViewPreferenceId(settingKeyFilterCaption)),
        AppL10n.tr(AppTranslationKeys.aiListCaption, params: <String, String>{'label': text}),
      );
      final FieldFilters filters = FieldFilters.fromJsonString(
        preferences.getString(ViewId.viewTransactions.getViewPreferenceId(settingKeyFiltersColumns)),
      );
      expect(
        <Transaction>[
          inside,
          outside,
        ].where((Transaction t) => Transaction.fieldsForColumnView.isMatchingColumnFiltering(t, filters)),
        <Transaction>[inside],
      );
    });

    test('other links are left to the browser', () {
      expect(openAiAnswerLink('docs', 'https://example.com'), isFalse);
    });
  });
}
