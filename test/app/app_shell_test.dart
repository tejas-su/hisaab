import 'dart:ui';

import 'package:hisaab/add_entry/add_entry.dart';
import 'package:hisaab/app/app_shell.dart';
import 'package:hisaab/app/hisaab_app.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/app/widgets/hisaab_dock.dart';
import 'package:hisaab/home/home.dart';
import 'package:hisaab/spends/presentation/widgets/where_it_went_card.dart';
import 'package:hisaab/spends/spends.dart';
import 'package:hisaab/core/time/pay_cycle.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:get_it/get_it.dart';
import 'package:hisaab/split/split.dart';

import '../helpers/fake_services.dart';
import '../helpers/fixtures/ledger/worked_example.dart';
import '../helpers/pump_app.dart';

late FakeServices _services;

Widget _shell() => MultiBlocProvider(
      providers: <BlocProvider<Object?>>[
        BlocProvider<HomeBloc>(create: (BuildContext _) => _services.homeBloc()..add(const HomeLoadRequested())),
        BlocProvider<SpendsBloc>(create: (BuildContext _) => _services.spendsBloc()..add(const SpendsLoadRequested())),
      ],
      child: Scaffold(
        body: AppShell(
          home: HomePage(onAdd: (EntryKind _) {}, onEdit: (Entry _) {}, onOpenSettings: () {}, onOpenBill: (RecurringRule _) {}, onEnterBill: (Occurrence _) {}),
          spends: SpendsPage(today: WorkedExample.today, onSeeEntries: (PayCycle _, Option<int> _) {}, onAskAi: (PayCycle _) {}),
          onAdd: () {},
        ),
      ),
    );

DisplayFeature _fold(Rect bounds, DisplayFeatureState state) =>
    DisplayFeature(bounds: bounds, type: DisplayFeatureType.fold, state: state);

