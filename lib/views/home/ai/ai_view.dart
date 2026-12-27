import 'dart:async';
import 'dart:convert';

import 'package:money/data/models/account_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/data/models/ai_chat_action_model.dart';
import 'package:money/data/models/ai_chat_model.dart';
import 'package:money/data/models/data_access_model.dart';
import 'package:money/data/services/ollama_service.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_logger_helper.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/misc_helpers.dart';
import 'package:money/helpers/scroll_end_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/suggestion_group_model.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/views/home/ai/ai_change_confirm_dialog.dart';
import 'package:money/views/home/ai/ai_chat_desktop_only_widget.dart';
import 'package:money/views/home/ai/ai_chat_message_widget.dart';
import 'package:money/views/home/ai/ai_header_widget.dart';
import 'package:money/views/home/ai/ai_instructions_widget.dart';
import 'package:money/views/home/ai/suggestions/bookkeeping_advisor_service.dart';
import 'package:money/views/home/ai/suggestions/bookkeeping_suggestions_panel.dart';
import 'package:money/views/home/ai/tools/ai_analysis_tools_helper.dart';
import 'package:money/views/home/ai/tools/ai_data_tools_helper.dart';
import 'package:money/views/home/ai/tools/ai_found_transactions_model.dart';
import 'package:money/views/home/ai/tools/ai_tool_chat_service.dart';
import 'package:money/views/home/ai/tools/ai_tool_model.dart';
import 'package:money/views/home/ai/tools/ai_tool_prompt_helper.dart';
import 'package:money/views/home/ai/tools/ai_ui_hook_tools_helper.dart';
import 'package:money/views/home/ai/tools/ai_write_tools_helper.dart';
import 'package:money/widgets/components/my_segment_widget.dart';
import 'package:money/widgets/components/processing_indicator_widget.dart';
import 'package:money/widgets/components/text_title_widget.dart';
import 'package:money/widgets/dialogs/confirmation_dialog.dart';
import 'package:money/widgets/pure/chat_input_area_widget.dart';
import 'package:money/widgets/pure/my_svg_widget.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';
import 'package:money/widgets/pure/view_widget.dart';
import 'package:money/widgets/pure/working_indicator_widget.dart';
import 'package:money/widgets/state/preferences_controller.dart';

const String _promptAccountSectionHeader = 'Selected account context as JSON (use only this data in your answer):';
const String _promptNoAccountDataLine = 'No selected account data is available.';
const String _promptContextVersion = '1.0';
const int _maxTransactionsPerAccountInPrompt = 250;

/// How many of the latest chat messages (questions and answers) are recapped in each prompt.
const int _recapMessageCount = 6;

/// Introduces the recap of earlier messages in the prompt.
const String _promptRecapHeader = 'Earlier messages in this conversation (for follow-up questions):';
final String _aiPromptDraftPreferenceKey = ViewId.viewAI.getViewPreferenceId(settingKeyAiPromptDraftText);
final String _aiAllAccountsSelectedPreferenceKey = ViewId.viewAI.getViewPreferenceId('aiAllAccountsSelected');
final String _aiSelectedAccountIdsPreferenceKey = ViewId.viewAI.getViewPreferenceId('aiSelectedAccountIds');

/// Preference remembering the mode selector segment last shown, so returning to the Assistant reopens it.
final String _aiSelectedModePreferenceKey = ViewId.viewAI.getViewPreferenceId('aiSelectedMode');

/// Segment of the mode selector showing the chat; the suggestion groups use their index.
final int _chatMode = SuggestionGroup.values.length;

/// Translation key of the segment caption of each suggestion group; the Statements segment also lists the statement
/// gaps.
const Map<SuggestionGroup, String> _groupCaptionKeys = <SuggestionGroup, String>{
  SuggestionGroup.assetsAndLoans: AppTranslationKeys.assistantAssetsAndLoansTab,
  SuggestionGroup.transfers: AppTranslationKeys.assistantTransfersTab,
  SuggestionGroup.categories: AppTranslationKeys.assistantCategoriesTab,
  SuggestionGroup.statements: AppTranslationKeys.assistantStatementsTab,
};

