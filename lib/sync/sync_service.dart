import 'dart:async';
import 'dart:math';

import '../data/visit.dart';
import '../data/visit_repository.dart';

abstract interface class VisitEndpoint {
  /// Implementations must deduplicate using visit.id, including its photo upload.
  Future<void> upload(Visit visit);
}

/// Deliberately local: no server, credentials, or connectivity required.
class StubEndpoint implements VisitEndpoint {
  StubEndpoint({this.readPhoto});
  final Future<List<int>> Function(Visit)? readPhoto;
  bool available = true;
  final acceptedIds = <String>{};
  @override
  Future<void> upload(Visit visit) async {
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (!available) throw StateError('Demo service unavailable');
    if (readPhoto != null && (await readPhoto!(visit)).isEmpty) {
      throw StateError('Photo is empty');
    }
    acceptedIds.add(visit.id);
  }
}

class SyncService {
  SyncService(this.repository, this.endpoint, {DateTime Function()? now})
    : now = now ?? DateTime.now;
  final VisitRepository repository;
  final VisitEndpoint endpoint;
  final DateTime Function() now;
  Future<void>? _running;
  String? uploadingId;
  Future<void> Function()? onChanged;

  static Duration retryDelay(int attempts) =>
      Duration(seconds: min(300, 5 * pow(2, min(attempts - 1, 6))).toInt());

  Future<void> sync({bool force = false}) {
    // Launch, timer, resume and manual retry share one worker.
    return _running ??= _drain(force).whenComplete(() => _running = null);
  }

  Future<void> _drain(bool force) async {
    for (final visit in await repository.pending()) {
      if (!force &&
          visit.nextRetryAt != null &&
          now().isBefore(visit.nextRetryAt!)) {
        continue;
      }
      uploadingId = visit.id;
      await onChanged?.call();
      try {
        try {
          await endpoint.upload(visit);
        } catch (_) {
          final attempts = visit.attempts + 1;
          await repository.markFailed(
            visit.id,
            attempts,
            now().add(retryDelay(attempts)),
          );
          continue;
        }
        // If the app dies after upload, the stable ID makes its next retry safe.
        // A database error here is not an upload failure: surface it to the UI.
        await repository.markSynced(visit.id);
      } finally {
        uploadingId = null;
        await onChanged?.call();
      }
    }
  }
}
