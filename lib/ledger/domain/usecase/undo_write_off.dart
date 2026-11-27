import 'package:fpdart/fpdart.dart';

import '../../../core/errors/failure.dart';
import '../../../core/usecases/use_case.dart';
import '../entities/write_off_outcome.dart';
import '../repository/shares_repository.dart';

/// Undoes *Won't pay* by putting the old share amounts back (SPEC BR-25, E179).
final class UndoWriteOff implements UseCase<Unit, WriteOffOutcome> {
  const UndoWriteOff({required this._shares});

  final SharesRepository _shares;

  /// Returns [Right] with [unit] once every share has its old amount, or [Left] with
  /// `DatabaseFailure` (nothing written).
  @override
  TaskEither<Failure, Unit> call(WriteOffOutcome params) => _shares.setShareAmounts(params.previous);
}