/// ViewAI - AI-Powered Financial Assistant
///
/// This widget provides an AI chat interface for financial data analysis.
/// It integrates with Ollama to provide intelligent financial guidance based on
/// anonymized account patterns and user queries.
///
/// Features:
/// - Privacy-focused data sharing (pattern summaries only, no sensitive data)
/// - Incremental AI training (metadata-first, then pattern insights)
/// - Conversational AI interface with context retention
/// - Model selection and management
/// - Financial query assistance without exposing sensitive data
///
/// Architecture:
/// - Pattern recognition over data enumeration
/// - Metadata aggregation before sending to AI
/// - Privacy-by-design approach to financial AI
class ViewAI extends ViewWidget {
  /// Creates the assistant view over [data].
  const ViewAI({super.key, required this.data});

  /// The data the assistant reads and proposes changes to.
  final Data data;

  @override
  State<ViewWidget> createState() => _ViewAIState();
}

/// State management for the ViewAI widget.
///
/// Handles all state changes for the AI assistant including:
/// - Ollama service status monitoring
/// - Chat conversation history
/// - Model selection and context management
/// - Anonymous data learning operations
///
/// This class manages complex async operations while maintaining UI responsiveness.
/// All financial data interactions prioritize user privacy through anonymization.
class _ViewAIState extends ViewWidgetState<ViewAI> {
  /// Segment shown: a suggestion group's index, or [_chatMode];
  /// reopens on the segment last shown, see [_restoreMode].
  late int _mode = _restoreMode();

  /// Returns the segment last shown; when none was saved, the group of the most important suggestion waiting, else
  /// the chat where it can run, else the first group.
  int _restoreMode() {
    final int mode = PreferenceController.to.getInt(_aiSelectedModePreferenceKey, -1);
    if (mode >= 0 && mode <= _chatMode) {
      return _reachableMode(mode);
    }
    return BookkeepingAdvisor.instance.suggestions.firstOrNull?.kind.group.index ?? _reachableMode(0);
  }

  /// Groups with findings waiting, the only ones the mode selector offers.
  List<SuggestionGroup> get _groupsWithFindings =>
      SuggestionGroup.values.where((SuggestionGroup group) => BookkeepingAdvisor.instance.countOf(group) > 0).toList();

  /// Returns [mode] when the mode selector offers it, else the first group with findings. With no findings at all,
  /// returns the chat where it can run, else the first group, whose panel says the books look tidy.
  int _reachableMode(int mode) {
    final List<SuggestionGroup> groups = _groupsWithFindings;
    if (groups.isEmpty) {
      return OllamaService.isAvailableOnThisPlatform ? _chatMode : 0;
    }
    final bool isOffered = mode == _chatMode || groups.any((SuggestionGroup group) => group.index == mode);
    return isOffered ? mode : groups.first.index;
  }

  /// What the findings depend on: the data and the suggestions dismissed.
  final Listenable _findingsChanges = Listenable.merge(<Listenable>[
    DataAccess.trackMutations,
    BookkeepingAdvisor.instance,
  ]);

  /// Refreshes the mode selector when the findings change, leaving a group whose last finding is gone.
  void _onFindingsChanged() => setState(() => _mode = _reachableMode(_mode));

  /// Shows the segment [mode] of the mode selector and remembers it for the next visit.
  void _selectMode(int mode) {
    setState(() => _mode = mode);
    unawaited(PreferenceController.to.setInt(_aiSelectedModePreferenceKey, mode));
  }

  /// Whether Ollama AI service is installed on the system.
  bool _isOllamaInstalled = false;

  /// Whether Ollama service is currently running and available.
  bool _isOllamaRunning = false;

  /// Whether we are currently checking Ollama status.
  bool _isChecking = true;

  /// Whether an AI prompt is currently being processed.
  bool _isProcessingPrompt = false;

  /// Identifies the prompt being answered; Cancel and each new prompt bump it so a late reply is dropped.
  int _requestId = 0;

  /// Transactions the last search or find tool found, kept between answers so the model can show them.
  final AiFoundTransactions _found = AiFoundTransactions();

  /// Controller for the text input field used for manual queries.
  final TextEditingController _textController = TextEditingController();

