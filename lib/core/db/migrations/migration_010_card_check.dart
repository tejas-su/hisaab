import 'package:sqflite/sqflite.dart';

import '../db_schema.dart';

/// Schema v10: a card bill paid keeps whether it was paid in full and on time, and a card bill keeps its limit and
/// interest (SPEC BR-27, D250, D252).
///
/// All four columns are null on every existing row, which means "not answered" or "not set".
Future<void> migration010CardCheck(DatabaseExecutor db) async {
  await db.execute(
    'ALTER TABLE ${Tables.transactions} ADD COLUMN ${TransactionColumns.cardPaidFull} INTEGER '
    'CHECK (${TransactionColumns.cardPaidFull} IS NULL OR ${TransactionColumns.cardPaidFull} IN (0, 1))',
  );
  await db.execute(
    'ALTER TABLE ${Tables.transactions} ADD COLUMN ${TransactionColumns.cardOnTime} INTEGER '
    'CHECK (${TransactionColumns.cardOnTime} IS NULL OR ${TransactionColumns.cardOnTime} IN (0, 1))',
  );
  await db.execute(
    'ALTER TABLE ${Tables.recurring} ADD COLUMN ${RecurringColumns.cardLimitMinor} INTEGER '
    'CHECK (${RecurringColumns.cardLimitMinor} IS NULL OR ${RecurringColumns.cardLimitMinor} > 0)',
  );
  await db.execute(
    'ALTER TABLE ${Tables.recurring} ADD COLUMN ${RecurringColumns.cardInterestBp} INTEGER '
    'CHECK (${RecurringColumns.cardInterestBp} IS NULL OR ${RecurringColumns.cardInterestBp} BETWEEN 1 AND 999)',
  );
}
