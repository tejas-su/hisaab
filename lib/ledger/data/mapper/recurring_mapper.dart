import 'package:fpdart/fpdart.dart';

import '../../../core/db/db_schema.dart';
import '../../../core/errors/failure.dart';
import '../../../core/money/currency_spec.dart';
import '../../../core/money/money.dart';
import '../../../core/time/calendar_date.dart';
import '../../domain/entities/amount_mode.dart';
import '../../domain/entities/bill_icon.dart';
import '../../domain/entities/card_interest.dart';
import '../../domain/entities/entry_kind.dart';
import '../../domain/entities/frequency.dart';
import '../../domain/entities/recurring_draft.dart';
import '../../domain/entities/recurring_rule.dart';
import '../../domain/entities/schedule.dart';
import '../model/recurring_model.dart';
import 'entry_kind_mapper.dart';

/// Converts between [RecurringModel] rows and recurring rule entities.
abstract final class RecurringMapper {
  /// Returns [Right] with the rule, or [Left] with `InvalidDataFailure` for an unknown kind,
  /// amount mode, frequency or currency, a bad date or a row without an id.
  static Either<Failure, RecurringRule> toEntity(RecurringModel model) => CurrencySpec.fromCode(model.currency).flatMap(
        (CurrencySpec currency) => EntryKindMapper.fromValue(model.kind).flatMap(
          (EntryKind kind) => _amountModeOf(model.amountMode).flatMap(
            (AmountMode amountMode) => _frequencyOf(model.frequency).flatMap(
            (Frequency frequency) => CalendarDate.parse(model.anchorDate).flatMap(
              (CalendarDate anchor) => CalendarDate.parse(model.nextDue).flatMap(
                (CalendarDate nextDue) => _reachedOnOf(model.targetReachedOn).flatMap(
                  (Option<CalendarDate> reachedOn) => Option<int>.fromNullable(model.id)
                    .toEither<Failure>(() => const InvalidDataFailure('Recurring row without an id'))
                    .map(
                      (int id) => RecurringRule(
                        id: id,
                        label: model.label,
                        amount: Money(model.amountMinor, currency: currency),
                        kind: kind,
                        categoryId: model.categoryId,
                        schedule: Schedule(frequency: frequency, anchor: anchor, lastDayOfMonth: model.lastDayOfMonth),
                        nextDue: nextDue,
                        isIncomeSource: model.isIncomeSource,
                        // why: an icon from a newer version maps to none, so the bill still loads.
                        icon: BillIcon.fromValue(model.icon),
                        amountMode: amountMode,
                        target: _moneyOf(model.targetMinor, currency),
                        targetReachedFor: _moneyOf(model.targetReachedFor, currency),
                        targetReachedOn: reachedOn,
                        cardLimit: _moneyOf(model.cardLimitMinor, currency),
                        // why: a rate outside 1 to 999 can't be stored (CHECK), so none only guards a hand-edited file.
                        cardInterest: Option<int>.fromNullable(model.cardInterestBp).flatMap(CardInterest.of),
                      ),
                    ),
                ),
              ),
            ),
          ),
        ),
          ),
      );

  /// The row for [draft]: a new rule, or rule [id] when given.
  static RecurringModel toModel(RecurringDraft draft, {int? id}) => RecurringModel(
        id: id,
        label: draft.label,
        amountMinor: draft.amount.amountMinor,
        currency: draft.amount.currency.code,
        kind: EntryKindMapper.toValue(draft.kind),
        categoryId: draft.categoryId,
        frequency: _valueOf(draft.schedule.frequency),
        anchorDate: draft.schedule.anchor.toIso(),
        lastDayOfMonth: draft.schedule.lastDayOfMonth,
        nextDue: draft.nextDue.toIso(),
        isIncomeSource: draft.isIncomeSource,
        icon: draft.icon.map((BillIcon icon) => icon.value).toNullable(),
        targetMinor: draft.target.map((Money m) => m.amountMinor).toNullable(),
        targetReachedFor: draft.targetReachedFor.map((Money m) => m.amountMinor).toNullable(),
        targetReachedOn: draft.targetReachedOn.map((CalendarDate d) => d.toIso()).toNullable(),
        cardLimitMinor: draft.cardLimit.map((Money m) => m.amountMinor).toNullable(),
        cardInterestBp: draft.cardInterest.map((CardInterest i) => i.hundredths).toNullable(),
        amountMode: switch (draft.amountMode) {
          AmountMode.fixed => AmountModeValues.fixed,
          AmountMode.varies => AmountModeValues.varies,
          AmountMode.card => AmountModeValues.card,
        },
      );

  static Option<Money> _moneyOf(int? minor, CurrencySpec currency) =>
      Option<int>.fromNullable(minor).map((int value) => Money(value, currency: currency));

  static Either<Failure, Option<CalendarDate>> _reachedOnOf(String? iso) => iso == null
      ? Either<Failure, Option<CalendarDate>>.right(const Option<CalendarDate>.none())
      : CalendarDate.parse(iso).map(Option<CalendarDate>.of);

  static Either<Failure, AmountMode> _amountModeOf(String value) => switch (value) {
        AmountModeValues.fixed => Either<Failure, AmountMode>.right(AmountMode.fixed),
        AmountModeValues.varies => Either<Failure, AmountMode>.right(AmountMode.varies),
        AmountModeValues.card => Either<Failure, AmountMode>.right(AmountMode.card),
        _ => Either<Failure, AmountMode>.left(InvalidDataFailure('Unknown amount mode "$value"')),
      };

  static String _valueOf(Frequency frequency) => switch (frequency) {
        Frequency.weekly => FrequencyValues.weekly,
        Frequency.biweekly => FrequencyValues.biweekly,
        Frequency.monthly => FrequencyValues.monthly,
        Frequency.yearly => FrequencyValues.yearly,
      };

  static Either<Failure, Frequency> _frequencyOf(String value) => Option<Frequency>.fromNullable(
        Frequency.values.where((Frequency frequency) => _valueOf(frequency) == value).firstOrNull,
      ).toEither<Failure>(() => InvalidDataFailure('Unknown frequency "$value"'));
}
