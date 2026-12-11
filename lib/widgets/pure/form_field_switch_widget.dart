import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/widgets/pure/my_switch_widget.dart';

/// A form field showing the app's Liquid Glass [MySwitch].
class SwitchFormField extends FormField<bool> {
  SwitchFormField({
    required String title,
    required bool super.initialValue,
    required bool isReadOnly,
    required super.validator,
    required super.onSaved,
  }) : super(
         key: UniqueKey(),
         builder: (FormFieldState<bool> state) {
           return MySwitch(
             value: state.value!,
             onChanged: (bool value) {
               state.didChange(value);
               onSaved?.call(value);
             },
           );
         },
       );
}
