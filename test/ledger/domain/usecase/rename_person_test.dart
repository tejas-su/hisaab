import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/ledger/ledger.dart';

import '../../../helpers/fakes/fake_shares_repository.dart';

void main() {
  final DateTime used = DateTime(2026, 10, 25);
  late FakeSharesRepository shares;
  late RenamePerson renamePerson;

  setUp(() {
    shares = FakeSharesRepository(
      people: <Person>[Person(id: 1, name: 'Rahul', lastUsedAt: used), Person(id: 2, name: 'Priya', lastUsedAt: used)],
    );
    renamePerson = RenamePerson(shares: shares);
  });

  group('RenamePerson', () {
    test('renames the person and keeps when they were last used', () async {
      expect(await renamePerson(const PersonRename(id: 1, name: 'Rahul S')).run(), Either<Failure, Unit>.right(unit));
      expect(shares.stored.first, Person(id: 1, name: 'Rahul S', lastUsedAt: used));
    });

    test('E199: another person\'s name is PersonNameTakenFailure', () async {
      expect((await renamePerson(const PersonRename(id: 1, name: 'priya')).run()).getLeft().toNullable(), isA<PersonNameTakenFailure>());
      expect(shares.stored.first.name, 'Rahul');
    });

    test('a blank name is InvalidNameFailure', () async {
      expect((await renamePerson(const PersonRename(id: 1, name: ' ')).run()).getLeft().toNullable(), isA<InvalidNameFailure>());
    });

    test('passes a database failure through', () async {
      shares.failure = DatabaseFailure('disk');
      expect((await renamePerson(const PersonRename(id: 1, name: 'Rahul S')).run()).getLeft().toNullable(), isA<DatabaseFailure>());
    });
  });
}
