import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:store_visit/data/visit.dart';
import 'package:store_visit/data/visit_repository.dart';
import 'package:store_visit/sync/sync_service.dart';

class TestEndpoint implements VisitEndpoint {
  bool fails = true;
  int calls = 0;
  Completer<void>? gate;
  @override
  Future<void> upload(Visit visit) async {
    calls++;
    await gate?.future;
    if (fails) throw const SocketException('offline');
  }
}

Visit visit(String id) => Visit(
  id: id,
  shop: 'Corner Market',
  outcome: 'Order taken',
  note: 'Back on Friday',
  photoName: 'shop.jpg',
  createdAt: DateTime(2026, 12, 18),
);

void main() {
  late Directory temp;
  late VisitRepository repository;
  late String dbPath;
  setUp(() async {
    temp = await Directory.systemTemp.createTemp('visit_sync_test');
    dbPath = p.join(temp.path, 'objectbox');
    repository = await VisitRepository.open(dbPath);
  });
  tearDown(() async {
    await repository.close();
    await temp.delete(recursive: true);
  });

  test('failure survives reopening; respects backoff, retries and skips synced visits', () async {
    var now = DateTime(2026, 12, 18, 10);
    final endpoint = TestEndpoint();
    await repository.insert(visit('one'));
    var sync = SyncService(repository, endpoint, now: () => now);
    await sync.sync();
    expect(endpoint.calls, 1);
    var stored = (await repository.all()).single;
    expect(stored.synced, false);
    expect(stored.attempts, 1);
    expect(stored.nextRetryAt, now.add(const Duration(seconds: 5)));
    await repository.close();
    repository = await VisitRepository.open(dbPath);
    sync = SyncService(repository, endpoint, now: () => now);
    expect((await repository.all()).single.note, 'Back on Friday');
    endpoint.fails = false;
    await sync.sync();
    expect(
      endpoint.calls,
      1,
      reason: 'Must wait until persisted next retry time',
    );
    now = now.add(const Duration(seconds: 5));
    await sync.sync();
    stored = (await repository.all()).single;
    expect(stored.synced, true);
    expect(stored.nextRetryAt, isNull);
    await sync.sync(force: true);
    expect(endpoint.calls, 2, reason: 'Synced rows must never upload again');
  });

  test(
    'concurrent triggers share a worker and manual retry bypasses backoff',
    () async {
      final endpoint = TestEndpoint();
      await repository.insert(visit('one'));
      final sync = SyncService(repository, endpoint);
      await sync.sync();
      endpoint.fails = false;
      endpoint.gate = Completer<void>();
      final first = sync.sync(force: true);
      final second = sync.sync(force: true);
      expect(identical(first, second), true);
      endpoint.gate!.complete();
      await Future.wait([first, second]);
      expect(endpoint.calls, 2);
      expect((await repository.all()).single.synced, true);
    },
  );

  test('one failed visit does not block the rest of the queue', () async {
    await repository.insert(visit('one'));
    await repository.insert(visit('two'));
    final endpoint = TestEndpoint();
    await SyncService(repository, endpoint).sync();
    expect(endpoint.calls, 2);
    expect((await repository.pending()).length, 2);
  });

  test('duplicate visit UUID cannot overwrite a saved visit', () async {
    await repository.insert(visit('one'));
    await expectLater(repository.insert(visit('one')), throwsException);
    expect((await repository.all()).length, 1);
    expect((await repository.all()).single.id, 'one');
  });

  test('retry delay doubles and caps at five minutes', () {
    expect(SyncService.retryDelay(1), const Duration(seconds: 5));
    expect(SyncService.retryDelay(2), const Duration(seconds: 10));
    expect(SyncService.retryDelay(20), const Duration(minutes: 5));
  });
}
