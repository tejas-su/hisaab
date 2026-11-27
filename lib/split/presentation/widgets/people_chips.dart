import 'package:material_ui/material_ui.dart';

import '../../../core/design/hisaab_dimensions.dart';
import '../../../core/widgets/hisaab_chip.dart';
import '../../../core/widgets/shake.dart';
import '../../../ledger/ledger.dart';
import 'name_field.dart';

/// The name chips, most recently used first, then the *+ Name* chip (FR-PO-3).
///
/// A picked chip fills `ink` with a check (D88, D100) and every chip announces whether it is
/// picked. The group shakes when a pick or a name is refused (E169).
class PeopleChips extends StatelessWidget {
  const PeopleChips({
    super.key,
    required this.people,
    required this.picked,
    required this.rejections,
    required this.namesAdded,
    required this.onToggle,
    required this.onName,
  });

  final List<Person> people;
  final List<int> picked;

  /// Counts refused picks and names; each change shakes the chips.
  final int rejections;

  /// Counts names taken; each change closes the name field.
  final int namesAdded;
  final ValueChanged<int> onToggle;
  final ValueChanged<String> onName;

  @override
  Widget build(BuildContext context) => Shake(
    trigger: rejections,
    child: Wrap(
      spacing: HisaabSpacing.s,
      runSpacing: HisaabSpacing.s,
      children: <Widget>[
        ...people.map(
          (Person person) => HisaabChip(
            key: ValueKey<String>('split-chip-${person.id}'),
            label: person.name,
            selected: picked.contains(person.id),
            toggles: true,
            onPressed: () => onToggle(person.id),
          ),
        ),
        NameField(namesAdded: namesAdded, onSubmitted: onName),
      ],
    ),
  );
}
