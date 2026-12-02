import 'package:sqflite/sqflite.dart';

import '../db_schema.dart';

/// Schema v9: indexes for the all-time totals and the payback window, so they stay quick as years of entries pile up (D249).
///
/// Indexes only: no table or row changes. `kind` serves the saving, saved and *got* totals that Home asks for on every
/// load; `created_at` serves the first entry made (the install day) and the backup's new-entry count; `paybacks.date`
/// serves each cycle's paybacks.
Future<void> migration009QueryIndexes(DatabaseExecutor db) async {
  await db.execute('CREATE INDEX ix_transactions_kind ON ${Tables.transactions}(${TransactionColumns.kind})');
  await db.execute('CREATE INDEX ix_transactions_created_at ON ${Tables.transactions}(${TransactionColumns.createdAt})');
  await db.execute('CREATE INDEX ix_paybacks_date ON ${Tables.paybacks}(${PaybackColumns.date})');
}
