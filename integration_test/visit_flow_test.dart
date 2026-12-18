// Real ObjectBox + filesystem + widgets on Android/iOS. Only image selection is
// replaced, so the flow is repeatable without camera hardware or permissions.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:store_visit/app_controller.dart';
import 'package:store_visit/data/photo_store.dart';
import 'package:store_visit/data/visit_repository.dart';
import 'package:store_visit/main.dart';
import 'package:store_visit/sync/sync_service.dart';

class FixturePicker extends ImagePicker {
  FixturePicker(this.path);
  final String path;
  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async => XFile(path);
}

Future<File> storefront(Directory root) async {
  final recorder = ui.PictureRecorder();
  final c = Canvas(recorder);
  c.drawColor(const Color(0xFFE6DFC9), BlendMode.src);
  final paint = Paint()..color = const Color(0xFFFAF7ED);
  c.drawRect(const Rect.fromLTWH(40, 70, 560, 360), paint);
  paint.color = const Color(0xFF146B54);
  c.drawRect(const Rect.fromLTWH(30, 60, 580, 105), paint);
  for (var i = 0; i < 10; i++) {
    paint.color = i.isEven ? const Color(0xFFCC6E45) : const Color(0xFFF4DFB3);
    c.drawRect(Rect.fromLTWH(30 + i * 58, 165, 58, 60), paint);
  }
  paint.color = const Color(0xFF365B60);
  c.drawRect(const Rect.fromLTWH(70, 245, 290, 155), paint);
  c.drawRect(const Rect.fromLTWH(400, 235, 160, 195), paint);
  final text = TextPainter(
    text: const TextSpan(
      text: 'CORNER MARKET',
      style: TextStyle(
        color: Colors.white,
        fontSize: 38,
        fontWeight: FontWeight.bold,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  text.paint(c, const Offset(140, 90));
  final image = await recorder.endRecording().toImage(640, 480);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  final file = File(p.join(root.path, 'fixture.png'));
  await file.writeAsBytes(data!.buffer.asUint8List(), flush: true);
  image.dispose();
  return file;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('offline save, reopen storage, and successful retry', (
    tester,
  ) async {
    final support = await getApplicationSupportDirectory();
    final root = await Directory(p.join(support.path, 'integration_demo'))
        .create(recursive: true);
    final fixture = await storefront(root);
    final dbPath = p.join(
      root.path,
      'objectbox_${DateTime.now().microsecondsSinceEpoch}',
    );
    var repository = await VisitRepository.open(dbPath);
    final endpoint = StubEndpoint()..available = false;
    final photos = PhotoStore(
      Directory(p.join(root.path, 'photos')),
      picker: FixturePicker(fixture.path),
    );
    Widget app() => ProviderScope(
      overrides: [
        repositoryProvider.overrideWithValue(repository),
        photosProvider.overrideWithValue(photos),
        endpointProvider.overrideWithValue(endpoint),
      ],
      child: const VisitApp(),
    );
    Future<void> pause() async {
      await tester.pumpAndSettle();
      await Future<void>.delayed(const Duration(seconds: 2));
      await tester.pump();
    }

    await tester.pumpWidget(app());
    await pause();
    debugPrint('DEMO_RECORDING_READY');
    await Future<void>.delayed(const Duration(seconds: 6));
    await tester.tap(find.byKey(const Key('logVisit')));
    await pause();
    await tester.enterText(find.byKey(const Key('shopName')), 'Corner Market');
    await tester.tap(find.byKey(const Key('outcome')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Order taken').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('gallery')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('gallery')));
    await pause();
    await tester.enterText(
      find.byKey(const Key('note')),
      'Restocked essentials. Follow up on Friday.',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.scrollUntilVisible(
      find.byKey(const Key('saveVisit')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await pause();
    await tester.tap(find.byKey(const Key('saveVisit')));
    await pause();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Corner Market'), findsOneWidget);
    expect((await repository.all()).single.synced, false);
    final photoName = (await repository.all()).single.photoName;
    expect(await photos.file(photoName).exists(), true);
    // Dispose state and close the database: recreate the same dependencies a
    // new app process would use. The README also describes a force-stop check.
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    await repository.close();
    repository = await VisitRepository.open(dbPath);
    await tester.pumpWidget(app());
    await pause();
    expect(find.text('Corner Market'), findsOneWidget);
    expect((await repository.all()).single.photoName, photoName);
    await tester.ensureVisible(find.byKey(const Key('serviceToggle')));
    await tester.tap(find.byKey(const Key('serviceToggle')));
    expect(endpoint.available, true);
    final deadline = DateTime.now().add(const Duration(seconds: 30));
    while (!(await repository.all()).single.synced &&
        DateTime.now().isBefore(deadline)) {
      await tester.pump(const Duration(milliseconds: 200));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    expect((await repository.all()).single.synced, true);
    await tester.pumpAndSettle();
    // On smaller Android screens the status can be below the visible viewport.
    await tester.scrollUntilVisible(
      find.text('Synced'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Synced'), findsOneWidget);
    await pause();
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    await repository.close();
  });
}
