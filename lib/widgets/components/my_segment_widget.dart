import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/components/my_segmented_control_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';

const double _segmentVisualDensity = -4.0;

/// Fewest segments a sliding control needs: one alone has nothing to slide between.
const int _minimumSlidingSegments = 2;

/// Builds a segmented control: Apple's Liquid Glass [MySegmentedControl] when horizontal, a column of buttons
/// when vertical. Each segment shows its icon and label (either may be absent) and keeps its tooltip.
///
/// The selected segment is drawn in the accent color (primary, with onPrimary content), like the selected sidebar
/// row, so every selection in the app looks the same.
///
/// [isCompact] marks a secondary choice nested under a page's main one, as Apple does with a small control: each
/// segment is as wide as its own label, in smaller type.
Widget mySegmentSelector({
  required BuildContext context,
  required List<ButtonSegment<int>> segments,
  required int selectedId,

  /// returns the new selected segment ID
  required void Function(int) onSelectionChanged,
  Axis direction = Axis.horizontal,
  bool isCompact = false,
}) {
  if (segments.length < _minimumSlidingSegments) {
    // Nothing to choose between: a sliding control needs two segments, so show the only one as is. It still
    // takes its taps, as a selected segment would, so they do not reach what lies behind (a collapsible header).
    if (segments.isEmpty) {
      return const SizedBox.shrink();
    }
    final ButtonSegment<int> only = segments.single;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onSelectionChanged(only.value),
      child: _segmentContent(only),
    );
  }
  if (direction == Axis.horizontal) {
    return MySegmentedControl(
      groupValue: selectedId,
      proportionalWidth: isCompact,
      thumbColor: Theme.of(context).colorScheme.primary,
      onValueChanged: onSelectionChanged,
      children: <int, Widget>{
        for (final ButtonSegment<int> segment in segments)
          segment.value: _compactText(isCompact, _segmentContent(segment)),
      },
    );
  } else {
    // Vertical orientation - use Column of buttons
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: segments.map<Widget>((ButtonSegment<int> segment) {
        final bool isSelected = segment.value == selectedId;
        // ignore: a11y_button - one segment of the app's segmented control, drawn selected or not
        return TextButton(
          onPressed: () => onSelectionChanged(segment.value),
          style: ButtonStyle(
            backgroundColor: WidgetStateProperty.resolveWith<Color>((Set<WidgetState> _) {
              if (isSelected) {
                return Theme.of(context).colorScheme.primary;
              }
              return Colors.transparent;
            }),
            foregroundColor: WidgetStateProperty.resolveWith<Color>((Set<WidgetState> _) {
              if (isSelected) {
                return Theme.of(context).colorScheme.onPrimary;
              }
              return Theme.of(context).colorScheme.onSurface;
            }),
            visualDensity: const VisualDensity(
              horizontal: _segmentVisualDensity,
              vertical: _segmentVisualDensity,
            ),
            padding: const WidgetStatePropertyAll<EdgeInsetsGeometry?>(
              EdgeInsets.symmetric(
                horizontal: SizeForPadding.large,
                vertical: SizeForPadding.normal,
              ),
            ),
          ),
          child: isSelected ? onAccentColors(context, _segmentContent(segment)) : _segmentContent(segment),
        );
      }).toList(),
    );
  }
}

/// Sets [child] in the compact control's smaller type when [isCompact], else returns it as is.
Widget _compactText(bool isCompact, Widget child) {
  return isCompact
      ? DefaultTextStyle.merge(
          style: const TextStyle(fontSize: SizeForText.small),
          child: child,
        )
      : child;
}

/// The icon and label of [segment] side by side (either may be absent), under its tooltip when it has one.
Widget _segmentContent(ButtonSegment<int> segment) {
  final Widget content = segment.icon != null && segment.label != null
      ? Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            segment.icon!,
            gapMedium(),
            segment.label!,
          ],
        )
      : (segment.icon ?? segment.label!);
  final String? tooltip = segment.tooltip;
  return tooltip == null ? content : Tooltip(message: tooltip, child: content);
}

/// Builds a [mySegmentSelector] with one segment per entry of [values], in their order, with [selected] chosen.
///
/// Each segment is captioned [labelOf] its value, beside the icon [iconOf] gives when set. [iconsOnly] drops the
/// captions to fit a narrow room, keeping each as its segment's tooltip; it needs [iconOf].
Widget myEnumSegmentSelector<E extends Enum>({
  required BuildContext context,
  required List<E> values,
  required E selected,
  required String Function(E value) labelOf,
  required ValueChanged<E> onChanged,
  IconData Function(E value)? iconOf,
  bool iconsOnly = false,
  bool isCompact = false,
}) {
  // Icons only needs icons, or the segments would be empty.
  assert(!iconsOnly || iconOf != null);
  return mySegmentSelector(
    context: context,
    isCompact: isCompact,
    segments: <ButtonSegment<int>>[
      for (final E value in values)
        ButtonSegment<int>(
          value: value.index,
          icon: iconOf == null ? null : Icon(iconOf(value)),
          label: iconsOnly ? null : Text(labelOf(value)),
          tooltip: iconsOnly ? labelOf(value) : null,
        ),
    ],
    selectedId: selected.index,
    onSelectionChanged: (int index) => onChanged(values.firstWhere((E value) => value.index == index)),
  );
}
