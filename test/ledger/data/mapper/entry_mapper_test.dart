import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/ledger/data/mapper/entry_kind_mapper.dart';
import 'package:hisaab/ledger/data/mapper/entry_mapper.dart';
import 'package:hisaab/ledger/data/model/entry_model.dart';
import 'package:hisaab/ledger/domain/entities/entry.dart';
import 'package:hisaab/ledger/domain/entities/entry_share.dart';
import 'package:hisaab/ledger/domain/entities/entry_kind.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

const EntryModel _model = EntryModel(
  id: 4,
  amountMinor: 6000,
  currency: 'INR',
  kind: 'out',
  categoryId: 1,
  date: '2026-10-26',
  note: 'Chai',
  recurringId: 2,
  createdAt: '2026-10-26T10:30:00.000',
);

final Entry _entry = Entry(
  id: 4,
  amount: const Money(6000),
  kind: EntryKind.spent,
  categoryId: 1,
  date: const CalendarDate(2026, 10, 26),
  createdAt: DateTime(2026, 10, 26, 10, 30),
  note: 'Chai',
  recurringId: 2,
);

EntryModel _withModel({String? kind, String? currency, String? date, String? createdAt, bool noId = false}) => EntryModel(
      id: noId ? null : _model.id,
      amountMinor: _model.amountMinor,
      currency: currency ?? _model.currency,
      kind: kind ?? _model.kind,
      categoryId: _model.categoryId,
      date: date ?? _model.date,
      createdAt: createdAt ?? _model.createdAt,
    );

void main() {
  group('EntryMapper', () {
    test('maps a row to an entry', () {
      expect(EntryMapper.toEntity(_model), Either<Failure, Entry>.right(_entry));
    });

    test('maps an entry back to the same row', () {
      expect(
        EntryMapper.toModel(_entry.draft, createdAt: DateTime(2026, 10, 26, 10, 30), id: 4, recurringId: 2),
        _model,
      );
    });

    final List<(String, EntryModel)> bad = <(String, EntryModel)>[
      ('an unknown kind', _withModel(kind: 'sideways')),
      ('an unknown currency', _withModel(currency: 'XYZ')),
      ('a bad date', _withModel(date: '26/10/2026')),
      ('a bad created time', _withModel(createdAt: 'yesterday')),
      ('no id', _withModel(noId: true)),
    ];
    for (final (String name, EntryModel model) in bad) {
      test('returns InvalidDataFailure for $name', () {
        expect(EntryMapper.toEntity(model).getLeft().toNullable(), isA<InvalidDataFailure>());
      });
    }
  });

  group('EntryKindMapper', () {
    test('saved round-trips as "save" (D120)', () {
      expect(EntryKindMapper.toValue(EntryKind.saved), 'save');
      expect(EntryKindMapper.fromValue('save'), Either<Failure, EntryKind>.right(EntryKind.saved));
    });

    test('a card bill paid round-trips as "card" (D123)', () {
      expect(EntryKindMapper.toValue(EntryKind.cardPaid), 'card');
      expect(EntryKindMapper.fromValue('card'), Either<Failure, EntryKind>.right(EntryKind.cardPaid));
    });

    test('round-trips both kinds', () {
      for (final EntryKind kind in EntryKind.values) {
        expect(EntryKindMapper.fromValue(EntryKindMapper.toValue(kind)), Either<Failure, EntryKind>.right(kind));
      }
    });
  });
  group('EntryMapper savingId (D175)', () {
    test('savingId round-trips through toModel and toEntity', () {
      final EntryModel model = EntryMapper.toModel(_entry.draft, createdAt: DateTime(2026, 10, 26, 10, 30), id: 4, savingId: 5);

      expect(model.savingId, 5);
      expect(EntryMapper.toEntity(model).getRight().toNullable()?.savingId, 5);
    });

    test('a null savingId stays null', () {
      expect(EntryMapper.toEntity(_model).getRight().toNullable()?.savingId, isNull);
    });
  });


  group('EntryMapper with shares (BR-25, D227)', () {
    final EntryModel paid = EntryModel(
      id: 4,
      amountMinor: Money.fromMajor(2400).amountMinor,
      currency: 'INR',
      kind: 'out',
      categoryId: 1,
      date: '2026-10-26',
      createdAt: '2026-10-26T10:30:00.000',
    );
    final List<EntryShare> three = <EntryShare>[
      for (final int person in <int>[1, 2, 3]) EntryShare(personId: person, amount: Money.fromMajor(600)),
    ];

    test('your part is the paid amount less the shares', () {
      final Entry entry = EntryMapper.toEntity(paid, shares: three).getOrElse((Failure f) => fail(f.message));
      expect(entry.amount, Money.fromMajor(600));
      expect(entry.paid, Money.fromMajor(2400));
      expect(entry.othersPart, Money.fromMajor(1800));
      expect(entry.isSplit, isTrue);
      expect(entry.shares, three);
      expect(entry.draft.amount, Money.fromMajor(2400));
    });

    test('shares that cover the whole paid amount leave your part at zero', () {
      final Entry entry = EntryMapper.toEntity(
        paid,
        shares: <EntryShare>[
          EntryShare(personId: 1, amount: Money.fromMajor(1000)),
          EntryShare(personId: 2, amount: Money.fromMajor(1400)),
        ],
      ).getOrElse((Failure f) => fail(f.message));
      expect(entry.amount, Money.zero);
    });

    test('an entry without shares is not split and pays what it costs', () {
      final Entry entry = EntryMapper.toEntity(paid).getOrElse((Failure f) => fail(f.message));
      expect(entry.isSplit, isFalse);
      expect(entry.amount, Money.fromMajor(2400));
      expect(entry.paid, entry.amount);
      expect(entry.othersPart, Money.zero);
    });
  });

  group('Entry.isSplittable (spec 4.1)', () {
    Entry entry({EntryKind kind = EntryKind.spent, int? recurringId, bool isNotLogged = false}) => Entry(
          id: 1,
          amount: const Money(100),
          kind: kind,
          categoryId: 1,
          date: const CalendarDate(2026, 10, 26),
          createdAt: DateTime(2026, 10, 26),
          recurringId: recurringId,
          isNotLogged: isNotLogged,
        );

    test('a typed spent entry is splittable', () => expect(entry().isSplittable, isTrue));
    test('a rule-posted entry is not', () => expect(entry(recurringId: 2).isSplittable, isFalse));
    test('a Not logged fix is not', () => expect(entry(isNotLogged: true).isSplittable, isFalse));
    test('a got entry is not', () => expect(entry(kind: EntryKind.got).isSplittable, isFalse));
  });
}
