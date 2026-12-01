import 'package:sqflite/sqflite.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/db_row.dart';
import '../../../core/db/db_schema.dart';

/// A `people` row as stored.
typedef PersonRow = ({int id, String name, String lastUsedAt});

/// A `paybacks` row as stored.
typedef PaybackRow = ({int id, int personId, int amountMinor, String date});

/// An `entry_shares` row joined with its entry, as stored.
typedef ShareRecordRow = ({int entryId, int personId, int amountMinor, String date, int categoryId, String? note});

/// Reads and writes `people`, `entry_shares` and `paybacks` rows. Throws what sqflite throws, or
/// [RowFailureException]; repositories turn both into failures.
abstract interface class SharesLocalDataSource {
  /// Every person, newest `last_used_at` first.
  Future<List<PersonRow>> people();

  /// The person named [name] ignoring case (stamped [nowIso]), inserted when none exists.
  Future<PersonRow> personNamed(String name, String nowIso);

  /// Renames person [id] to [name]; returns false, writing nothing, when another person has [name]
  /// ignoring case.
  Future<bool> renamePerson(int id, String name);

  /// Replaces entry [entryId]'s shares with [shares] as `(personId, amountMinor)` and stamps [nowIso].
  Future<void> setShares(int entryId, List<({int personId, int amountMinor})> shares, String nowIso);

  /// Every share joined with its entry; shares of a missing entry are left out.
  Future<List<ShareRecordRow>> shareRecords();

  /// Every payback, oldest first.
  Future<List<PaybackRow>> paybacks();

  /// Inserts a payback and returns its id.
  Future<int> insertPayback(int personId, int amountMinor, String dateIso, String createdAtIso);

  /// Deletes payback [id].
  Future<void> deletePayback(int id);

  /// Sets, adds back or (at 0) deletes each share in one transaction; stamps [nowIso] on people kept above 0.
  Future<void> setShareAmounts(List<({int entryId, int personId, int amountMinor})> changes, String nowIso);
}

/// [SharesLocalDataSource] backed by the app's sqflite database.
final class SqfliteSharesLocalDataSource implements SharesLocalDataSource {
  const SqfliteSharesLocalDataSource(this._database);

  final AppDatabase _database;

  Database get _db => _database.db;

  static PersonRow _person(Map<String, Object?> row) => (
    id: row.intAt(PeopleColumns.id),
    name: row.stringAt(PeopleColumns.name),
    lastUsedAt: row.stringAt(PeopleColumns.lastUsedAt),
  );

  static Future<void> _stamp(DatabaseExecutor db, int personId, String nowIso) => db.update(
    Tables.people,
    <String, Object?>{PeopleColumns.lastUsedAt: nowIso},
    where: '${PeopleColumns.id} = ?',
    whereArgs: <Object?>[personId],
  );

  @override
  Future<List<PersonRow>> people() async {
    final List<Map<String, Object?>> rows = await _db.query(
      Tables.people,
      orderBy: '${PeopleColumns.lastUsedAt} DESC, ${PeopleColumns.id} DESC',
    );
    return rows.map(_person).toList();
  }

  @override
  Future<PersonRow> personNamed(String name, String nowIso) => _db.transaction((Transaction txn) async {
    // why: the unique index is NOCASE, so '=' here matches ignoring case, like the index.
    final List<Map<String, Object?>> found = await txn.query(
      Tables.people,
      where: '${PeopleColumns.name} = ? COLLATE NOCASE',
      whereArgs: <Object?>[name],
    );
    if (found.isEmpty) {
      final int id = await txn.insert(Tables.people, <String, Object?>{
        PeopleColumns.name: name,
        PeopleColumns.lastUsedAt: nowIso,
      });
      return (id: id, name: name, lastUsedAt: nowIso);
    }
    final PersonRow existing = _person(found.first);
    await _stamp(txn, existing.id, nowIso);
    return (id: existing.id, name: existing.name, lastUsedAt: nowIso);
  });

  @override
  Future<bool> renamePerson(int id, String name) => _db.transaction((Transaction txn) async {
    final List<Map<String, Object?>> taken = await txn.query(
      Tables.people,
      where: '${PeopleColumns.name} = ? COLLATE NOCASE AND ${PeopleColumns.id} != ?',
      whereArgs: <Object?>[name, id],
    );
    if (taken.isNotEmpty) {
      return false;
    }
    await txn.update(
      Tables.people,
      <String, Object?>{PeopleColumns.name: name},
      where: '${PeopleColumns.id} = ?',
      whereArgs: <Object?>[id],
    );
    return true;
  });

