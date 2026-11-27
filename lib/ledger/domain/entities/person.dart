import 'package:equatable/equatable.dart';

/// Someone the user has paid for (BR-25).
final class Person extends Equatable {
  const Person({required this.id, required this.name, required this.lastUsedAt});

  final int id;
  final String name;

  /// When the person was last picked on a split; orders the person chips.
  final DateTime lastUsedAt;

  @override
  List<Object?> get props => <Object?>[id, name, lastUsedAt];
}
