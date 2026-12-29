import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import '../../core/errors/exceptions.dart';

/// Represents a single pending sync operation.
class SyncQueueItem {
  final int? id;
  final String entityType;
  final String entityId;
  final String operation; // CREATE, UPDATE, DELETE
  final String? payload;
  final int retryCount;
  final String status; // PENDING, PROCESSING, FAILED
  final DateTime createdAt;

  /// Money and goods in the operation, so a refused sale can be recognised on
  /// screen: the payload itself has only product ids.
  final double? amount;
  final String? summary;

  /// Why the server refused it last time. Set once an attempt has failed.
  final int? lastStatusCode;
  final String? lastError;

  const SyncQueueItem({
    this.id,
    required this.entityType,
    required this.entityId,
    required this.operation,
    this.payload,
    this.retryCount = 0,
    this.status = 'PENDING',
    required this.createdAt,
    this.amount,
    this.summary,
    this.lastStatusCode,
    this.lastError,
  });

  /// The name and the money inside the payload, for operations that carry them.
  String? get payloadName => _decoded['name'] as String?;
  double? get payloadAmount => (_decoded['amount'] as num?)?.toDouble();

  Map<String, dynamic> get _decoded => payload == null
      ? const {}
      : jsonDecode(payload!) as Map<String, dynamic>;

  /// The same operation with temporary ids swapped for the server's.
  SyncQueueItem withRealIds(Map<String, String> realIds) {
    if (realIds.isEmpty) return this;
    Object? swap(Object? value) => switch (value) {
          final String s => realIds[s] ?? s,
          final List<dynamic> list => list.map(swap).toList(),
          final Map<String, dynamic> map =>
            map.map((key, v) => MapEntry(key, swap(v))),
          _ => value,
        };
    return copyWith(
      entityId: entityId.split(':').map((part) => realIds[part] ?? part).join(':'),
      payload: payload == null ? null : jsonEncode(swap(jsonDecode(payload!))),
    );
  }

  SyncQueueItem copyWith({
    int? id,
    String? entityType,
    String? entityId,
    String? operation,
    String? payload,
    int? retryCount,
    String? status,
    DateTime? createdAt,
    double? amount,
    String? summary,
    int? lastStatusCode,
    String? lastError,
  }) {
    return SyncQueueItem(
      id: id ?? this.id,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      operation: operation ?? this.operation,
      payload: payload ?? this.payload,
      retryCount: retryCount ?? this.retryCount,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      amount: amount ?? this.amount,
      summary: summary ?? this.summary,
      lastStatusCode: lastStatusCode ?? this.lastStatusCode,
      lastError: lastError ?? this.lastError,
    );
  }
}

/// Manages a queue of operations to be synced when connectivity is restored.
///
/// Nothing leaves the queue unless the server accepted it or the user threw it
/// away. An operation the server refuses is kept as FAILED: it may be a sale
/// the cashier has already taken money for.
class SyncQueue {
  final Database _db;

  static const _tableName = 'sync_queue';
  static const int maxRetries = 5;

  SyncQueue({required Database database}) : _db = database;