  @override
  Future<void> setShares(int entryId, List<({int personId, int amountMinor})> shares, String nowIso) =>
      _db.transaction((Transaction txn) async {
        await txn.delete(Tables.entryShares, where: '${EntryShareColumns.entryId} = ?', whereArgs: <Object?>[entryId]);
        for (final ({int personId, int amountMinor}) share in shares) {
          await txn.insert(Tables.entryShares, <String, Object?>{
            EntryShareColumns.entryId: entryId,
            EntryShareColumns.personId: share.personId,
            EntryShareColumns.amountMinor: share.amountMinor,
          });
          await _stamp(txn, share.personId, nowIso);
        }
      });

  @override
  Future<List<ShareRecordRow>> shareRecords() async {
    final List<Map<String, Object?>> rows = await _db.rawQuery(
      'SELECT s.${EntryShareColumns.entryId}, s.${EntryShareColumns.personId}, s.${EntryShareColumns.amountMinor}, '
      't.${TransactionColumns.date}, t.${TransactionColumns.categoryId}, t.${TransactionColumns.note} '
      'FROM ${Tables.entryShares} s JOIN ${Tables.transactions} t ON t.${TransactionColumns.id} = s.${EntryShareColumns.entryId} '
      'ORDER BY t.${TransactionColumns.date}, s.${EntryShareColumns.entryId}, s.${EntryShareColumns.personId}',
    );
    return <ShareRecordRow>[
      for (final Map<String, Object?> row in rows)
        (
          entryId: row.intAt(EntryShareColumns.entryId),
          personId: row.intAt(EntryShareColumns.personId),
          amountMinor: row.intAt(EntryShareColumns.amountMinor),
          date: row.stringAt(TransactionColumns.date),
          categoryId: row.intAt(TransactionColumns.categoryId),
          note: row.stringOrNullAt(TransactionColumns.note),
        ),
    ];
  }

  @override
  Future<List<PaybackRow>> paybacks() async {
    final List<Map<String, Object?>> rows = await _db.query(
      Tables.paybacks,
      orderBy: '${PaybackColumns.date}, ${PaybackColumns.id}',
    );
    return <PaybackRow>[
      for (final Map<String, Object?> row in rows)
        (
          id: row.intAt(PaybackColumns.id),
          personId: row.intAt(PaybackColumns.personId),
          amountMinor: row.intAt(PaybackColumns.amountMinor),
          date: row.stringAt(PaybackColumns.date),
        ),
    ];
  }

  @override
  Future<int> insertPayback(int personId, int amountMinor, String dateIso, String createdAtIso) => _db.insert(
    Tables.paybacks,
    <String, Object?>{
      PaybackColumns.personId: personId,
      PaybackColumns.amountMinor: amountMinor,
      PaybackColumns.date: dateIso,
      PaybackColumns.createdAt: createdAtIso,
    },
  );

  @override
  Future<void> deletePayback(int id) =>
      _db.delete(Tables.paybacks, where: '${PaybackColumns.id} = ?', whereArgs: <Object?>[id]);

  @override
  Future<void> setShareAmounts(List<({int entryId, int personId, int amountMinor})> changes, String nowIso) =>
      _db.transaction((Transaction txn) async {
        for (final ({int entryId, int personId, int amountMinor}) change in changes) {
          final String where = '${EntryShareColumns.entryId} = ? AND ${EntryShareColumns.personId} = ?';
          final List<Object?> args = <Object?>[change.entryId, change.personId];
          if (change.amountMinor == 0) {
            await txn.delete(Tables.entryShares, where: where, whereArgs: args);
          } else {
            final int updated = await txn.update(
              Tables.entryShares,
              <String, Object?>{EntryShareColumns.amountMinor: change.amountMinor},
              where: where,
              whereArgs: args,
            );
            // why: Undo of Won't pay names shares the write-off deleted at ₹0; they must come back (E179).
            if (updated == 0) {
              await txn.insert(Tables.entryShares, <String, Object?>{
                EntryShareColumns.entryId: change.entryId,
                EntryShareColumns.personId: change.personId,
                EntryShareColumns.amountMinor: change.amountMinor,
              });
            }
            await _stamp(txn, change.personId, nowIso);
          }
        }
      });
}
