import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:hisaab/split/presentation/bloc/split_bloc.dart';
import 'package:hisaab/split/presentation/bloc/split_event.dart';
import 'package:hisaab/split/presentation/bloc/split_state.dart';

import '../../../helpers/bloc_dispatch.dart';
import '../../../helpers/fakes/fake_haptics.dart';
import '../../../helpers/fakes/fake_ledger_repository.dart';
import '../../../helpers/fakes/fake_shares_repository.dart';

Entry _entry({int paid = 2400, List<EntryShare> shares = const <EntryShare>[]}) => Entry(
  id: 7,
  amount: Money.fromMajor(paid),
  kind: EntryKind.spent,
  categoryId: 1,
  date: const CalendarDate(2026, 10, 26),
  createdAt: DateTime(2026, 10, 26, 21, 30),
).withShares(shares);

final List<Person> _people = <Person>[
  Person(id: 1, name: 'Rahul', lastUsedAt: DateTime(2026, 10, 25)),
  Person(id: 2, name: 'Priya', lastUsedAt: DateTime(2026, 10, 24)),
  Person(id: 3, name: 'Amit', lastUsedAt: DateTime(2026, 10, 23)),
];

EntryShare _share(int personId, int rupees) => EntryShare(personId: personId, amount: Money.fromMajor(rupees));

/// Expects one save, of entry 7 with [expected]; a record's list compares by identity, so the parts are checked apart.
void expectSaved(FakeSharesRepository shares, List<EntryShare> expected) {
  expect(shares.setSharesCalls.single.$1, 7);
  expect(shares.setSharesCalls.single.$2, expected);
}

