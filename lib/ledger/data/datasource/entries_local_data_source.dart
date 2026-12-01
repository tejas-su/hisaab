import 'package:sqflite/sqflite.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/db_row.dart';
import '../../../core/db/db_schema.dart';
import '../model/entry_model.dart';

/// Reads and writes `transactions` rows. Throws what sqflite throws, or [RowFailureException]
/// for an unreadable row; repositories turn both into failures.
abstract interface class EntriesLocalDataSource {
  /// Rows dated from [fromIso] to [toIso] inclusive, newest first.
  Future<List<EntryModel>> between(String fromIso, String toIso);

  /// The row with [id], or null.
  Future<EntryModel?> byId(int id);

  /// Inserts [model] (with its id when set) and returns the row id.
  Future<int> insert(EntryModel model);

  /// The paybacks dated from [fromIso] to [toIso] inclusive, oldest first, as (date, amount).
  Future<List<({String date, int amountMinor})>> paybacksBetween(String fromIso, String toIso);

  /// Inserts [model] and its [shares] in one transaction and returns the row id. [shares] are
  /// `(personId, amountMinor)` pairs; the entry id is the inserted row's.
  Future<int> insertWithShares(EntryModel model, List<({int personId, int amountMinor})> shares);

  /// The `entry_shares` rows of [entryIds], read in one query; empty for no ids.
  Future<List<({int entryId, int personId, int amountMinor})>> sharesFor(List<int> entryIds);

  /// Updates row [id] with [model]'s columns and returns the number of rows changed.
  Future<int> update(int id, EntryModel model);

  /// Deletes row [id] and its shares in one transaction and returns the number of rows removed.
  Future<int> delete(int id);

  /// The earliest `created_at` of any row, or null when there are none.
  Future<String?> firstCreatedAt();

  /// The sum of every *Saved* entry and the date of the first, or `firstDate` null with none.
  Future<({int totalMinor, String? firstDate})> savedTotal();

  /// Whether any *Got* row exists.
  Future<bool> anyGot();

  /// The money held from entries dated `fromIso <= date < beforeIso`, in paise: *Got* and paybacks
  /// plus, *Spent* (as paid) and *Saved* minus, *Used* and card bills nothing (BR-26).
  Future<int> balanceMinorBetween(String fromIso, String beforeIso);

  /// Per saving rule id: the sum of its posted *Saved* rows (`putInMinor`) and of the *Used* rows
  /// linked to it (`usedMinor`), plus whether any *Used* row exists at all (`anyUse`).
  Future<({Map<int, int> putInMinor, Map<int, int> usedMinor, bool anyUse})>
  savingTotals();
}

/// [EntriesLocalDataSource] backed by the app's sqflite database.
final class SqfliteEntriesLocalDataSource implements EntriesLocalDataSource {
  const SqfliteEntriesLocalDataSource(this._database);

  final AppDatabase _database;

  Database get _db => _database.db;

  // why: the category's key rides along so a *Not logged* fix is known from the row itself (BR-18);
  // a LEFT JOIN, so a row is never dropped from the money even if its category were missing.
  static const String _selectWithKey =
      'SELECT t.*, c.${CategoryColumns.key} AS ${TransactionColumns.categoryKey} '
      'FROM ${Tables.transactions} t LEFT JOIN ${Tables.categories} c ON c.${CategoryColumns.id} = t.${TransactionColumns.categoryId}';

  @override
  Future<List<EntryModel>> between(String fromIso, String toIso) async {
    final List<Map<String, Object?>> rows = await _db.rawQuery(
      '$_selectWithKey WHERE t.${TransactionColumns.date} BETWEEN ? AND ? '
      'ORDER BY t.${TransactionColumns.date} DESC, t.${TransactionColumns.id} DESC',
      <Object?>[fromIso, toIso],
    );
    return rows
        .map((Map<String, Object?> row) => requireRow(EntryModel.fromRow(row)))
        .toList();
  }

  @override
  Future<EntryModel?> byId(int id) async {
    final List<Map<String, Object?>> rows = await _db.rawQuery(
      '$_selectWithKey WHERE t.${TransactionColumns.id} = ?',
      <Object?>[id],
    );
    return rows.isEmpty ? null : requireRow(EntryModel.fromRow(rows.first));
  }

  @override
  Future<int> insert(EntryModel model) =>
      _db.insert(Tables.transactions, model.toRow());

  @override
  Future<int> update(int id, EntryModel model) => _db.update(
    Tables.transactions,
    model.toRow(),
    where: '${TransactionColumns.id} = ?',
    whereArgs: <Object?>[id],
  );

  @override
  Future<int> insertWithShares(EntryModel model, List<({int personId, int amountMinor})> shares) =>
      _db.transaction((Transaction txn) async {
        final int id = await txn.insert(Tables.transactions, model.toRow());
        for (final ({int personId, int amountMinor}) share in shares) {
          await txn.insert(Tables.entryShares, <String, Object?>{
            EntryShareColumns.entryId: id,
            EntryShareColumns.personId: share.personId,
            EntryShareColumns.amountMinor: share.amountMinor,
          });
        }
        return id;
      });

  @override
  Future<List<({String date, int amountMinor})>> paybacksBetween(String fromIso, String toIso) async {
    final List<Map<String, Object?>> rows = await _db.query(
      Tables.paybacks,
      columns: <String>[PaybackColumns.date, PaybackColumns.amountMinor],
      where: '${PaybackColumns.date} BETWEEN ? AND ?',
      whereArgs: <Object?>[fromIso, toIso],
      orderBy: '${PaybackColumns.date}, ${PaybackColumns.id}',
    );
    return <({String date, int amountMinor})>[
      for (final Map<String, Object?> row in rows) (date: row.stringAt(PaybackColumns.date), amountMinor: row.intAt(PaybackColumns.amountMinor)),
    ];
  }