  /// History of all chat messages in the conversation.
  List<ChatMessage> _chatHistory = <ChatMessage>[];

  /// Controller for the chat list scroll view to enable auto-scrolling.
  final ScrollController _scrollController = ScrollController();

  /// Size in tokens of the last answered prompt, as reported by Ollama; 0 until one is answered.
  int _lastPromptTokenCount = 0;

  /// True when all available accounts are selected for chat context.
  bool _allAccountsSelected = true;

  /// Explicitly selected account ids when [_allAccountsSelected] is false.
  final Set<int> _selectedAccountIds = <int>{};

  /// Delays saving the prompt draft until typing pauses, so each keystroke does not write the preferences.
  final Debouncer _promptDraftDebouncer = Debouncer();

  /// Saves the prompt draft once the user pauses typing.
  void _onPromptDraftChanged() => _promptDraftDebouncer.run(_savePromptDraft);

  /// Persists the prompt draft text to preferences.
  void _savePromptDraft() {
    unawaited(
      PreferenceController.to.setString(
        _aiPromptDraftPreferenceKey,
        _textController.text,
        true,
      ),
    );
  }

  /// Restores prompt draft text from preferences into the input field.
  void _restorePromptDraft() {
    final String draft = PreferenceController.to.getString(_aiPromptDraftPreferenceKey, '');
    if (draft.isEmpty) {
      return;
    }

    _textController
      ..text = draft
      ..selection = TextSelection.collapsed(offset: draft.length);
  }

  /// Persists account selection state used for AI prompt context.
  void _persistPromptAccountSelection() {
    final String selectedAccountIdsAsString = _selectedAccountIds.join(',');
    unawaited(PreferenceController.to.setBool(_aiAllAccountsSelectedPreferenceKey, _allAccountsSelected));
    unawaited(
      PreferenceController.to.setString(
        _aiSelectedAccountIdsPreferenceKey,
        selectedAccountIdsAsString,
        true,
      ),
    );
  }

  /// Restores account selection state from preferences for AI prompt context.
  void _restorePromptAccountSelection() {
    final bool storedAllAccountsSelected = PreferenceController.to.getBool(_aiAllAccountsSelectedPreferenceKey, true);
    final String selectedAccountIdsAsString = PreferenceController.to.getString(
      _aiSelectedAccountIdsPreferenceKey,
      '',
    );

    final Set<int> availableAccountIds = _getSelectablePromptAccounts()
        .map((Account account) => account.uniqueId)
        .toSet();
    final Set<int> restoredSelectedIds = selectedAccountIdsAsString
        .split(',')
        .map((String value) => int.tryParse(value))
        .whereType<int>()
        .where(availableAccountIds.contains)
        .toSet();

    _selectedAccountIds
      ..clear()
      ..addAll(restoredSelectedIds);

    _allAccountsSelected = storedAllAccountsSelected || _selectedAccountIds.isEmpty;
    if (_allAccountsSelected) {
      _selectedAccountIds.clear();
    }

    _persistPromptAccountSelection();
  }

  /// Initializes the AI assistant state.
  ///
  /// Loads the previously selected AI model from preferences and restores
  /// any saved conversation context for that model. Then checks the Ollama
  /// service status to ensure AI functionality is available; where the chat
  /// cannot run (see [OllamaService.isAvailableOnThisPlatform]), skips all of that.
  @override
  void initState() {
    super.initState();
    _findingsChanges.addListener(_onFindingsChanged);
    _restorePromptDraft();
    _restorePromptAccountSelection();
    _textController.addListener(_onPromptDraftChanged);

    if (!OllamaService.isAvailableOnThisPlatform) {
      return;
    }
    // Load the selected model from preferences first
    OllamaService.getLastUserSelectedModel().then((_) async {
      // Histories saved by older versions can be huge enough to make every preference write slow.
      await OllamaService.compactSavedConversations();
      if (!mounted) {
        return;
      }
      // The status check can switch models (none saved yet, or the saved one is gone),
      // and history is kept per model, so load the conversation after it.
      await _checkOllamaStatus();
      await _loadModelConversation();
    });
  }

