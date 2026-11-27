import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/usecases/use_case.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../../../helpers/fixtures/ledger/split_dinner.dart';
import '../../../helpers/fixtures/ledger/worked_example.dart';

void main() {
  late SplitDinner story;

  setUp(() => story = SplitDinner());

  tearDown(() => story.dispose());

  Future<Either<Failure, List<PersonBalance>>> comingBack() =>
      GetComingBack(shares: story.shares)(const NoParams()).run();

  group('GetComingBack', () {
    test('nobody split with yet: an empty list', () async {
      expect((await comingBack()).getOrElse((Failure f) => fail(f.message)), isEmpty);
    });

    test('the split dinner: everyone owes ₹600, Amit, Priya, Rahul by name', () async {
      await story.split();
      final List<PersonBalance> balances = (await comingBack()).getOrElse((Failure f) => fail(f.message));
      expect(balances.map((PersonBalance b) => (b.person.name, b.owed)), <(String, Money)>[
        ('Amit', Money.fromMajor(600)),
        ('Priya', Money.fromMajor(600)),
        ('Rahul', Money.fromMajor(600)),
      ]);
    });

    test('a payback lowers the person, and paid in full leaves Coming back', () async {
      final List<int> ids = await story.split();
      await story.shares.addPayback(ids[0], Money.fromMajor(600), WorkedExample.today).run();
      await story.shares.addPayback(ids[1], Money.fromMajor(100), WorkedExample.today).run();
      final List<PersonBalance> balances = (await comingBack()).getOrElse((Failure f) => fail(f.message));
      expect(balances.map((PersonBalance b) => (b.person.name, b.owed)), <(String, Money)>[
        ('Amit', Money.fromMajor(600)),
        ('Priya', Money.fromMajor(500)),
      ]);
    });

    test('passes a database failure through', () async {
      story.shares.failure = DatabaseFailure('disk');
      expect((await comingBack()).getLeft().toNullable(), isA<DatabaseFailure>());
    });
  });
}
