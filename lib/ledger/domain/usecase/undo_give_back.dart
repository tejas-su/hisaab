import 'package:fpdart/fpdart.dart';

import '../../../core/errors/failure.dart';
import '../../../core/usecases/use_case.dart';
import '../entities/payback.dart';
import '../repository/shares_repository.dart';

/// Undoes *Got it back* by deleting the payback it recorded (SPEC BR-25, E179).
final class UndoGiveBack implements UseCase<Unit, Payback> {
  const UndoGiveBack({required this._shares});

  final SharesRepository _shares;

  /// Returns [Right] with [unit] once the payback is gone, or [Left] with `DatabaseFailure`.
  @override
  TaskEither<Failure, Unit> call(Payback params) => _shares.deletePayback(params.id);
}