void main() {
  setUp(() => _services = FakeServices());
  tearDown(() => _services.dispose());

  group('AppShell adapts to the window (UI_DESIGN §13)', () {
    testWidgets('phone: one screen at a time with the dock', (WidgetTester tester) async {
      await pumpApp(tester, _shell());
      expect(find.byType(HomePage), findsOneWidget);
      expect(find.byType(SpendsPage), findsNothing);
      expect(find.byType(HisaabDock), findsOneWidget);
    });

    testWidgets('phone: the dock switches to Spends and back', (WidgetTester tester) async {
      await pumpApp(tester, _shell());
      Finder dockItem(String label) =>
          find.descendant(of: find.byType(HisaabDock), matching: find.bySemanticsLabel(label));
      await tester.tap(dockItem('Spends'));
      await tester.pumpAndSettle();
      expect(find.byType(SpendsPage), findsOneWidget);
      expect(find.byType(HomePage), findsNothing);

      await tester.tap(dockItem('Home'));
      await tester.pumpAndSettle();
      expect(find.byType(HomePage), findsOneWidget);
    });

    testWidgets('phone: the screen ends at the dock, which keeps its own height (D82)', (WidgetTester tester) async {
      await pumpApp(tester, _shell());
      final Rect dock = tester.getRect(find.byType(HisaabDock));
      expect(tester.getRect(find.byType(HomePage)).bottom, dock.top - 8);
      // why: a dock that fills a loose constraint would cover the whole screen.
      expect(dock.height, lessThan(100));
    });

    testWidgets('phone: the last card scrolls clear of the bottom fade', (WidgetTester tester) async {
      await pumpApp(tester, _shell());
      await tester.tap(find.descendant(of: find.byType(HisaabDock), matching: find.bySemanticsLabel('Spends')));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -2000));
      await tester.pumpAndSettle();
      final Finder last = find.byType(WhereItWentCard);
      expect(tester.getRect(last).bottom, lessThanOrEqualTo(tester.getRect(find.byKey(const ValueKey<String>('bottom-fade'))).top));
    });

    testWidgets('unfolded foldable portrait: a centred column no wider than 560 dp', (WidgetTester tester) async {
      await pumpApp(tester, _shell(), size: TestWindows.foldableUnfolded);
      final Rect home = tester.getRect(find.byType(HomePage));
      expect(home.width, lessThanOrEqualTo(560));
      expect(home.center.dx, closeTo(TestWindows.foldableUnfolded.width / 2, 0.5));
    });

    testWidgets('tablet: Home beside Spends, no dock', (WidgetTester tester) async {
      await pumpApp(tester, _shell(), size: TestWindows.tablet);
      expect(find.byType(HomePage), findsOneWidget);
      expect(find.byType(SpendsPage), findsOneWidget);
      expect(find.byType(HisaabDock), findsNothing);
      expect(tester.getRect(find.byType(HomePage)).right, lessThanOrEqualTo(tester.getRect(find.byType(SpendsPage)).left));
    });

    testWidgets('book posture: nothing straddles the vertical fold', (WidgetTester tester) async {
      await pumpApp(
        tester,
        _shell(),
        size: TestWindows.foldableLandscape,
        displayFeatures: <DisplayFeature>[
          _fold(const Rect.fromLTRB(420, 0, 420, 701), DisplayFeatureState.postureHalfOpened),
        ],
      );
      expect(tester.getRect(find.byType(HomePage)).right, lessThanOrEqualTo(420));
      expect(tester.getRect(find.byType(SpendsPage)).left, greaterThanOrEqualTo(420));
    });

    testWidgets('tabletop posture: the screen above the fold, the dock below it', (WidgetTester tester) async {
      await pumpApp(
        tester,
        _shell(),
        size: const Size(701, 841),
        displayFeatures: <DisplayFeature>[
          _fold(const Rect.fromLTRB(0, 420, 701, 420), DisplayFeatureState.postureHalfOpened),
        ],
      );
      expect(tester.getRect(find.byType(HomePage)).bottom, lessThanOrEqualTo(420));
      expect(tester.getRect(find.byType(HisaabDock)).top, greaterThanOrEqualTo(420));
    });

    testWidgets('phone landscape lays out two panes without overflow', (WidgetTester tester) async {
      await pumpApp(tester, _shell(), size: TestWindows.phoneLandscape);
      expect(find.byType(SpendsPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('small phone at 2× text size does not overflow', (WidgetTester tester) async {
      await pumpApp(tester, _shell(), size: TestWindows.smallPhone, textScale: 2);
      expect(tester.takeException(), isNull);
    });

    testWidgets('dark theme renders', (WidgetTester tester) async {
      await pumpApp(tester, _shell(), themeMode: ThemeMode.dark);
      expect(tester.takeException(), isNull);
      expect(find.byType(HomePage), findsOneWidget);
    });
  });

  group('AppShell accessibility', () {
    testWidgets('meets tap-target, label and contrast guidelines', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await pumpApp(tester, _shell());
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });

    testWidgets('the selected dock item is announced as selected', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await pumpApp(tester, _shell());
      expect(
        tester.getSemantics(find.descendant(of: find.byType(HisaabDock), matching: find.bySemanticsLabel('Home'))),
        matchesSemantics(label: 'Home', isButton: true, isSelected: true, hasSelectedState: true, hasTapAction: true),
      );
      handle.dispose();
    });
  });

  group('paid for others, end to end (FR-PO-1, FR-PO-2, FR-PO-4)', () {
    Future<void> settle(WidgetTester tester) async {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
    }

    Future<void> boot(WidgetTester tester) async {
      _services.shares.stored.addAll(<Person>[
        Person(id: 1, name: 'Rahul', lastUsedAt: DateTime(2026, 10, 25)),
        Person(id: 2, name: 'Priya', lastUsedAt: DateTime(2026, 10, 24)),
        Person(id: 3, name: 'Amit', lastUsedAt: DateTime(2026, 10, 23)),
      ]);
      await tester.runAsync(loadAppFonts);
      tester.view
        ..physicalSize = TestWindows.phone
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(HisaabApp(getIt: _services.register(GetIt.asNewInstance())));
      await settle(tester);
    }

    Future<void> pickThreeAndFinish(WidgetTester tester) async {
      expect(find.byType(SplitSheet), findsOneWidget);
      for (final int id in <int>[1, 2, 3]) {
        await tester.tap(find.byKey(ValueKey<String>('split-chip-$id')));
        await settle(tester);
      }
      await tester.tap(find.byKey(const ValueKey<String>('split-done')));
      await settle(tester);
      expect(find.byType(SplitSheet), findsNothing);
    }

    testWidgets('Add 2,400 to Food, Split from the snackbar with three people: ₹630 today, ₹1,800 to come back', (WidgetTester tester) async {
      await boot(tester);
      await tester.tap(find.byKey(const ValueKey<String>('add-key')));
      await settle(tester);
      for (final String digit in <String>['2', '4', '0', '0']) {
        await tester.tap(find.byKey(ValueKey<String>('keypad-$digit')));
        await tester.pump();
      }
      await tester.tap(find.byKey(const ValueKey<String>('add-next')));
      await settle(tester);
      await tester.tap(find.bySemanticsLabel('Food. Save'));
      await settle(tester);

      expect(find.text('Saved ₹2,400 to Food'), findsOneWidget);
      await tester.tap(find.text('Split'));
      await settle(tester);
      await pickThreeAndFinish(tester);

      expect(find.text('₹630'), findsOneWidget);
      expect(find.text('Food · ₹2,400 paid · split with 3'), findsOneWidget);

      // why: the due-soon bill holds the nudge slot (FR-PO-4); with it paused, the line shows.
      await tester.runAsync(() => _services.recurring.setActive(WorkedExample.electricity.id, active: false).run());
      await settle(tester);
      expect(find.text('₹1,800 to come back from 3 people'), findsOneWidget);
    });

    Future<Entry> saveFood2400(WidgetTester tester) async {
      await tester.tap(find.byKey(const ValueKey<String>('add-key')));
      await settle(tester);
      for (final String digit in <String>['2', '4', '0', '0']) {
        await tester.tap(find.byKey(ValueKey<String>('keypad-$digit')));
        await tester.pump();
      }
      await tester.tap(find.byKey(const ValueKey<String>('add-next')));
      await settle(tester);
      await tester.tap(find.bySemanticsLabel('Food. Save'));
      await settle(tester);
      expect(find.text('Saved ₹2,400 to Food'), findsOneWidget);
      return _services.ledger.entries.last;
    }

    testWidgets('Split on a notice whose entry was edited down to ₹1,000 splits the ₹1,000 stored now', (WidgetTester tester) async {
      await boot(tester);
      final Entry saved = await saveFood2400(tester);
      await tester.runAsync(() => _services.ledger.replace(saved.id, EntryDraft(amount: Money.fromMajor(1000), kind: saved.kind, categoryId: saved.categoryId, date: saved.date)).run());
      await tester.tap(find.text('Split'));
      await settle(tester);
      await pickThreeAndFinish(tester);

      final List<EntryShare> shares = _services.shares.setSharesCalls.single.$2;
      expect(shares.map((EntryShare s) => s.amount), List<Money>.filled(3, Money.fromMajor(250)));
      expect(_services.ledger.entries.firstWhere((Entry e) => e.id == saved.id).amount.isNegative, isFalse);
    });

    testWidgets('Split on a notice whose entry was deleted opens nothing and writes no shares', (WidgetTester tester) async {
      await boot(tester);
      final Entry saved = await saveFood2400(tester);
      await tester.runAsync(() => _services.ledger.delete(saved.id).run());
      await tester.tap(find.text('Split'));
      await settle(tester);

      expect(find.byType(SplitSheet), findsNothing);
      expect(_services.shares.setSharesCalls, isEmpty);
    });

    testWidgets('Save in a new category shows Saved ₹50 to Gym, and Split titles the sheet Gym (FR-PO-1)', (WidgetTester tester) async {
      await boot(tester);
      await tester.tap(find.byKey(const ValueKey<String>('add-key')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey<String>('keypad-5')));
      await tester.tap(find.byKey(const ValueKey<String>('keypad-0')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey<String>('add-next')));
      await settle(tester);
      await tester.ensureVisible(find.byKey(const ValueKey<String>('more-categories')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey<String>('more-categories')));
      await settle(tester);
      // why: Gym is a ready-made word (D244), so typing it offers the word, which makes the category.
      await tester.enterText(find.byKey(const ValueKey<String>('more-name')), 'Gym');
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey<String>('word-gym')));
      await settle(tester);

      expect(find.text('Saved ₹50 to Gym'), findsOneWidget);
      await tester.tap(find.text('Split'));
      await settle(tester);
      expect(find.byType(SplitSheet), findsOneWidget);
      expect(find.descendant(of: find.byType(SplitSheet), matching: find.text('GYM · 26 OCT')), findsOneWidget);
    });

    testWidgets('Undo on the snackbar deletes the new entry', (WidgetTester tester) async {
      await boot(tester);
      final int before = _services.ledger.entries.length;
      await tester.tap(find.byKey(const ValueKey<String>('add-key')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey<String>('keypad-3')));
      await tester.tap(find.byKey(const ValueKey<String>('keypad-0')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey<String>('add-next')));
      await settle(tester);
      await tester.tap(find.bySemanticsLabel('Food. Save'));
      await settle(tester);
      expect(_services.ledger.entries, hasLength(before + 1));

      await tester.tap(find.text('Undo'));
      await settle(tester);
      expect(_services.ledger.entries, hasLength(before));
      expect(find.text('₹1,430'), findsOneWidget);
    });

    testWidgets('Home\'s line and the Settings row both open Coming back (FR-PO-4, FR-PO-5)', (WidgetTester tester) async {
      await tester.runAsync(() async {
        await _services.recurring.setActive(WorkedExample.electricity.id, active: false).run();
        await _services.shares.setShares(6, <EntryShare>[EntryShare(personId: 1, amount: Money.fromMajor(120))]).run();
      });
      await boot(tester);
      await tester.tap(find.text('₹120 to come back from Rahul'));
      await settle(tester);
      expect(find.byType(ComingBackPage), findsOneWidget);
      await tester.binding.handlePopRoute();
      await settle(tester);

      await tester.tap(find.byKey(const ValueKey<String>('open-settings')));
      await settle(tester);
      await tester.scrollUntilVisible(find.byKey(const ValueKey<String>('open-paid-for-others')), 200, scrollable: find.byType(Scrollable).last);
      expect(find.text('₹120 to come back'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('open-paid-for-others')));
      await settle(tester);
      expect(find.byType(ComingBackPage), findsOneWidget);
    });

    testWidgets('the edit tray row opens the split sheet with nothing re-saved (FR-PO-2)', (WidgetTester tester) async {
      await boot(tester);
      final List<Entry> before = List<Entry>.of(_services.ledger.entries);
      await tester.ensureVisible(find.text('Chai & samosa'));
      await settle(tester);
      await tester.tap(find.text('Chai & samosa'));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey<String>('add-next')));
      await settle(tester);
      await tester.tap(find.text('Some was for others'));
      await settle(tester);

      expect(find.byType(AddEntryTray), findsNothing);
      expect(find.byType(SplitSheet), findsOneWidget);
      expect(_services.ledger.entries, before);
      expect(find.textContaining('Saved'), findsNothing);
    });
  });
}
