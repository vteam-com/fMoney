import 'package:flutter/widgets.dart';

/// One pivot toggle of a list view: its widget key, its label and the [filter] it applies to the list.
class ViewPivot<F> {
  /// Creates a pivot labeled by the translation key [labelKey] that applies [filter].
  const ViewPivot({this.key, required this.labelKey, required this.filter});

  /// What the pivot keeps in the list, such as the types it lists.
  final F filter;

  /// Key of the pivot's toggle, which the integration tests tap.
  final Key? key;

  /// Translation key of the pivot's label.
  final String labelKey;
}
