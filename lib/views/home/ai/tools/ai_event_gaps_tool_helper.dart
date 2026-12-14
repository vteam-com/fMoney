// ignore: fcheck_hardcoded_strings
// Tool names, descriptions and results are written for the AI model, in English; the user never sees them.
import 'package:money/helpers/date_helper.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/event_entity.dart';
import 'package:money/views/home/ai/tools/ai_tool_args_helper.dart';
import 'package:money/views/home/ai/tools/ai_tool_model.dart';

/// Argument: part of the event names to check.
const String _argSearch = 'search';

/// Separates the group from the rest of an event name, as in "Home:Spain:Madrid".
const String _groupSeparator = ':';

/// Returns the tool that finds gaps and overlaps between the events of each group (the first part of their
/// name, like "Home" in "Home:Spain:Madrid") of [data], so the model can propose begin or end dates that make them
/// meet.
AiTool aiEventGapsTool(Data data) => AiTool(
  name: 'find_event_gaps',
  description:
      'Finds gaps (days no event covers) and overlaps (days two events cover) between events of the same group: '
      'the first part of their name, like "Home" in "Home:Spain:Madrid". Events meet when one ends the day before '
      'the next begins. An event with no end is ongoing until today. Each finding has a suggested_fix (the earlier '
      'event ends the day before the next begins), unless the second event lies inside the first or both begin the '
      'same day. When the user asked to fix them, call update_event with each suggested_fix right away: the user confirms each in a dialog.',
  parameters: <String, Map<String, Object>>{
    _argSearch: aiStringParam('Only events whose name contains this, e.g. "Home". Omit to check every group.'),
  },
  run: (Map<String, dynamic> args) async => _findEventGaps(args.stringArg(_argSearch).toLowerCase(), data),
);

/// Returns the gaps and overlaps between the events of [data] whose name contains [search], within each group.
Map<String, Object> _findEventGaps(String search, Data data) {
  final Map<String, List<Event>> groups = <String, List<Event>>{};
  for (final Event event in data.events.iterableList()) {
    if (event.fieldDateBegin.value != null && event.fieldName.value.toLowerCase().contains(search)) {
      groups.putIfAbsent(event.fieldName.value.split(_groupSeparator).first, () => <Event>[]).add(event);
    }
  }
  final List<Map<String, Object>> findings = <Map<String, Object>>[
    for (final MapEntry<String, List<Event>> group in groups.entries) ..._groupFindings(group.key, group.value),
  ];
  return <String, Object>{
    'groups_checked': groups.keys.toList(),
    'findings': findings,
    if (findings.isEmpty) 'note': 'No gap or overlap: the events of each group meet.',
  };
}

/// Returns the gaps and overlaps between [events] of [group], in date order: each event is compared with the
/// one, among those before it, that ends last, so an overlap with a long event is found too.
List<Map<String, Object>> _groupFindings(String group, List<Event> events) {
  events.sort((Event a, Event b) => a.fieldDateBegin.value!.compareTo(b.fieldDateBegin.value!));
  final List<Map<String, Object>> findings = <Map<String, Object>>[];
  Event? latest;
  for (final Event event in events) {
    if (latest != null) {
      final DateTime latestEnd = _endOf(latest);
      final DateTime begin = _day(event.fieldDateBegin.value!);
      final DateTime dayAfter = latestEnd.add(const Duration(days: 1));
      final DateTime dayBefore = begin.subtract(const Duration(days: 1));
      if (begin.isAfter(dayAfter)) {
        findings.add(_finding('gap', group, latest, event, dayAfter, dayBefore, fixEnd: dayBefore));
      } else if (!begin.isAfter(latestEnd)) {
        final DateTime end = _endOf(event);
        final DateTime overlapEnd = end.isBefore(latestEnd) ? end : latestEnd;
        // Ending the first event earlier would also cut what it covers after an event that lies inside it, and
        // cannot end it before it begins when both begin the same day: the user must choose.
        final bool inside = latest.fieldDateEnd.value != null && end.isBefore(latestEnd);
        final bool sameBegin = dayBefore.isBefore(_day(latest.fieldDateBegin.value!));
        findings.add(
          _finding('overlap', group, latest, event, begin, overlapEnd, fixEnd: inside || sameBegin ? null : dayBefore),
        );
      }
    }
    if (latest == null || _endOf(event).isAfter(_endOf(latest))) {
      latest = event;
    }
  }
  return findings;
}

/// Returns one finding of [kind] in [group] between [first] and [second], covering [from] to [to], with the
/// update_event change that ends [first] on [fixEnd] when there is one.
Map<String, Object> _finding(
  String kind,
  String group,
  Event first,
  Event second,
  DateTime from,
  DateTime to, {
  required DateTime? fixEnd,
}) {
  return <String, Object>{
    'kind': kind,
    'group': group,
    'first': _eventSummary(first),
    'second': _eventSummary(second),
    'from': dateToString(from),
    'to': dateToString(to),
    'days': to.difference(from).inDays + 1,
    if (fixEnd != null) 'suggested_fix': <String, Object>{'id': first.uniqueId, 'end': dateToString(fixEnd)},
  };
}

/// Returns the id, name and dates of [event] for a finding.
Map<String, Object> _eventSummary(Event event) => <String, Object>{
  'id': event.uniqueId,
  'name': event.fieldName.value,
  'begin': dateToString(event.fieldDateBegin.value),
  'end': event.fieldDateEnd.value == null ? 'ongoing' : dateToString(event.fieldDateEnd.value),
};

/// Returns the last day of [event]: its end, or today when it is ongoing.
DateTime _endOf(Event event) => _day(event.fieldDateEnd.value ?? DateTime.now());

/// Returns the calendar day of [date] in UTC, so day arithmetic is not shifted by daylight saving time.
DateTime _day(DateTime date) => DateTime.utc(date.year, date.month, date.day);
