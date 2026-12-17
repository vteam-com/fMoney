import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/event_entity.dart';
import 'package:money/shared/domain/money_objects_collection_base.dart';

/// Represents events.
class Events extends MoneyObjects<Event> {
  /// Creates the collection of the Events table.
  Events() : super(tableName: SharedStrings.tableEvents, displayNameKey: AppTranslationKeys.events);

  @override
  Event instanceFromJson(MyJson json) {
    return Event.fromJson(json, data);
  }

  /// Creates and adds a new event with default values.
  Event addNewEvent() {
    // add a new Category
    final Event event = Event(
      id: -1,
      name: 'New event',
      dateBegin: DateTime.now(),
      dateEnd: DateTime.now(),
      people: '',
      memo: '',
      data: data,
    );

    appendNewMoneyObject(event);
    return event;
  }
}