  @override
  Future<List<({int entryId, int personId, int amountMinor})>> sharesFor(List<int> entryIds) async {
    if (entryIds.isEmpty) {
      return const <({int entryId, int personId, int amountMinor})>[];
    }
    final List<Map<String, Object?>> rows = await _db.query(
      Tables.entryShares,
      where: '${EntryShareColumns.entryId} IN (${List<String>.filled(entryIds.length, '?').join(', ')})',
      whereArgs: entryIds,
      orderBy: '${EntryShareColumns.entryId}, ${EntryShareColumns.personId}',
    );
    return <({int entryId, int personId, int amountMinor})>[
      for (final Map<String, Object?> row in rows)
        (
          entryId: row.intAt(EntryShareColumns.entryId),
          personId: row.intAt(EntryShareColumns.personId),
          amountMinor: row.intAt(EntryShareColumns.amountMinor),
        ),
    ];
  }

  @override
  Future<int> delete(int id) => _db.transaction((Transaction txn) async {
        await txn.delete(
          Tables.entryShares,
          where: '${EntryShareColumns.entryId} = ?',
          whereArgs: <Object?>[id],
        );
        return txn.delete(
          Tables.transactions,
          where: '${TransactionColumns.id} = ?',
          whereArgs: <Object?>[id],
        );
      });

  @override
  Future<String?> firstCreatedAt() async {
    const String first = 'first';
    final List<Map<String, Object?>> rows = await _db.rawQuery(
      'SELECT MIN(${TransactionColumns.createdAt}) AS $first FROM ${Tables.transactions}',
    );
    return rows.single.stringOrNullAt(first);
  }

  @override
  Future<({int totalMinor, String? firstDate})> savedTotal() async {
    const String total = 'total';
    const String first = 'first';
    final List<Map<String, Object?>> rows = await _db.rawQuery(
      'SELECT COALESCE(SUM(${TransactionColumns.amountMinor}), 0) AS $total, MIN(${TransactionColumns.date}) AS $first '
      'FROM ${Tables.transactions} WHERE ${TransactionColumns.kind} = ?',
      <Object?>[EntryKindValues.saved],
    );
    return (
      totalMinor: rows.single.intAt(total),
      firstDate: rows.single.stringOrNullAt(first),
    );
  }

  @override
  Future<bool> anyGot() async {
    final List<Map<String, Object?>> rows = await _db.rawQuery(
      'SELECT EXISTS(SELECT 1 FROM ${Tables.transactions} WHERE ${TransactionColumns.kind} = ?) AS any',
      <Object?>[EntryKindValues.got],
    );
    return rows.single.intAt('any') == 1;
  }

  @override
  Future<int> balanceMinorBetween(String fromIso, String beforeIso) async {
    const String total = 'total';
    final List<Map<String, Object?>> entries = await _db.rawQuery(
      'SELECT COALESCE(SUM(CASE ${TransactionColumns.kind} '
      "WHEN '${EntryKindValues.got}' THEN ${TransactionColumns.amountMinor} "
      "WHEN '${EntryKindValues.spent}' THEN -${TransactionColumns.amountMinor} "
      "WHEN '${EntryKindValues.saved}' THEN -${TransactionColumns.amountMinor} "
      'ELSE 0 END), 0) AS $total '
      'FROM ${Tables.transactions} WHERE ${TransactionColumns.date} >= ? AND ${TransactionColumns.date} < ?',
      <Object?>[fromIso, beforeIso],
    );
    final List<Map<String, Object?>> paybacks = await _db.rawQuery(
      'SELECT COALESCE(SUM(${PaybackColumns.amountMinor}), 0) AS $total '
      'FROM ${Tables.paybacks} WHERE ${PaybackColumns.date} >= ? AND ${PaybackColumns.date} < ?',
      <Object?>[fromIso, beforeIso],
    );
    return entries.single.intAt(total) + paybacks.single.intAt(total);
  }

  @override
  Future<({Map<int, int> putInMinor, Map<int, int> usedMinor, bool anyUse})>
  savingTotals() async {
    final Map<int, int> putIn = await _sumsBy(
      TransactionColumns.recurringId,
      EntryKindValues.saved,
    );
    final Map<int, int> used = await _sumsBy(
      TransactionColumns.savingId,
      EntryKindValues.used,
    );
    final List<Map<String, Object?>> any = await _db.rawQuery(
      'SELECT EXISTS(SELECT 1 FROM ${Tables.transactions} WHERE ${TransactionColumns.kind} = ?) AS any',
      <Object?>[EntryKindValues.used],
    );
    return (
      putInMinor: putIn,
      usedMinor: used,
      anyUse: any.single.intAt('any') == 1,
    );
  }

  Future<Map<int, int>> _sumsBy(String linkColumn, String kind) async {
    const String total = 'total';
    final List<Map<String, Object?>> rows = await _db.rawQuery(
      'SELECT $linkColumn AS link, SUM(${TransactionColumns.amountMinor}) AS $total '
      'FROM ${Tables.transactions} WHERE ${TransactionColumns.kind} = ? AND $linkColumn IS NOT NULL GROUP BY $linkColumn',
      <Object?>[kind],
    );
    return <int, int>{
      for (final Map<String, Object?> row in rows)
        row.intAt('link'): row.intAt(total),
    };
  }
}
