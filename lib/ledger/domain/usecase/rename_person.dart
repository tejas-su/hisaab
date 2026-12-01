import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';

import '../../../core/errors/failure.dart';
import '../../../core/usecases/use_case.dart';
import '../repository/shares_repository.dart';

/// A new [name] for person [id], as typed; it is trimmed and checked (BR-25).
final class PersonRename extends Equatable {
  const PersonRename({required this.id, required this.name});

  final int id;
  final String name;

  @override
  List<Object?> get props => <Object?>[id, name];
}

/// Renames someone the user paid for, from their slip on *Coming back* (FR-PO-6, D247).
final class RenamePerson implements UseCase<Unit, PersonRename> {
  const RenamePerson({required this._shares});

  final SharesRepository _shares;

  /// Renames [PersonRename.id] to the trimmed name.
  ///
  /// Returns [Right] with [unit], or [Left] with `InvalidNameFailure` for a blank name or one over
  /// 20 characters, `PersonNameTakenFailure` when another person has it (E199), or `DatabaseFailure`.
  @override
  TaskEither<Failure, Unit> call(PersonRename params) => _shares.renamePerson(params.id, params.name);
}
