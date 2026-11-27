import 'package:sqflite/sqflite.dart';

import '../db_schema.dart';

/// Schema v8: the people an expense is split with, what each owes, and what they paid back (SPEC BR-25).
///
/// Three new tables, no change to existing rows: until a split is made they stay empty.
Future<void> migration008PaidForOthers(DatabaseExecutor db) async {
  await db.execute(
    'CREATE TABLE ${Tables.people} ('
    '${PeopleColumns.id} INTEGER PRIMARY KEY AUTOINCREMENT, '
    '${PeopleColumns.name} TEXT NOT NULL CHECK (length(${PeopleColumns.name}) BETWEEN 1 AND 20), '
    '${PeopleColumns.lastUsedAt} TEXT NOT NULL)',
  );
  await db.execute('CREATE UNIQUE INDEX people_name ON ${Tables.people} (${PeopleColumns.name} COLLATE NOCASE)');
  await db.execute(
    'CREATE TABLE ${Tables.entryShares} ('
    '${EntryShareColumns.entryId} INTEGER NOT NULL, '
    '${EntryShareColumns.personId} INTEGER NOT NULL, '
    '${EntryShareColumns.amountMinor} INTEGER NOT NULL CHECK (${EntryShareColumns.amountMinor} > 0), '
    'PRIMARY KEY (${EntryShareColumns.entryId}, ${EntryShareColumns.personId}))',
  );
  await db.execute(
    'CREATE TABLE ${Tables.paybacks} ('
    '${PaybackColumns.id} INTEGER PRIMARY KEY AUTOINCREMENT, '
    '${PaybackColumns.personId} INTEGER NOT NULL, '
    '${PaybackColumns.amountMinor} INTEGER NOT NULL CHECK (${PaybackColumns.amountMinor} > 0), '
    '${PaybackColumns.date} TEXT NOT NULL, '
    '${PaybackColumns.createdAt} TEXT NOT NULL)',
  );
}
