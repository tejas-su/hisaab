import 'package:material_ui/material_ui.dart';

import '../../../core/design/app_icon.dart';
import '../../../core/design/app_icons.dart';
import '../../../core/design/hisaab_dimensions.dart';
import '../../../core/design/hisaab_shapes.dart';
import '../../../core/design/hisaab_type.dart';
import '../../../core/extensions/build_context_extensions.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/pressable.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../ledger/ledger.dart';
import '../split_copy.dart';

/// One person on *Coming back* (FR-PO-5), in the due-soon row's `sunk` shape: their initial in the
/// well, the name over [detail] ("Movie, Cab, Dinner · since 18 Oct"), what they owe and a chevron.
/// A tap calls [onPressed], which opens their slip.
class PersonRow extends StatelessWidget {
  const PersonRow({super.key, required this.balance, required this.detail, required this.onPressed});

  final PersonBalance balance;
  final String detail;
  final VoidCallback onPressed;

  static const double _minHeight = 64;
  static const double _radius = 18;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations strings = AppLocalizations.of(context);
    final String name = balance.person.name;
    return Pressable(
      semanticLabel: strings.spokenPair(strings.spokenPair(name, context.spoken(balance.owed)), detail),
      focusRadius: _radius,
      onPressed: onPressed,
      builder: (BuildContext context, bool pressed) => Container(
        constraints: const BoxConstraints(minHeight: _minHeight),
        padding: const EdgeInsetsDirectional.fromSTEB(HisaabSpacing.m, HisaabSpacing.s, HisaabSpacing.m, HisaabSpacing.s),
        decoration: ShapeDecoration(
          color: pressed ? context.colors.hairline : context.colors.sunk,
          shape: HisaabShapes.squircle(_radius),
        ),
        child: Row(
          children: <Widget>[
            _well(context, name),
            const SizedBox(width: HisaabSpacing.m),
            Expanded(child: _words(context, name)),
            const SizedBox(width: HisaabSpacing.s),
            AmountText(balance.owed, roll: false, style: HisaabType.rowAmount(context.colors.ink)),
            const SizedBox(width: HisaabSpacing.xs),
            AppIcon(AppIcons.next, size: 18, color: context.colors.ink2),
          ],
        ),
      ),
    );
  }

  Widget _well(BuildContext context, String name) => Container(
    width: HisaabSizes.iconWell,
    height: HisaabSizes.iconWell,
    alignment: Alignment.center,
    decoration: ShapeDecoration(color: context.colors.surface, shape: HisaabShapes.squircle(HisaabRadii.chip)),
    child: Text(name.characters.first.toUpperCase(), style: Theme.of(context).textTheme.titleMedium),
  );

  Widget _words(BuildContext context, String name) {
    final TextTheme text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(name, style: text.bodyLarge),
        Text(detail, style: text.bodySmall?.copyWith(color: context.colors.ink2)),
      ],
    );
  }
}