  @override
  void dispose() {
    _findingsChanges.removeListener(_onFindingsChanged);
    _textController.removeListener(_onPromptDraftChanged);
    // Save what is still waiting for a pause in typing.
    _promptDraftDebouncer.cancel();
    _savePromptDraft();
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  /// Scrolls the chat list to the bottom after the next frame.
  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: DurationInMs.normal),
          curve: Curves.easeOut,
        );
      }
    });
  }

  /// Clears the conversation on screen and its saved history.
  Future<void> _clearChat() async {
    setState(() {
      _chatHistory.clear();
      _lastPromptTokenCount = 0;
    });
    await OllamaService.saveChatHistory(<ChatMessage>[]);
  }

  @override
  Widget buildHeader([Widget? child]) {
    final int questionCount = _chatHistory.where((ChatMessage message) => message.type == ChatFrom.user).length;

    return ViewAiHeader(
      showChatControls: _mode == _chatMode && OllamaService.isAvailableOnThisPlatform,
      availableModels: OllamaService.availableModels,
      selectedModel: OllamaService.selectedModel,
      onModelSelected: (String selectedModel) async {
        setState(() {}); // Refresh to update the selected model display
        OllamaService.selectedModel = selectedModel;
        await OllamaService.saveSelectedModel(selectedModel);
        await _loadModelConversation();
      },
      onClearChat: () => showConfirmationDialog(
        context: context,
        title: AppL10n.tr(AppTranslationKeys.clearConversation),
        question: AppL10n.tr(AppTranslationKeys.clearConversationQuestion),
        buttonText: AppL10n.tr(AppTranslationKeys.clearConversation),
        isDestructive: true,
        onConfirmation: () => unawaited(_clearChat()),
      ),
      onCopyConversation: _chatHistory.isEmpty
          ? null
          : () => copyToClipboardAndInformUser(context, chatThreadAsPlainText(_chatHistory)),
      questionCount: questionCount,
      contextTokensCount: _lastPromptTokenCount,
    );
  }

  @override
  Widget buildViewContent(Widget child) {
    final List<SuggestionGroup> groups = _groupsWithFindings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // With no findings there is nothing to choose between.
        if (groups.isNotEmpty)
          Padding(
            padding: const EdgeInsets.all(SizeForPadding.normal),
            // Scrolls sideways when the captions are wider than a small screen, so they never wrap.
            child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: _buildModeSelector(groups)),
          ),
        Expanded(
          child: _mode == _chatMode
              ? _buildChatContent()
              : BookkeepingSuggestionsPanel(
                  key: ValueKey<int>(_mode),
                  group: SuggestionGroup.values[_mode],
                  data: widget.data,
                ),
        ),
      ],
    );
  }

  /// Builds the selector of the [groups] with findings and the chat; each group caption counts its findings waiting.
  Widget _buildModeSelector(List<SuggestionGroup> groups) {
    return mySegmentSelector(
      context: context,
      segments: <ButtonSegment<int>>[
        for (final SuggestionGroup group in groups)
          ButtonSegment<int>(
            value: group.index,
            label: Text(
              AppL10n.tr(
                _groupCaptionKeys[group]!,
                params: <String, String>{'count': '${BookkeepingAdvisor.instance.countOf(group)}'},
              ),
            ),
          ),
        ButtonSegment<int>(value: _chatMode, label: Text(AppL10n.tr(AppTranslationKeys.assistantChatTab))),
      ],
      selectedId: _mode,
      onSelectionChanged: _selectMode,
      // Captions of very different lengths: each as wide as its own, so they fit a desktop window.
      isProportional: true,
    );
  }

  /// Builds the chat with the AI model, the steps to install and start Ollama, or, where the chat cannot run,
  /// where to get the desktop app that runs it.
  Widget _buildChatContent() {
    if (!OllamaService.isAvailableOnThisPlatform) {
      return const AiChatDesktopOnly();
    }
    if (_isChecking) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: SizeForPadding.massive,
          children: <Widget>[
            MySvg(
              assetName: 'ollama.svg',
              size: SizeForIcon.large,
              color: getColorTheme(context).primary,
            ),
            Text(AppL10n.tr(AppTranslationKeys.checkingOllamaStatus)),
            const WorkingIndicator(
              size: SizeForIcon.large,
            ),
          ],
        ),
      );
    }

    if (!_isOllamaInstalled || !_isOllamaRunning) {
      return ViewAIInstructions(
        isOllamaInstalled: _isOllamaInstalled,
        isOllamaRunning: _isOllamaRunning,
        onInstall: () => OllamaService.installOllama(),
        onCheckStatus: _checkOllamaStatus,
      );
    }

    return Container(
      color: getColorTheme(context).surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: _chatListView(),
          ),
          ChatInputArea(
            onSendPrompt: _submitPrompt,
            isProcessing: _isProcessingPrompt,
            onCancel: () async {
              _requestId++;
              OllamaService.cancelPayload();
              _appendChatHistory(AppL10n.tr(AppTranslationKeys.requestWasCancelled), ChatFrom.ai);
              await OllamaService.saveChatHistory(_chatHistory);
              setState(() {
                _isProcessingPrompt = false;
              });
            },
            inputController: _textController,
            accountGroupsByLabel: _getPromptAccountGroups(),
            selectedAccountIds: _selectedAccountIds,
            selectAllAccounts: _allAccountsSelected,
            onToggleAccountSelection: _toggleAccountSelection,
            onToggleSelectAllAccounts: _selectAllAccounts,
          ),
        ],
      ),
    );
  }

  /// Submits a user prompt to Ollama and appends responses to chat history.
  Future<void> _submitPrompt(String promptAsked) async {
    if (!_isOllamaRunning) {
      setState(() {});
      return;
    }
    // Clear input textfield
    _textController.clear();
    await PreferenceController.to.remove(_aiPromptDraftPreferenceKey);

    // Ensure the prompt is valid UTF-8
    final String question = utf8.decode(utf8.encode(promptAsked));

    // Models that can call tools look up only what they need; others get the selected accounts' data.
    final bool useTools = await OllamaService.supportsTools(OllamaService.selectedModel);
    final List<Map<String, dynamic>> toolMessages = useTools
        ? aiToolConversationStart(
            question: question,
            history: _recentHistory(),
            focusedAccounts: _allAccountsSelected ? <Account>[] : _getSelectedPromptAccounts(),
          )
        : <Map<String, dynamic>>[];
    // The tool conversation grows in place, so the details popup shows every tool call and result.
    final Map<String, dynamic> payload = useTools
        ? <String, dynamic>{'model': OllamaService.selectedModel, SharedStrings.payloadKeyMessages: toolMessages}
        : _buildPromptPayload(question);

    // Add user message to chat history
    final int requestId = ++_requestId;
    _appendChatHistory(question, ChatFrom.user, payload: payload);
    await OllamaService.saveChatHistory(_chatHistory);
    if (!mounted) {
      return;
    }
    setState(() {
      _isProcessingPrompt = true;
    });

    /// Returns true while this prompt is still the one the view is waiting for (not cancelled, not left).
    bool isCurrent() => mounted && requestId == _requestId;

    try {
      final List<AiChatAction> actions = <AiChatAction>[];
      final ({String text, int promptTokens})? reply = useTools
          ? await _askWithTools(toolMessages, actions, isCurrent)
          : await _askWithPrompt(payload);
      if (reply == null || !isCurrent()) {
        return;
      }
      _appendChatHistory(reply.text, ChatFrom.ai, actions: actions);
      setState(() {
        _isProcessingPrompt = false;
        _lastPromptTokenCount = reply.promptTokens;
      });
      await OllamaService.saveChatHistory(_chatHistory);
    } catch (e) {
      if (!isCurrent()) {
        return;
      }
      _appendChatHistory(
        AppL10n.tr(
          AppTranslationKeys.errorWithReason,
          params: <String, String>{'reason': e.toString()},
        ),
        ChatFrom.ai,
      );
      await OllamaService.saveChatHistory(_chatHistory);
      if (mounted) {
        setState(() {
          _isProcessingPrompt = false;
        });
      }
    }
  }

  /// Loads the selected model's saved chat history, then shows it.
  Future<void> _loadModelConversation() async {
    List<ChatMessage> chatHistory;
    try {
      chatHistory = await OllamaService.loadChatHistory();
    } catch (e) {
      // Fall back to an empty conversation rather than failing the view.
      chatHistory = <ChatMessage>[];
      AppLogger.error(module: 'ai_view', operation: '_loadModelConversation', error: e);
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _chatHistory = chatHistory;
      _lastPromptTokenCount = 0;
    });
    jumpToScrollEnd(_scrollController);
  }

  /// Answers with a tool conversation over [messages]: the model looks up what it needs, adds to
  /// [actions] the views it offers to open, and proposes changes the user confirms. When the answer found
  /// transactions but offers no Transactions view, adds a button that shows them. Returns null when
  /// [isCurrent] turns false (cancelled or left).
  Future<({String text, int promptTokens})?> _askWithTools(
    List<Map<String, dynamic>> messages,
    List<AiChatAction> actions,
    bool Function() isCurrent,
  ) async {
    final int foundBefore = _found.version;
    final ({String text, int promptTokens})? answer = await AiToolChatService(
      tools: <AiTool>[
        ...aiDataTools(widget.data, _found),
        ...aiAnalysisTools(widget.data, _found),
        ...aiUiHookTools(widget.data, actions, _found),
        ...aiWriteTools(widget.data, _confirmChange),
      ],
      isCancelled: () => !isCurrent(),
    ).answer(messages);
    final bool foundNow = _found.version != foundBefore && _found.ids.isNotEmpty;
    if (answer != null && foundNow && !actions.any((AiChatAction a) => a.viewId == ViewId.viewTransactions)) {
      actions.add(
        aiShowTransactionsAction(
          _found.ids,
          AppL10n.tr(
            AppTranslationKeys.aiShowFoundTransactions,
            params: <String, String>{'count': '${_found.ids.length}'},
          ),
        ),
      );
    }
    return answer;
  }

  /// Answers with one prompt carrying the selected accounts' data, for models that cannot call tools.
  Future<({String text, int promptTokens})> _askWithPrompt(Map<String, dynamic> payload) async {
    final Map<String, dynamic> jsonResponse = await OllamaService.sendPayload(payload);
    if (!jsonResponse.containsKey(SharedStrings.payloadKeyResponse)) {
      return (text: AppL10n.tr(AppTranslationKeys.errorInvalidResponseFromOllama), promptTokens: 0);
    }
    return (
      text: (jsonResponse[SharedStrings.payloadKeyResponse] as String).trim(),
      promptTokens: (jsonResponse[SharedStrings.payloadKeyPromptEvalCount] as int?) ?? 0,
    );
  }

  /// Returns the one-prompt request for [question]: the selected accounts' data, a recap of the recent
  /// messages, then the question.
  Map<String, dynamic> _buildPromptPayload(String question) {
    final String accountContextForPrompt = _buildPromptAccountContext(_getSelectedPromptAccounts());

    // The account data comes first so follow-ups with the same selection start with the same text,
    // which Ollama reuses from its cache instead of reading it again.
    final String aiPrompt =
        '''
You have been provided with financial data containing accounts and transactions (dates and amounts).

  $_promptAccountSectionHeader
  $accountContextForPrompt
${_buildConversationRecap()}
Answer this question directly using the financial data you learned: $question

Guidelines:
- Use ONLY the account and transaction data provided
- Answer in plain English
- Be concise and direct
- List specific account names and amounts when asked
- Do NOT add generic financial advice
- Do NOT introduce yourself or talk about capabilities
- Focus only on the financial data and the specific question asked

Answer the question:''';

    return <String, dynamic>{
      'model': OllamaService.selectedModel,
      'messages': <Map<String, String>>[
        <String, String>{
          'role': SharedStrings.payloadRoleUser,
          'content': aiPrompt,
        },
      ],
      'stream': false,
    };
  }

  /// Asks the user to apply a change the AI proposes; false when the view is gone.
  Future<bool> _confirmChange({required String summary, required List<String> details}) async {
    if (!mounted) {
      return false;
    }
    return showAiChangeConfirmDialog(context, summary: summary, details: details);
  }

  /// Returns the last [_recapMessageCount] chat messages, which give follow-up questions their meaning.
  List<ChatMessage> _recentHistory() {
    final int firstIndex = _chatHistory.length > _recapMessageCount ? _chatHistory.length - _recapMessageCount : 0;
    return _chatHistory.sublist(firstIndex);
  }

  /// Returns the [_recentHistory] as text under [_promptRecapHeader], or an empty string when there is
  /// none, so follow-up questions keep their meaning without re-sending earlier prompts' account data.
  String _buildConversationRecap() {
    if (_chatHistory.isEmpty) {
      return '';
    }
    final StringBuffer recap = StringBuffer()
      ..writeln()
      ..writeln(_promptRecapHeader);
    for (final ChatMessage message in _recentHistory()) {
      final String prefix = message.type == ChatFrom.user
          ? SharedStrings.promptPrefixUser
          : SharedStrings.promptPrefixAssistant;
      recap.writeln('$prefix${message.message}');
    }
    return recap.toString();
  }

  /// Returns sorted, open real accounts available for AI prompt context.
  List<Account> _getSelectablePromptAccounts() {
    final List<Account> accounts = widget.data.accounts.getOpenRealAccounts();
    accounts.sort(
      (Account left, Account right) =>
          left.fieldName.value.toLowerCase().compareTo(right.fieldName.value.toLowerCase()),
    );
    return accounts;
  }

  /// Returns account options grouped by account type label.
  Map<String, Map<int, String>> _getPromptAccountGroups() {
    final List<Account> accounts = _getSelectablePromptAccounts();
    final Map<AccountType, List<Account>> groupedAccounts = <AccountType, List<Account>>{};

    for (final Account account in accounts) {
      final List<Account> bucket = groupedAccounts.putIfAbsent(account.fieldType.value, () => <Account>[]);
      bucket.add(account);
    }

    final List<AccountType> sortedTypes = groupedAccounts.keys.toList()
      ..sort(
        (AccountType left, AccountType right) =>
            getTypeAsText(left).toLowerCase().compareTo(getTypeAsText(right).toLowerCase()),
      );

    return <String, Map<int, String>>{
      for (final AccountType type in sortedTypes)
        getTypeAsText(type): <int, String>{
          for (final Account account in groupedAccounts[type]!) account.uniqueId: account.fieldName.value,
        },
    };
  }

  /// Returns accounts selected for inclusion in the AI prompt context.
  List<Account> _getSelectedPromptAccounts() {
    final List<Account> availableAccounts = _getSelectablePromptAccounts();
    if (_allAccountsSelected) {
      return availableAccounts;
    }

    final List<Account> selected = availableAccounts
        .where((Account account) => _selectedAccountIds.contains(account.uniqueId))
        .toList();

    // Keep context usable when stale selections no longer match current accounts.
    if (selected.isEmpty) {
      return availableAccounts;
    }

    return selected;
  }

  /// Marks all available accounts as selected for prompt context.
  void _selectAllAccounts() {
    setState(() {
      _allAccountsSelected = true;
      _selectedAccountIds.clear();
    });
    _persistPromptAccountSelection();
  }

  /// Toggles selection of a single account id for prompt context.
  void _toggleAccountSelection(int accountId) {
    setState(() {
      if (_allAccountsSelected) {
        _allAccountsSelected = false;
        _selectedAccountIds
          ..clear()
          ..add(accountId);
        return;
      }

      if (_selectedAccountIds.contains(accountId)) {
        _selectedAccountIds.remove(accountId);
      } else {
        _selectedAccountIds.add(accountId);
      }

      if (_selectedAccountIds.isEmpty) {
        _allAccountsSelected = true;
      }
    });
    _persistPromptAccountSelection();
  }

  /// Builds compact account and transaction context text for the current prompt.
  String _buildPromptAccountContext(List<Account> accounts) {
    if (accounts.isEmpty) {
      return _promptNoAccountDataLine;
    }

    final List<Map<String, Object>> accountsPayload = <Map<String, Object>>[];

    for (final Account account in accounts) {
      final List<Transaction> transactions = widget.data.accounts.getTransactions(account).toList()
        ..sort(
          (Transaction left, Transaction right) {
            final DateTime leftDate = left.fieldDateTime.value ?? DateTime.fromMillisecondsSinceEpoch(0);
            final DateTime rightDate = right.fieldDateTime.value ?? DateTime.fromMillisecondsSinceEpoch(0);
            return leftDate.compareTo(rightDate);
          },
        );

      final bool isTruncated = transactions.length > _maxTransactionsPerAccountInPrompt;
      final List<Transaction> includedTransactions = isTruncated
          ? transactions.sublist(transactions.length - _maxTransactionsPerAccountInPrompt)
          : transactions;

      final List<Map<String, Object?>> transactionsPayload = includedTransactions
          .map(
            (Transaction transaction) => <String, Object?>{
              'transaction_id': transaction.uniqueId,
              'date': transaction.dateTimeAsString,
              'amount': transaction.fieldAmount.value.asDouble(),
              'amount_display': transaction.amountAsString,
              'is_transfer': transaction.isTransfer,
              'payee_name': transaction.payeeName,
              'category_name': transaction.categoryName,
              'memo': transaction.fieldMemo.value,
              'description': transaction.oneLinePayeeAndDescription,
            },
          )
          .toList();

      accountsPayload.add(
        <String, Object>{
          'account_id': account.uniqueId,
          'account_name': account.fieldName.value,
          'account_type': getTypeAsText(account.fieldType.value),
          'total_transactions': transactions.length,
          'included_transactions': transactionsPayload.length,
          'is_truncated': isTruncated,
          'transactions': transactionsPayload,
        },
      );
    }

    final Map<String, Object> contextPayload = <String, Object>{
      'context_version': _promptContextVersion,
      'accounts_count': accountsPayload.length,
      'accounts': accountsPayload,
    };

    // Compact JSON: indentation made the prompt ~25% more tokens, and so slower to read.
    return jsonEncode(contextPayload);
  }

  /// Appends a message to chat history and triggers UI update.
  ///
  /// [text] is the message text to append.
  /// [source] is the source of the message (user or AI).
  /// [payload] is the payload sent to Ollama, if any.
  /// [actions] are the views an AI answer offers to open.
  void _appendChatHistory(
    String text,
    ChatFrom source, {
    Map<String, dynamic>? payload,
    List<AiChatAction> actions = const <AiChatAction>[],
  }) {
    _chatHistory.add(
      ChatMessage(
        message: text,
        type: source,
        timestamp: DateTime.now(),
        payloadSentToOllama: payload ?? <String, dynamic>{},
        actions: actions,
      ),
    );

    if (mounted) {
      setState(() {
        _scrollToBottom();
      });
    }
  }

  /// Checks Ollama installation/running status and updates UI state.
  Future<void> _checkOllamaStatus() async {
    setState(() => _isChecking = true);

    try {
      final OllamaStatus status = await OllamaService.checkOllamaStatus();
      _isOllamaInstalled = status.isInstalled;
      _isOllamaRunning = status.isRunning;
    } catch (e) {
      AppLogger.warning(
        module: 'ai_view',
        operation: '_checkOllamaStatus',
        message: e.toString(),
      );
      _isOllamaInstalled = false;
      _isOllamaRunning = false;
    }

    if (mounted) {
      setState(() => _isChecking = false);
    }
  }

  /// Builds the chat list view including history and processing indicator.
  Widget _chatListView() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(SizeForPadding.large),
      reverse: false,
      itemCount: _chatHistory.length + (_isProcessingPrompt ? 1 : 0) + (_chatHistory.isEmpty ? 1 : 0),
      itemBuilder: (BuildContext _, int index) {
        if (_chatHistory.isEmpty && !_isProcessingPrompt) {
          return Center(
            child: TextTitle(AppL10n.tr(AppTranslationKeys.welcomeToYourAiAccountant)),
          );
        }
        // Handle chat messages
        final int messageIndex = index - (_chatHistory.isEmpty ? 1 : 0);

        if (messageIndex < _chatHistory.length) {
          final ChatMessage message = _chatHistory[messageIndex];
          return ChatMessageWidget(
            message: message,
            data: widget.data,
            onToggleExpanded: () => setState(() {
              message.isExpanded = !message.isExpanded;
            }),
          );
        } else {
          // Show processing indicator
          return const ProcessingIndicator();
        }
      },
    );
  }
}