void main() {
  late FakeSharesRepository shares;
  late FakeHaptics haptics;

  setUp(() {
    shares = FakeSharesRepository(people: _people);
    haptics = FakeHaptics();
  });

  SplitBloc build({Entry? entry}) {
    final SplitBloc bloc = SplitBloc(
      entry: entry ?? _entry(),
      shares: shares,
      splitEntry: SplitEntry(ledger: FakeLedgerRepository(<Entry>[entry ?? _entry()]), shares: shares),
      haptics: haptics,
    );
    addTearDown(bloc.close);
    return bloc;
  }

  Future<SplitBloc> started({Entry? entry}) async {
    final SplitBloc bloc = build(entry: entry);
    await bloc.dispatch(const SplitStarted());
    return bloc;
  }

  Future<SplitBloc> withThree() async {
    final SplitBloc bloc = await started();
    for (final int id in <int>[1, 2, 3]) {
      await bloc.dispatch(SplitPersonToggled(id));
    }
    return bloc;
  }

  SplitEditing editing(SplitBloc bloc) => bloc.state as SplitEditing;

  group('SplitEvent and SplitState', () {
    test('compare by value', () {
      expect(const SplitPersonToggled(1), const SplitPersonToggled(1));
      expect(const SplitPersonToggled(1), isNot(const SplitPersonToggled(2)));
      expect(SplitNameAdded(_people.first.name), SplitNameAdded(_people.first.name));
      expect(SplitNameAdded(_people.first.name), isNot(SplitNameAdded(_people.last.name)));
      expect(const SplitAmountOpened(1), isNot(const SplitAmountOpened(2)));
      expect(const SplitKeyPressed('3'), isNot(const SplitKeyPressed('4')));
      expect(const SplitStarted(), const SplitStarted());
      final SplitEditing editing = SplitEditing(entry: _entry(), people: _people, picked: const <int>[], shares: const <EntryShare>[]);
      expect(SplitSaving(editing), SplitSaving(editing));
      expect(SplitSaving(editing), isNot(SplitSaving(editing.copyWith(failed: true))));
    });
  });

  group('SplitBloc (FR-PO-3)', () {
    test('starts loading', () {
      expect(build().state, const SplitLoading());
    });

    test('start lists the people, most recently used first, with nobody picked', () async {
      final SplitBloc bloc = await started();
      expect(editing(bloc).people.map((Person p) => p.name), <String>['Rahul', 'Priya', 'Amit']);
      expect(editing(bloc).picked, isEmpty);
      expect(editing(bloc).yourPart, Money.fromMajor(2400));
    });

    test('a newer start wins over a slower, older read (restartable)', () async {
      final SplitBloc bloc = build();
      final Completer<void> slow = Completer<void>();
      shares.nextPeopleGate = slow;
      bloc.add(const SplitStarted());
      await pumpEventQueue();
      shares.stored.add(Person(id: 4, name: 'Neha', lastUsedAt: DateTime(2026, 10, 26)));
      await bloc.dispatch(const SplitStarted());
      slow.complete();
      await pumpEventQueue();
      expect(editing(bloc).people.first.name, 'Neha');
    });

    test('start on a split entry keeps who it is split with and their shares', () async {
      final SplitBloc bloc = await started(entry: _entry(shares: <EntryShare>[_share(2, 500)]));
      expect(editing(bloc).picked, <int>[2]);
      expect(editing(bloc).shares, <EntryShare>[_share(2, 500)]);
    });

    test('a failed read still opens, with the entry\'s shares kept and failed set', () async {
      shares.failure = DatabaseFailure('disk');
      final SplitBloc bloc = await started(entry: _entry(shares: <EntryShare>[_share(2, 500)]));
      expect(editing(bloc).failed, isTrue);
      expect(editing(bloc).shares, <EntryShare>[_share(2, 500)]);
    });

    test('toggling three people splits ₹2,400 into 600 × 3, and you keep 600', () async {
      final SplitBloc bloc = await withThree();
      expect(editing(bloc).shares, <EntryShare>[_share(1, 600), _share(2, 600), _share(3, 600)]);
      expect(editing(bloc).yourPart, Money.fromMajor(600));
      expect(haptics.events, <String>['tick', 'tick', 'tick']);
    });

    test('toggling a picked person off re-splits evenly among the rest (E168)', () async {
      final SplitBloc bloc = await started(entry: _entry(paid: 1000));
      for (final int id in <int>[1, 2, 3]) {
        await bloc.dispatch(SplitPersonToggled(id));
      }
      await bloc.dispatch(const SplitPersonToggled(3));
      expect(editing(bloc).picked, <int>[1, 2]);
      expect(editing(bloc).shares, <EntryShare>[_share(1, 333), _share(2, 333)]);
      expect(editing(bloc).yourPart, Money.fromMajor(334));
    });

    test('E169: past the last person who can get ₹1, a pick is refused with a shake', () async {
      final List<Person> nine = List<Person>.generate(9, (int i) => Person(id: i + 1, name: 'P${i + 1}', lastUsedAt: DateTime(2026)));
      shares = FakeSharesRepository(people: nine);
      final SplitBloc bloc = await started(entry: _entry(paid: 5));
      for (final int id in <int>[1, 2, 3, 4, 5]) {
        await bloc.dispatch(SplitPersonToggled(id));
      }
      expect(editing(bloc).picked, <int>[1, 2, 3, 4]);
      expect(editing(bloc).rejections, 1);
      expect(haptics.events.last, 'reject');
    });

    test('opening Rahul\'s amount and typing 3, 0, 0 makes him 300 and you 900', () async {
      final SplitBloc bloc = await withThree();
      await bloc.dispatch(const SplitAmountOpened(1));
      expect(editing(bloc).editing, const Option<int>.of(1));
      for (final String key in <String>['3', '0', '0']) {
        await bloc.dispatch(SplitKeyPressed(key));
      }
      expect(editing(bloc).shares, <EntryShare>[_share(1, 300), _share(2, 600), _share(3, 600)]);
      expect(editing(bloc).yourPart, Money.fromMajor(900));
      expect(editing(bloc).othersPart, Money.fromMajor(1500));
    });

    test('E170: a digit that would make your part negative is refused and changes nothing', () async {
      final SplitBloc bloc = await withThree();
      await bloc.dispatch(const SplitAmountOpened(1));
      for (final String key in <String>['1', '8', '0']) {
        await bloc.dispatch(SplitKeyPressed(key));
      }
      final List<EntryShare> before = editing(bloc).shares;
      await bloc.dispatch(const SplitKeyPressed('0'));
      expect(editing(bloc).shares, before);
      expect(editing(bloc).rejections, 1);
      expect(haptics.events.last, 'reject');
    });

    test('a digit past the 9-digit cap is refused', () async {
      final SplitBloc bloc = await started(entry: _entry(paid: 999999999));
      await bloc.dispatch(const SplitPersonToggled(1));
      await bloc.dispatch(const SplitAmountOpened(1));
      for (final String key in <String>['1', '00', '00', '00', '00', '0']) {
        await bloc.dispatch(SplitKeyPressed(key));
      }
      expect(editing(bloc).shares.single.amount, Money.fromMajor(100000000));
      expect(editing(bloc).rejections, 1);
    });

    test('backspace shortens the share and holding it clears it', () async {
      final SplitBloc bloc = await withThree();
      await bloc.dispatch(const SplitAmountOpened(1));
      await bloc.dispatch(const SplitBackspacePressed());
      expect(editing(bloc).shares.first, _share(1, 60));
      await bloc.dispatch(const SplitShareCleared());
      expect(editing(bloc).shares.first, _share(1, 0));
      expect(editing(bloc).yourPart, Money.fromMajor(1200));
    });

    test('keys do nothing while no share is open, and an unpicked person\'s amount does not open', () async {
      final SplitBloc bloc = await withThree();
      await bloc.dispatch(const SplitPersonToggled(3));
      final SplitEditing before = editing(bloc);
      await bloc.dispatch(const SplitKeyPressed('5'));
      await bloc.dispatch(const SplitBackspacePressed());
      await bloc.dispatch(const SplitAmountOpened(3));
      expect(editing(bloc), before);
    });

    test('closing the amount brings the chips back and keeps the typed share', () async {
      final SplitBloc bloc = await withThree();
      await bloc.dispatch(const SplitAmountOpened(1));
      await bloc.dispatch(const SplitKeyPressed('3'));
      await bloc.dispatch(const SplitAmountClosed());
      expect(editing(bloc).editing, const Option<int>.none());
      expect(editing(bloc).shares.first, _share(1, 3));
    });

    test('picking someone after an uneven share re-splits evenly (spec 4.1)', () async {
      final SplitBloc bloc = await started();
      await bloc.dispatch(const SplitPersonToggled(1));
      await bloc.dispatch(const SplitAmountOpened(1));
      await bloc.dispatch(const SplitKeyPressed('5'));
      await bloc.dispatch(const SplitAmountClosed());
      await bloc.dispatch(const SplitPersonToggled(2));
      expect(editing(bloc).shares, <EntryShare>[_share(1, 800), _share(2, 800)]);
    });

    test('E171: adding "rahul" picks the existing Rahul, with no duplicate', () async {
      final SplitBloc bloc = await started();
      await bloc.dispatch(const SplitNameAdded('rahul'));
      expect(editing(bloc).picked, <int>[1]);
      expect(editing(bloc).people.where((Person p) => p.name.toLowerCase() == 'rahul'), hasLength(1));
      expect(editing(bloc).shares, <EntryShare>[_share(1, 1200)]);
      expect(editing(bloc).namesAdded, 1);
    });

    test('adding a new name puts them first and picks them', () async {
      final SplitBloc bloc = await started();
      await bloc.dispatch(const SplitNameAdded('Neha'));
      expect(editing(bloc).people.first.name, 'Neha');
      expect(editing(bloc).picked, <int>[editing(bloc).people.first.id]);
    });

    test('adding a name already picked keeps the split as it is', () async {
      final SplitBloc bloc = await withThree();
      await bloc.dispatch(const SplitAmountOpened(1));
      await bloc.dispatch(const SplitKeyPressed('3'));
      await bloc.dispatch(const SplitAmountClosed());
      await bloc.dispatch(const SplitNameAdded('Priya'));
      expect(editing(bloc).picked, <int>[1, 2, 3]);
      expect(editing(bloc).shares.first, _share(1, 3));
      expect(editing(bloc).namesAdded, 1);
    });

    test('a blank name is refused with a shake and the field stays open', () async {
      final SplitBloc bloc = await started();
      await bloc.dispatch(const SplitNameAdded('   '));
      expect(editing(bloc).picked, isEmpty);
      expect(editing(bloc).rejections, 1);
      expect(editing(bloc).namesAdded, 0);
      expect(haptics.events.last, 'reject');
    });

    test('E169: a typed name that would not get ₹1 is refused', () async {
      final SplitBloc bloc = await started(entry: _entry(paid: 2));
      await bloc.dispatch(const SplitPersonToggled(1));
      await bloc.dispatch(const SplitNameAdded('Neha'));
      expect(editing(bloc).picked, <int>[1]);
      expect(editing(bloc).rejections, 1);
    });

    test('Done saves the shares once and closes', () async {
      final SplitBloc bloc = await withThree();
      final Future<void> expectation = expectLater(
        bloc.stream,
        emitsInOrder(<Matcher>[isA<SplitSaving>(), isA<SplitSaved>()]),
      );
      await bloc.dispatch(const SplitDonePressed());
      await expectation;
      expectSaved(shares, <EntryShare>[_share(1, 600), _share(2, 600), _share(3, 600)]);
      expect(haptics.events.last, 'success');
    });

    test('Done pressed twice while the first save is in flight saves once (droppable)', () async {
      final SplitBloc bloc = await withThree();
      final Completer<void> gate = Completer<void>();
      shares.setSharesGate = gate;
      bloc
        ..add(const SplitDonePressed())
        ..add(const SplitDonePressed());
      await pumpEventQueue();
      gate.complete();
      await pumpEventQueue();
      expect(shares.setSharesCalls, hasLength(1));
      expect(bloc.state, const SplitSaved());
    });

    test('E181: a failed save shows failed with everything kept', () async {
      final SplitBloc bloc = await withThree();
      await bloc.dispatch(const SplitAmountOpened(1));
      await bloc.dispatch(const SplitKeyPressed('3'));
      final SplitEditing before = editing(bloc);
      shares.failure = DatabaseFailure('disk');
      await bloc.dispatch(const SplitDonePressed());
      expect(bloc.state, before.copyWith(failed: true));
    });

    test('an empty pick plus Done clears the split', () async {
      final SplitBloc bloc = await started(entry: _entry(shares: <EntryShare>[_share(2, 500)]));
      await bloc.dispatch(const SplitPersonToggled(2));
      await bloc.dispatch(const SplitDonePressed());
      expectSaved(shares, const <EntryShare>[]);
      expect(bloc.state, const SplitSaved());
    });

    test('Done leaves out a share typed down to ₹0: that person owes nothing', () async {
      final SplitBloc bloc = await withThree();
      await bloc.dispatch(const SplitAmountOpened(1));
      await bloc.dispatch(const SplitShareCleared());
      await bloc.dispatch(const SplitDonePressed());
      expectSaved(shares, <EntryShare>[_share(2, 600), _share(3, 600)]);
    });

    test('Done before the people are read does nothing', () async {
      final SplitBloc bloc = build();
      await bloc.dispatch(const SplitDonePressed());
      expect(bloc.state, const SplitLoading());
      expect(shares.setSharesCalls, isEmpty);
    });

    test('closing mid-save does not throw', () async {
      final SplitBloc bloc = await withThree();
      shares.setSharesGate = Completer<void>();
      bloc.add(const SplitDonePressed());
      await expectLater(bloc.close(), completes);
    });
  });
}
