import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/habits/habits.dart';
import 'package:hisaab/home/domain/entities/reached_line.dart';
import 'package:hisaab/home/home.dart';
import 'package:hisaab/home/presentation/widgets/due_soon_row.dart';
import 'package:hisaab/home/presentation/widgets/waiting_bill_row.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/bloc_dispatch.dart';
import '../../../helpers/fake_services.dart';
import '../../../helpers/fakes/fake_clock.dart';
import '../../../helpers/fixtures/ledger/categories.dart';
import '../../../helpers/fixtures/ledger/worked_example.dart';
import '../../../helpers/pump_app.dart';

/// A [HomeLinesBloc] a test can put in any state.
class _SeededLines extends HomeLinesBloc {
  _SeededLines({required super.markAsked, required super.clock, required super.haptics});

  void seed(HomeLinesState state) => emit(state);
}

/// D232: the coming-back line is the nudge slot's lowest item, and Home only ever shows one line.
void main() {
  late FakeServices services;
  late HomeBloc home;
  late _SeededLines lines;

  tearDown(() async {
    await home.close();
    await lines.close();
    await services.dispose();
  });

  Future<void> pump(WidgetTester tester, {required FakeServices fake, HomeLinesState? state}) async {
    services = fake;
    home = await tester.buildBloc(services.homeBloc);
    final FakeClock clock = FakeClock(DateTime(2026, 10, 26, 15, 30));
    lines = await tester.buildBloc(
      () => _SeededLines(
        markAsked: MarkMissedLogAsked(states: services.states, clock: clock),
        clock: clock,
        haptics: services.haptics,
      ),
    );
    await tester.runAsync(() => home.dispatch(const HomeLoadRequested()));
    if (state != null) {
      lines.seed(state);
    }
    await pumpApp(
      tester,
      MultiBlocProvider(
        providers: <BlocProvider<Object?>>[
          BlocProvider<HomeBloc>.value(value: home),
          BlocProvider<HomeLinesBloc>.value(value: lines),
        ],
        child: Scaffold(
          body: HomePage(
            onAdd: (EntryKind _) {},
            onEdit: (Entry _) {},
            onOpenSettings: () {},
            onOpenBill: (RecurringRule _) {},
            onEnterBill: (Occurrence _) {},
            missedLogSlot: (BuildContext _) => const SizedBox.shrink(),
            comingBackSlot: (BuildContext _) => const Text('coming-back slot'),
          ),
        ),
      ),
    );
  }

  group('HomePage nudge slot, the coming-back line last (FR-PO-4, D232)', () {
    testWidgets('with nothing above it the slot is the coming-back line', (WidgetTester tester) async {
      await pump(tester, fake: FakeServices(rules: <RecurringRule>[WorkedExample.salary]));
      expect(find.text('coming-back slot'), findsOneWidget);
    });

    testWidgets('a due-soon bill hides it', (WidgetTester tester) async {
      await pump(tester, fake: FakeServices(rules: WorkedExample.rules));
      expect(find.byType(DueSoonRow), findsOneWidget);
      expect(find.text('coming-back slot'), findsNothing);
    });

    testWidgets('a waiting bill hides it', (WidgetTester tester) async {
      const CalendarDate oct26 = CalendarDate(2026, 10, 26);
      final RecurringRule electricity = WorkedExample.electricity.copyWith(
        amountMode: AmountMode.varies,
        schedule: const Schedule(frequency: Frequency.monthly, anchor: oct26),
        nextDue: oct26,
      );
      await pump(
        tester,
        fake: FakeServices(rules: <RecurringRule>[WorkedExample.salary, WorkedExample.rent, electricity]),
      );
      expect(find.byType(WaitingBillRow), findsOneWidget);
      expect(find.text('coming-back slot'), findsNothing);
    });

    testWidgets('a reached line hides it', (WidgetTester tester) async {
      await pump(
        tester,
        fake: FakeServices(rules: <RecurringRule>[WorkedExample.salary]),
        state: HomeLinesState(
          reached: Option<ReachedLine>.of(
            ReachedLine(saving: WorkedExample.insurance, target: Money.fromMajor(12000), pending: true),
          ),
        ),
      );
      expect(find.text('coming-back slot'), findsNothing);
    });

    testWidgets('the install line hides it', (WidgetTester tester) async {
      await pump(
        tester,
        fake: FakeServices(rules: <RecurringRule>[WorkedExample.salary]),
        state: const HomeLinesState(install: true),
      );
      expect(find.text('coming-back slot'), findsNothing);
    });

    testWidgets('a missed-log line hides it', (WidgetTester tester) async {
      await pump(
        tester,
        fake: FakeServices(rules: <RecurringRule>[WorkedExample.salary]),
        state: HomeLinesState(
          missed: Option<MissedLog>.of(
            MissedLog(
              category: seedCategories.first,
              window: const TimeWindow(startMinute: 735, lengthMinutes: 105),
              amount: Money.fromMajor(55),
            ),
          ),
        ),
      );
      expect(find.text('coming-back slot'), findsNothing);
    });
  });
}
