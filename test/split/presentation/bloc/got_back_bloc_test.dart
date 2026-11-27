import 'package:flutter_test/flutter_test.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/split/presentation/bloc/got_back_bloc.dart';
import 'package:hisaab/split/presentation/bloc/got_back_event.dart';
import 'package:hisaab/split/presentation/bloc/got_back_state.dart';

import '../../../helpers/bloc_dispatch.dart';
import '../../../helpers/fakes/fake_haptics.dart';

void main() {
  late FakeHaptics haptics;

  setUp(() => haptics = FakeHaptics());

  GotBackBloc build({int owed = 1500}) {
    final GotBackBloc bloc = GotBackBloc(owed: Money.fromMajor(owed), haptics: haptics);
    addTearDown(bloc.close);
    return bloc;
  }

  Future<GotBackBloc> typed(List<String> keys, {int owed = 1500}) async {
    final GotBackBloc bloc = build(owed: owed);
    for (final String key in keys) {
      await bloc.dispatch(GotBackKeyPressed(key));
    }
    return bloc;
  }

  group('GotBackBloc', () {
    test('starts at ₹0 with all of it still to come back', () {
      final GotBackState state = build().state;
      expect(state.typed, Money.zero);
      expect(state.left, Money.fromMajor(1500));
      expect(state.canSave, isFalse);
      expect(state.allSelected, isFalse);
    });

    test('digits type ₹1,000 with a tick each, ₹500 left', () async {
      final GotBackBloc bloc = await typed(<String>['1', '00', '0']);
      expect(bloc.state.typed, Money.fromMajor(1000));
      expect(bloc.state.left, Money.fromMajor(500));
      expect(bloc.state.canSave, isTrue);
      expect(haptics.events, <String>['tick', 'tick', 'tick']);
    });

    test('typing exactly what is owed is allowed and leaves ₹0', () async {
      final GotBackBloc bloc = await typed(<String>['1', '5', '00']);
      expect(bloc.state.typed, Money.fromMajor(1500));
      expect(bloc.state.left, Money.zero);
      expect(bloc.state.allSelected, isTrue);
    });

    test('a digit past what is owed is refused with a shake and a reject (E175)', () async {
      final GotBackBloc bloc = await typed(<String>['1', '6', '00']);
      expect(bloc.state.typed, Money.fromMajor(16));
      expect(bloc.state.rejections, 1);
      expect(haptics.events.last, 'reject');
    });

    test('a 10th digit is refused even under a large balance', () async {
      final GotBackBloc bloc = await typed(<String>['1', '2', '3', '4', '5', '6', '7', '8', '9', '1'], owed: 999999999);
      expect(bloc.state.rupees, 123456789);
      expect(bloc.state.rejections, 1);
    });

    test('⌫ drops the last digit and holding it clears', () async {
      final GotBackBloc bloc = await typed(<String>['1', '2', '3']);
      await bloc.dispatch(const GotBackBackspacePressed());
      expect(bloc.state.rupees, 12);
      await bloc.dispatch(const GotBackCleared());
      expect(bloc.state.rupees, 0);
    });

    test('All of it fills what is owed, and a second tap clears it', () async {
      final GotBackBloc bloc = await typed(<String>['5']);
      await bloc.dispatch(const GotBackAllPressed());
      expect(bloc.state.typed, Money.fromMajor(1500));
      expect(bloc.state.allSelected, isTrue);
      await bloc.dispatch(const GotBackAllPressed());
      expect(bloc.state.rupees, 0);
      expect(haptics.events, <String>['tick', 'tick', 'tick']);
    });
  });
}
