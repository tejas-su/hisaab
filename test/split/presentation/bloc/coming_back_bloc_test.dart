import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:hisaab/split/presentation/bloc/coming_back_bloc.dart';
import 'package:hisaab/split/presentation/bloc/coming_back_event.dart';
import 'package:hisaab/split/presentation/bloc/coming_back_state.dart';

import '../../../helpers/bloc_dispatch.dart';
import '../../../helpers/fakes/fake_clock.dart';
import '../../../helpers/fakes/fake_haptics.dart';
import '../../../helpers/fakes/fake_ledger_repository.dart';
import '../../../helpers/fakes/fake_shares_repository.dart';
import '../../../helpers/fixtures/split/coming_back_people.dart';

final Entry _chai = Entry(
  id: 900,
  amount: Money.fromMajor(20),
  kind: EntryKind.spent,
  categoryId: 1,
  date: const CalendarDate(2026, 10, 31),
  createdAt: DateTime(2026, 10, 31, 9),
);

void main() {
  late FakeSharesRepository shares;
  late FakeLedgerRepository ledger;
  late FakeHaptics haptics;

  setUp(() {
    ledger = FakeLedgerRepository(ComingBackPeople.entries);
    shares = ComingBackPeople.repository(ledger);
    haptics = FakeHaptics();
  });

  tearDown(() => ledger.dispose());

  ComingBackBloc build() {
    final ComingBackBloc bloc = ComingBackBloc(
      get: GetComingBack(shares: shares),
      giveBack: GiveBack(shares: shares, clock: FakeClock(DateTime(2026, 10, 31, 18, 15))),
      undoGiveBack: UndoGiveBack(shares: shares),
      writeOff: WriteOff(shares: shares),
      undoWriteOff: UndoWriteOff(ledger: ledger, shares: shares),
      renamePerson: RenamePerson(shares: shares),
      ledger: ledger,
      haptics: haptics,
    );
    addTearDown(bloc.close);
    return bloc;
  }

  Future<ComingBackBloc> loaded() async {
    final ComingBackBloc bloc = build();
    await bloc.dispatch(const ComingBackLoadRequested());
    return bloc;
  }

  ComingBackReady ready(ComingBackBloc bloc) => bloc.state as ComingBackReady;

  PersonBalance balanceOf(ComingBackBloc bloc, Person person) =>
      ready(bloc).balances.firstWhere((PersonBalance b) => b.person == person);

  group('ComingBackBloc', () {
    test('starts loading', () {
      expect(build().state, const ComingBackLoading());
    });

    test('a load is ready with ₹3,300 from Rahul, Amit and Priya, largest first', () async {
      final ComingBackBloc bloc = await loaded();
      expect(ready(bloc).total, Money.fromMajor(3300));
      expect(ready(bloc).balances.map((PersonBalance b) => b.person.name), <String>['Rahul', 'Amit', 'Priya']);
      expect(ready(bloc).notice, const Option<ComingBackNotice>.none());
    });

    test('a load with nobody owing is ready and empty at ₹0', () async {
      shares.records.clear();
      final ComingBackBloc bloc = await loaded();
      expect(ready(bloc).balances, isEmpty);
      expect(ready(bloc).total, Money.zero);
    });

    test('a failed load is failed', () async {
      shares.failure = DatabaseFailure('read failed');
      final ComingBackBloc bloc = await loaded();
      expect(bloc.state, const ComingBackFailed());
    });

    test('a ledger change reloads', () async {
      final ComingBackBloc bloc = await loaded();
      shares.records.removeWhere((ShareRecord r) => r.personId == ComingBackPeople.priya.id);
      await ledger.restore(_chai).run();
      await pumpEventQueue();
      expect(ready(bloc).total, Money.fromMajor(2700));
    });

    test('a slow, older load never lands after a newer one', () async {
      final ComingBackBloc bloc = build();
      final Completer<void> slow = Completer<void>();
      shares.nextPeopleGate = slow;
      bloc.add(const ComingBackLoadRequested());
      await pumpEventQueue();
      final Person neha = Person(id: 4, name: 'Neha', lastUsedAt: DateTime(2026, 10, 27));
      shares.stored.add(neha);
      shares.records.add(ShareRecord(
        entryId: 105,
        personId: neha.id,
        amount: Money.fromMajor(400),
        date: const CalendarDate(2026, 10, 27),
        categoryId: 1,
      ));
      await bloc.dispatch(const ComingBackLoadRequested());
      slow.complete();
      await pumpEventQueue();
      expect(ready(bloc).total, Money.fromMajor(3700));
    });

    test('Got ₹1,000 from Rahul records it, reloads at ₹2,300 and carries the notice', () async {
      final ComingBackBloc bloc = await loaded();
      await bloc.dispatch(ComingBackGiven(balanceOf(bloc, ComingBackPeople.rahul), Money.fromMajor(1000)));
      final Payback payback = shares.paybackRows.single;
      expect(payback.amount, Money.fromMajor(1000));
      expect(payback.date, const CalendarDate(2026, 10, 31));
      expect(ready(bloc).total, Money.fromMajor(2300));
      expect(ready(bloc).notice, Option<ComingBackNotice>.of(GotNotice(payback, 'Rahul')));
      expect(haptics.events, <String>['success']);
    });

    test('Undo on Got it back takes the payback away and is back at ₹3,300 with no notice', () async {
      final ComingBackBloc bloc = await loaded();
      await bloc.dispatch(ComingBackGiven(balanceOf(bloc, ComingBackPeople.rahul), Money.fromMajor(1000)));
      await bloc.dispatch(ComingBackGiveUndone(shares.paybackRows.single));
      expect(shares.paybackRows, isEmpty);
      expect(ready(bloc).total, Money.fromMajor(3300));
      expect(ready(bloc).notice, const Option<ComingBackNotice>.none());
    });

    test('a second Save while the first is still writing records once', () async {
      final ComingBackBloc bloc = await loaded();
      final Completer<void> slow = Completer<void>();
      shares.addPaybackGate = slow;
      final PersonBalance rahul = balanceOf(bloc, ComingBackPeople.rahul);
      bloc.add(ComingBackGiven(rahul, Money.fromMajor(1000)));
      await pumpEventQueue();
      await bloc.dispatch(ComingBackGiven(rahul, Money.fromMajor(1000)));
      slow.complete();
      await pumpEventQueue();
      expect(shares.paybackRows, hasLength(1));
      expect(ready(bloc).total, Money.fromMajor(2300));
    });

    test('a refused amount (E175) is not recorded and says it could not save', () async {
      final ComingBackBloc bloc = await loaded();
      await bloc.dispatch(ComingBackGiven(balanceOf(bloc, ComingBackPeople.rahul), Money.fromMajor(1501)));
      expect(shares.paybackRows, isEmpty);
      expect(ready(bloc).failed, isTrue);
      expect(ready(bloc).notice, const Option<ComingBackNotice>.none());
      expect(haptics.events, <String>['reject']);
    });

    test('Count it as mine writes Amit off, reloads at ₹2,100 and carries the notice', () async {
      final ComingBackBloc bloc = await loaded();
      await bloc.dispatch(ComingBackWrittenOff(balanceOf(bloc, ComingBackPeople.amit)));
      expect(ready(bloc).total, Money.fromMajor(2100));
      final ComingBackNotice notice = ready(bloc).notice.toNullable()!;
      expect(notice, isA<WrittenOffNotice>().having((WrittenOffNotice n) => n.outcome.amount, 'amount', Money.fromMajor(1200)));
      expect(haptics.events, <String>['success']);
    });

    test('Undo on Won\'t pay puts Amit\'s shares back at ₹3,300', () async {
      final ComingBackBloc bloc = await loaded();
      await bloc.dispatch(ComingBackWrittenOff(balanceOf(bloc, ComingBackPeople.amit)));
      final WrittenOffNotice notice = ready(bloc).notice.toNullable()! as WrittenOffNotice;
      await bloc.dispatch(ComingBackWriteOffUndone(notice.outcome));
      expect(ready(bloc).total, Money.fromMajor(3300));
      expect(balanceOf(bloc, ComingBackPeople.amit).owed, Money.fromMajor(1200));
      expect(ready(bloc).notice, const Option<ComingBackNotice>.none());
    });

    test('a failed write-off keeps the list and says it could not save', () async {
      final ComingBackBloc bloc = await loaded();
      shares.failure = DatabaseFailure('write failed');
      await bloc.dispatch(ComingBackWrittenOff(balanceOf(bloc, ComingBackPeople.amit)));
      expect(ready(bloc).total, Money.fromMajor(3300));
      expect(ready(bloc).failed, isTrue);
    });

    test('a failed undo keeps the list and says it could not save', () async {
      final ComingBackBloc bloc = await loaded();
      await bloc.dispatch(ComingBackGiven(balanceOf(bloc, ComingBackPeople.rahul), Money.fromMajor(1000)));
      final Payback payback = shares.paybackRows.single;
      shares.failure = DatabaseFailure('write failed');
      await bloc.dispatch(ComingBackGiveUndone(payback));
      expect(ready(bloc).total, Money.fromMajor(2300));
      expect(ready(bloc).failed, isTrue);
    });

    Future<ComingBackBloc> failedOnce() async {
      final ComingBackBloc bloc = await loaded();
      shares.failure = DatabaseFailure('write failed');
      await bloc.dispatch(ComingBackWrittenOff(balanceOf(bloc, ComingBackPeople.amit)));
      expect(ready(bloc).failed, isTrue);
      shares.failure = null;
      return bloc;
    }

    test('a save after a failed one clears "Couldn\'t save" while it writes (T12)', () async {
      final ComingBackBloc bloc = await failedOnce();
      final Completer<void> slow = Completer<void>();
      shares.addPaybackGate = slow;
      bloc.add(ComingBackGiven(balanceOf(bloc, ComingBackPeople.rahul), Money.fromMajor(1000)));
      await pumpEventQueue();
      expect(ready(bloc).failed, isFalse);
      expect(ready(bloc).total, Money.fromMajor(3300));
      slow.complete();
      await pumpEventQueue();
    });

    test('a write-off after a failed save clears "Couldn\'t save" before it writes (T12)', () async {
      final ComingBackBloc bloc = await failedOnce();
      final List<ComingBackState> states = <ComingBackState>[];
      final StreamSubscription<ComingBackState> listening = bloc.stream.listen(states.add);
      addTearDown(listening.cancel);
      await bloc.dispatch(ComingBackWrittenOff(balanceOf(bloc, ComingBackPeople.amit)));
      expect(states.first, isA<ComingBackReady>().having((ComingBackReady r) => (r.failed, r.total), 'failed, total', (false, Money.fromMajor(3300))));
    });

    test('an undo after a failed save clears "Couldn\'t save" before it writes (T12)', () async {
      final ComingBackBloc bloc = await loaded();
      await bloc.dispatch(ComingBackGiven(balanceOf(bloc, ComingBackPeople.rahul), Money.fromMajor(1000)));
      final Payback payback = shares.paybackRows.single;
      shares.failure = DatabaseFailure('write failed');
      await bloc.dispatch(ComingBackGiven(balanceOf(bloc, ComingBackPeople.amit), Money.fromMajor(100)));
      shares.failure = null;
      final List<ComingBackState> states = <ComingBackState>[];
      final StreamSubscription<ComingBackState> listening = bloc.stream.listen(states.add);
      addTearDown(listening.cancel);
      await bloc.dispatch(ComingBackGiveUndone(payback));
      expect(states.first, isA<ComingBackReady>().having((ComingBackReady r) => (r.failed, r.total), 'failed, total', (false, Money.fromMajor(2300))));
      expect(ready(bloc).total, Money.fromMajor(3300));
    });

    test('opening a sheet after a failed save clears "Couldn\'t save" and keeps the list (T12)', () async {
      final ComingBackBloc bloc = await failedOnce();
      await bloc.dispatch(const ComingBackSheetOpened());
      expect(ready(bloc).failed, isFalse);
      expect(ready(bloc).total, Money.fromMajor(3300));
    });

    test('renaming Rahul reloads with the new name and carries the renamed notice', () async {
      final ComingBackBloc bloc = await loaded();
      await bloc.dispatch(ComingBackRenamed(ComingBackPeople.rahul, 'Rahul S'));
      expect(ready(bloc).balances.map((PersonBalance b) => b.person.name), <String>['Rahul S', 'Amit', 'Priya']);
      expect(ready(bloc).notice, Option<ComingBackNotice>.of(const RenamedNotice('Rahul S')));
      expect(haptics.events, <String>['success']);
    });

    test('a second Save while a rename is still writing renames once', () async {
      final ComingBackBloc bloc = await loaded();
      final Completer<void> slow = Completer<void>();
      shares.renamePersonGate = slow;
      bloc.add(ComingBackRenamed(ComingBackPeople.rahul, 'Rahul S'));
      await pumpEventQueue();
      await bloc.dispatch(ComingBackRenamed(ComingBackPeople.rahul, 'Rahul S'));
      slow.complete();
      await pumpEventQueue();
      expect(shares.renamePersonCalls, <(int, String)>[(ComingBackPeople.rahul.id, 'Rahul S')]);
    });

    test('E199: a name someone else has keeps the list and says it is taken, not failed', () async {
      final ComingBackBloc bloc = await loaded();
      await bloc.dispatch(ComingBackRenamed(ComingBackPeople.rahul, 'priya'));
      expect(ready(bloc).nameTaken, isTrue);
      expect(ready(bloc).failed, isFalse);
      expect(ready(bloc).balances.first.person.name, 'Rahul');
      expect(haptics.events, <String>['reject']);
    });

    test('a failed rename says it could not save', () async {
      final ComingBackBloc bloc = await loaded();
      shares.failure = DatabaseFailure('write failed');
      await bloc.dispatch(ComingBackRenamed(ComingBackPeople.rahul, 'Rahul S'));
      expect(ready(bloc).failed, isTrue);
      expect(ready(bloc).nameTaken, isFalse);
    });

    test('opening a sheet after a taken name clears it and keeps the list', () async {
      final ComingBackBloc bloc = await loaded();
      await bloc.dispatch(ComingBackRenamed(ComingBackPeople.rahul, 'Priya'));
      await bloc.dispatch(const ComingBackSheetOpened());
      expect(ready(bloc).nameTaken, isFalse);
      expect(ready(bloc).total, Money.fromMajor(3300));
    });

    test('opening a sheet with nothing failed emits nothing', () async {
      final ComingBackBloc bloc = await loaded();
      final ComingBackState before = bloc.state;
      final List<ComingBackState> states = <ComingBackState>[];
      final StreamSubscription<ComingBackState> listening = bloc.stream.listen(states.add);
      addTearDown(listening.cancel);
      await bloc.dispatch(const ComingBackSheetOpened());
      expect(states, isEmpty);
      expect(bloc.state, same(before));
    });

    test('closing mid-load completes', () async {
      final ComingBackBloc bloc = build();
      shares.nextPeopleGate = Completer<void>();
      bloc.add(const ComingBackLoadRequested());
      await expectLater(bloc.close(), completes);
    });
  });
}
