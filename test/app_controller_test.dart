import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:store_visit/app_controller.dart';
import 'package:store_visit/data/photo_store.dart';
import 'package:store_visit/data/visit_repository.dart';
import 'package:store_visit/sync/sync_service.dart';

void main() {
  test(
    'loading ends after reading disk and save commits a permanent photo',
    () async {
      final root = await Directory.systemTemp.createTemp('visit_controller');
      final repository = await VisitRepository.open('${root.path}/objectbox');
      final photos = PhotoStore(Directory('${root.path}/photos'));
      final endpoint = StubEndpoint()..available = false;
      final container = ProviderContainer(
        overrides: [
          repositoryProvider.overrideWithValue(repository),
          photosProvider.overrideWithValue(photos),
          endpointProvider.overrideWithValue(endpoint),
        ],
      );
      final controller = container.read(appProvider.notifier);
      await controller.refresh();
      expect(container.read(appProvider).loading, false);
      final source = File('${root.path}/source.jpg');
      await source.writeAsBytes([1, 2, 3]);
      await controller.save(
        shop: 'Market',
        outcome: 'Order taken',
        note: '',
        photo: XFile(source.path),
      );
      await source.delete();
      final saved = (await repository.all()).single;
      expect(await photos.file(saved.photoName).readAsBytes(), [1, 2, 3]);
      expect(container.read(appProvider).visits.single.shop, 'Market');
      await controller.sync();
      container.dispose();
      await repository.close();
      await root.delete(recursive: true);
    },
  );
}
