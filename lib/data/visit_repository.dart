import '../objectbox.g.dart';
import 'visit.dart';
import 'visit_record.dart';

class VisitRepository {
  VisitRepository._(this._store) : _visits = _store.box<VisitRecord>();
  final Store _store;
  final Box<VisitRecord> _visits;

  static Future<VisitRepository> open(String directory) async =>
      VisitRepository._(await openStore(directory: directory));

  Future<void> insert(Visit visit) async {
    // A duplicate UUID is rejected by the unique index, never silently replaced.
    await _visits.putAsync(VisitRecord.fromVisit(visit), mode: PutMode.insert);
  }

  Future<List<Visit>> all() async {
    final query = _visits
        .query()
        .order(VisitRecord_.createdAt, flags: Order.descending)
        .order(VisitRecord_.visitId, flags: Order.descending)
        .build();
    try {
      return (await query.findAsync()).map((v) => v.toVisit()).toList();
    } finally {
      query.close();
    }
  }

  Future<List<Visit>> pending() async {
    final query = _visits
        .query(VisitRecord_.synced.equals(false))
        .order(VisitRecord_.createdAt)
        .build();
    try {
      return (await query.findAsync()).map((v) => v.toVisit()).toList();
    } finally {
      query.close();
    }
  }

  Future<void> markSynced(String id) async => _update(id, (record) {
    record.synced = true;
    record.nextRetryAt = null;
  });

  Future<void> markFailed(String id, int attempts, DateTime retryAt) async =>
      _update(id, (record) {
        record.attempts = attempts;
        record.nextRetryAt = retryAt;
      });

  void _update(String id, void Function(VisitRecord) change) {
    // Read and write together: retry metadata and sync status commit atomically.
    _store.runInTransaction(TxMode.write, () {
      final query = _visits.query(VisitRecord_.visitId.equals(id)).build();
      try {
        final record = query.findUnique();
        if (record == null) throw StateError('Saved visit was not found: $id');
        change(record);
        _visits.put(record, mode: PutMode.update);
      } finally {
        query.close();
      }
    });
  }

  Future<void> close() async {
    _store.close();
  }
}
