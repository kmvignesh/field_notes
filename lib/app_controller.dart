import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import 'data/photo_store.dart';
import 'data/visit.dart';
import 'data/visit_repository.dart';
import 'sync/sync_service.dart';

final repositoryProvider = Provider<VisitRepository>(
  (_) => throw UnimplementedError(),
);
final photosProvider = Provider<PhotoStore>((_) => throw UnimplementedError());
final endpointProvider = Provider<StubEndpoint>(
  (ref) => StubEndpoint(
    readPhoto: (visit) =>
        ref.read(photosProvider).file(visit.photoName).readAsBytes(),
  ),
);
final appProvider = NotifierProvider<AppController, AppState>(
  AppController.new,
);

class AppState {
  const AppState({
    this.visits = const [],
    this.loading = false,
    this.error,
    this.uploadingId,
    this.serviceAvailable = true,
  });
  final List<Visit> visits;
  final bool loading;
  final String? error;
  final String? uploadingId;
  final bool serviceAvailable;
}

class AppController extends Notifier<AppState> {
  late SyncService syncService;
  bool _disposed = false;
  bool active = true;
  @override
  AppState build() {
    syncService = SyncService(
      ref.read(repositoryProvider),
      ref.read(endpointProvider),
    );
    syncService.onChanged = refresh;
    var visibleDate = DateTime.now();
    final timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!active) return;
      final now = DateTime.now();
      if (now.year != visibleDate.year ||
          now.month != visibleDate.month ||
          now.day != visibleDate.day) {
        visibleDate = now;
        unawaited(refresh()); // Keep “today” correct across midnight.
      }
      unawaited(sync());
    });
    ref.onDispose(() {
      _disposed = true;
      timer.cancel();
      syncService.onChanged = null;
    });
    Future.microtask(() async {
      await refresh();
      await sync();
    });
    return const AppState(loading: true);
  }

  Future<void> refresh() async {
    try {
      final visits = await ref.read(repositoryProvider).all();
      if (_disposed) return;
      state = AppState(
        visits: List.unmodifiable(visits),
        uploadingId: syncService.uploadingId,
        serviceAvailable: ref.read(endpointProvider).available,
      );
    } catch (_) {
      _showError('Could not read saved visits. Please retry.');
    }
  }

  void _showError(String message) {
    if (_disposed) return;
    state = AppState(
      visits: state.visits,
      error: message,
      serviceAvailable: state.serviceAvailable,
      uploadingId: syncService.uploadingId,
    );
  }

  Future<void> sync({bool force = false}) async {
    try {
      await syncService.sync(force: force);
    } catch (_) {
      _showError('Could not update sync status. Your saved visits are kept.');
    }
  }

  void setService(bool available) {
    ref.read(endpointProvider).available = available;
    state = AppState(
      visits: state.visits,
      uploadingId: state.uploadingId,
      serviceAvailable: available,
    );
    if (available) unawaited(sync(force: true));
  }

  Future<void> save({
    required String shop,
    required String outcome,
    required String note,
    required XFile photo,
  }) async {
    final id = const Uuid().v4();
    final photos = ref.read(photosProvider);
    final name = await photos.persist(photo, id);
    // Never acknowledge a save until ObjectBox commits. A failed insert may leave an
    // unreferenced photo, which is safer than deleting a potentially committed one.
    await ref
        .read(repositoryProvider)
        .insert(
          Visit(
            id: id,
            shop: shop,
            outcome: outcome,
            note: note,
            photoName: name,
            createdAt: DateTime.now(),
          ),
        );
    photos.recovered = null;
    // Recovery cleanup must never turn a committed save into an apparent failure.
    try {
      if (await photos.file('recovered.jpg').exists()) {
        await photos.file('recovered.jpg').delete();
      }
    } catch (_) {
      /* A leftover recovery copy is harmless. */
    }
    await refresh();
    unawaited(sync());
  }
}
