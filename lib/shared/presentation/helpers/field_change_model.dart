/// One field of a changed object, as a person reads it.
class FieldChange {
  /// Creates the change of the field labelled [label] from [before] to [after].
  const FieldChange({required this.label, required this.before, required this.after});

  /// The value once saved; empty for a deleted object.
  final String after;

  /// The value in the file; empty for an added object.
  final String before;

  /// The field's translated name, such as "Payee/Transfer".
  final String label;
}
