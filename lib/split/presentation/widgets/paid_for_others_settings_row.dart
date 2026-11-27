import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/app_icons.dart';
import '../../../core/design/hisaab_dimensions.dart';
import '../../../core/extensions/build_context_extensions.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../core/widgets/settings_row.dart';
import '../bloc/coming_back_bloc.dart';
import '../bloc/coming_back_state.dart';
import '../split_copy.dart';

/// The *Paid for others* row of Settings' *Money* group, under *Fix my number*: "₹3,300 to come
/// back" or "Nothing to come back", the always-there door to *Coming back* (SPEC FR-PO-5, D232).
/// It brings its own divider; needs a [ComingBackBloc] above it, and [onOpen] opens the page.
class PaidForOthersSettingsRow extends StatelessWidget {
  /// Creates the row; [onOpen] opens *Coming back*.
  const PaidForOthersSettingsRow({super.key, required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations strings = AppLocalizations.of(context);
    return Column(
      children: <Widget>[
        Divider(height: 1, thickness: 1, indent: HisaabSpacing.gutter, color: context.colors.hairline),
        BlocBuilder<ComingBackBloc, ComingBackState>(
          builder: (BuildContext context, ComingBackState state) {
            final String detail = switch (state) {
              ComingBackReady(:final total) when !total.isZero => strings.toComeBack(context.money.format(total)),
              _ => strings.nothingToComeBack,
            };
            final String spoken = switch (state) {
              ComingBackReady(:final total) when !total.isZero => strings.toComeBackSpoken(context.spoken(total)),
              _ => strings.nothingToComeBack,
            };
            return Semantics(
              container: true,
              button: true,
              onTap: onOpen,
              label: strings.spokenPair(strings.paidForOthersRow, spoken),
              excludeSemantics: true,
              child: SettingsRow(
                key: const ValueKey<String>('open-paid-for-others'),
                icon: AppIcons.people,
                label: strings.paidForOthersRow,
                detail: detail,
                onTap: onOpen,
              ),
            );
          },
        ),
      ],
    );
  }
}
