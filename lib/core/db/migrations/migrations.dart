import 'package:sqflite/sqflite.dart';

import 'migration_001_initial.dart';
import 'migration_002_bill_icon.dart';
import 'migration_003_savings_and_changing_bills.dart';
import 'migration_004_suggestion_state.dart';
import 'migration_005_fix_used_and_asked.dart';
import 'migration_006_nudge_state.dart';
import 'migration_007_saving_target.dart';
import 'migration_008_paid_for_others.dart';
import 'migration_009_query_indexes.dart';
import 'migration_010_card_check.dart';

/// One schema step; migration `n` upgrades the database from version `n - 1` to `n`.
typedef Migration = Future<void> Function(DatabaseExecutor db);

/// Every migration in order. Append new ones; never edit or reorder shipped entries.
const List<Migration> migrations = <Migration>[
  migration001Initial,
  migration002BillIcon,
  migration003SavingsAndChangingBills,
  migration004SuggestionState,
  migration005FixUsedAndAsked,
  migration006NudgeState,
  migration007SavingTarget,
  migration008PaidForOthers,
  migration009QueryIndexes,
  migration010CardCheck,
];

/// Runs the migrations that take a database from version [from] to version [to].
Future<void> runMigrations(DatabaseExecutor db, {required int from, required int to}) async {
  for (final Migration migration in migrations.sublist(from, to)) {
    await migration(db);
  }
}