  static Future<void> createTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $_tableName (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        entity_type TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        operation TEXT NOT NULL,
        payload TEXT,
        retry_count INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'PENDING',
        created_at TEXT NOT NULL,
        amount REAL,
        summary TEXT,
        last_status INTEGER,
        last_error TEXT
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_sync_queue_status ON $_tableName (status)',
    );
  }

  /// Version 1 had no FAILED rows and no reason for a refusal.
  static Future<void> upgradeToV2(DatabaseExecutor db) async {
    await db.execute('ALTER TABLE $_tableName ADD COLUMN amount REAL');
    await db.execute('ALTER TABLE $_tableName ADD COLUMN summary TEXT');
    await db.execute('ALTER TABLE $_tableName ADD COLUMN last_status INTEGER');
    await db.execute('ALTER TABLE $_tableName ADD COLUMN last_error TEXT');
    await db.update(
      _tableName,
      {'status': 'FAILED'},
      where: 'retry_count >= ?',
      whereArgs: [maxRetries],
    );
  }

  /// Enqueue a new sync operation.
  Future<void> enqueue({
    required String entityType,
    required String entityId,
    required String operation,
    Map<String, dynamic>? payload,
    double? amount,
    String? summary,
  }) async {
    try {
      // If there's already a pending operation for the same entity, update it
      final existing = await _db.query(
        _tableName,
        where: 'entity_type = ? AND entity_id = ? AND status = ?',
        whereArgs: [entityType, entityId, 'PENDING'],
        limit: 1,
      );

      if (existing.isNotEmpty) {
        if (existing.first['operation'] == 'CREATE') {
          if (operation == 'DELETE') {
            // Created offline and now deleted: the server never needs to know.
            await _db.delete(
              _tableName,
              where: 'id = ?',
              whereArgs: [existing.first['id']],
            );
            return;
          }
          // The server has not seen it yet, so an edit is part of creating it.
          final created = existing.first['payload'] as String?;
          payload = {
            if (created != null) ...jsonDecode(created) as Map<String, dynamic>,
            ...?payload,
          };
          operation = 'CREATE';
        }
        // Update the existing entry with the new operation / payload
        await _db.update(
          _tableName,
          {
            'operation': operation,
            'payload': payload != null ? jsonEncode(payload) : null,
            'retry_count': 0,
            'status': 'PENDING',
          },
          where: 'id = ?',
          whereArgs: [existing.first['id']],
        );
      } else {
        await _db.insert(_tableName, {
          'entity_type': entityType,
          'entity_id': entityId,
          'operation': operation,
          'payload': payload != null ? jsonEncode(payload) : null,
          'retry_count': 0,
          'status': 'PENDING',
          'created_at': DateTime.now().toIso8601String(),
          'amount': amount,
          'summary': summary,
        });
      }
    } catch (e) {
      throw CacheException('Failed to enqueue sync operation: $e');
    }
  }

  /// Get all pending items ordered by creation time.
  Future<List<SyncQueueItem>> getPendingItems() async {
    try {
      final rows = await _db.query(
        _tableName,
        where: 'status = ?',
        whereArgs: ['PENDING'],
        orderBy: 'created_at ASC, id ASC',
      );
      return rows.map(_mapRow).toList();
    } catch (e) {
      throw CacheException('Failed to get pending sync items: $e');
    }
  }

  /// Mark an item as processing.
  Future<void> markProcessing(int id) async {
    await _db.update(
      _tableName,
      {'status': 'PROCESSING'},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Remove a successfully synced item.
  Future<void> markCompleted(int id) async {
    await _db.delete(_tableName, where: 'id = ?', whereArgs: [id]);
  }

  /// The server could not handle it this time. Tried again later, and kept as
  /// FAILED once [maxRetries] attempts are used up.
  Future<void> markFailed(int id, {int? statusCode, String? error}) async {
    await _db.rawUpdate(
      'UPDATE $_tableName SET '
      'status = CASE WHEN retry_count + 1 >= ? THEN ? ELSE ? END, '
      'retry_count = retry_count + 1, last_status = ?, last_error = ? '
      'WHERE id = ?',
      [maxRetries, 'FAILED', 'PENDING', statusCode, error, id],
    );
  }

  /// The server refused it, and sending the same thing again cannot help until
  /// the user changes something, such as the stock.
  Future<void> markRejected(int id, {int? statusCode, String? error}) async {
    await _db.update(
      _tableName,
      {'status': 'FAILED', 'last_status': statusCode, 'last_error': error},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Put an item back untouched: the network went away before it was answered.
  Future<void> release(int id) async {
    await _db.update(
      _tableName,
      {'status': 'PENDING'},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Put back items that were being sent when the app was closed.
  Future<void> recoverInterrupted() async {
    await _db.update(
      _tableName,
      {'status': 'PENDING'},
      where: 'status = ?',
      whereArgs: ['PROCESSING'],
    );
  }

  /// Operations the server refused, oldest first.
  Future<List<SyncQueueItem>> getFailedItems() async {
    final rows = await _db.query(
      _tableName,
      where: 'status = ?',
      whereArgs: ['FAILED'],
      orderBy: 'created_at ASC, id ASC',
    );
    return rows.map(_mapRow).toList();
  }

  Future<int> failedCount() async {
    final result = await _db.rawQuery(
      'SELECT COUNT(*) as count FROM $_tableName WHERE status = ?',
      ['FAILED'],
    );
    return (result.first['count'] as int?) ?? 0;
  }

  /// Queue every refused operation again. All together, because a refused sale
  /// may depend on a refused product before it.
  Future<void> retryFailed() async {
    await _db.update(
      _tableName,
      {'status': 'PENDING', 'retry_count': 0},
      where: 'status = ?',
      whereArgs: ['FAILED'],
    );
  }

  /// Throw a refused operation away. Only ever on the user's word.
  Future<void> discard(int id) async {
    await _db.delete(_tableName, where: 'id = ?', whereArgs: [id]);
  }

  /// Something created offline now has its real id. Operations queued after it
  /// still name the temporary one, which the server does not know.
  Future<void> replaceTempId(String tempId, String realId) async {
    for (final row in await _db.query(_tableName)) {
      final item = _mapRow(row);
      final updated = item.withRealIds({tempId: realId});
      if (updated.entityId == item.entityId && updated.payload == item.payload) {
        continue;
      }
      await _db.update(
        _tableName,
        {'entity_id': updated.entityId, 'payload': updated.payload},
        where: 'id = ?',
        whereArgs: [item.id],
      );
    }
  }

  /// Get the number of pending items.
  Future<int> pendingCount() async {
    final result = await _db.rawQuery(
      'SELECT COUNT(*) as count FROM $_tableName WHERE status IN (?, ?)',
      ['PENDING', 'PROCESSING'],
    );
    return (result.first['count'] as int?) ?? 0;
  }

  SyncQueueItem _mapRow(Map<String, dynamic> row) {
    return SyncQueueItem(
      id: row['id'] as int?,
      entityType: row['entity_type'] as String,
      entityId: row['entity_id'] as String,
      operation: row['operation'] as String,
      payload: row['payload'] as String?,
      retryCount: row['retry_count'] as int? ?? 0,
      status: row['status'] as String? ?? 'PENDING',
      createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
      amount: (row['amount'] as num?)?.toDouble(),
      summary: row['summary'] as String?,
      lastStatusCode: row['last_status'] as int?,
      lastError: row['last_error'] as String?,
    );
  }
}
