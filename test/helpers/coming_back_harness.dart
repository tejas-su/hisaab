import 'dart:ui';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:hisaab/split/split.dart';
import 'package:material_ui/material_ui.dart';

import 'bloc_dispatch.dart';
import 'fakes/fake_clock.dart';
import 'fakes/fake_haptics.dart';
import 'fakes/fake_ledger_repository.dart';
import 'fakes/fake_shares_repository.dart';
import 'fixtures/ledger/categories.dart';
import 'fixtures/split/coming_back_people.dart';
import 'pump_app.dart';

/// *Coming back* on [ComingBackPeople]'s fakes, for the page and sheet widget tests.
final class ComingBackHarness {
  ComingBackHarness() : ledger = FakeLedgerRepository(ComingBackPeople.entries) {
    shares = ComingBackPeople.repository(ledger);
  }

  final FakeLedgerRepository ledger;
  late final FakeSharesRepository shares;
  final FakeHaptics haptics = FakeHaptics();

  /// The seed categories by id.
  static final Map<int, Category> categories = <int, Category>{for (final Category c in seedCategories) c.id: c};

  /// Builds a bloc and loads it, without pumping anything.
  Future<ComingBackBloc> loaded(WidgetTester tester) async {
    final ComingBackBloc bloc = await tester.buildBloc(_bloc);
    addTearDown(() => tester.runAsync(bloc.close));
    return bloc;
  }

  ComingBackBloc _bloc() => ComingBackBloc(
    get: GetComingBack(shares: shares),
    giveBack: GiveBack(shares: shares, clock: FakeClock(DateTime(2026, 10, 31, 18, 15))),
    undoGiveBack: UndoGiveBack(shares: shares),
    writeOff: WriteOff(shares: shares),
    undoWriteOff: UndoWriteOff(ledger: ledger, shares: shares),
    renamePerson: RenamePerson(shares: shares),
    ledger: ledger,
    haptics: haptics,
  )..add(const ComingBackLoadRequested());

  /// Builds a loaded bloc and pumps the page in a window of [size] at [textScale], with any
  /// [features] (a tabletop fold).
  Future<ComingBackBloc> pump(
    WidgetTester tester, {
    Size size = TestWindows.phone,
    double textScale = 1,
    List<DisplayFeature> features = const <DisplayFeature>[],
  }) async {
    final ComingBackBloc bloc = await loaded(tester);
    await pumpApp(
      tester,
      BlocProvider<ComingBackBloc>.value(
        value: bloc,
        child: ComingBackPage(categories: categories, haptics: haptics),
      ),
      size: size,
      textScale: textScale,
      displayFeatures: features,
    );
    await tester.settle();
    return bloc;
  }

  /// Scrolls [finder] into view and taps it, then lets the blocs and frames settle.
  static Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.settle();
  }

  /// Opens [person]'s slip from the list.
  static Future<void> openSlip(WidgetTester tester, Person person) async {
    final Finder row = find.byKey(ValueKey<String>('coming-back-${person.id}'));
    // why: the list builds lazily, so at large text a row below the total may not exist yet.
    await tester.scrollUntilVisible(row, 100, scrollable: find.byType(Scrollable).first);
    await tap(tester, row);
  }

  /// Opens [person]'s *Got it back* keypad through their slip.
  static Future<void> openGotBack(WidgetTester tester, Person person) async {
    await openSlip(tester, person);
    await tap(tester, find.byKey(const ValueKey<String>('person-got-back')));
  }

  /// Types [keys] on the keypad.
  static Future<void> type(WidgetTester tester, List<String> keys) async {
    for (final String key in keys) {
      await tap(tester, find.byKey(ValueKey<String>('keypad-$key')));
    }
  }
}
