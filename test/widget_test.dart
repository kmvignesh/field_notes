import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store_visit/app_controller.dart';
import 'package:store_visit/main.dart';
import 'package:store_visit/data/photo_store.dart';

import 'dart:io';

// Storage is covered by sync_service_test. This test isolates form behavior.
class EmptyController extends AppController {
  @override
  AppState build() => const AppState(loading: false);
}

void main() {
  testWidgets('empty list opens the form and validates required fields', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appProvider.overrideWith(EmptyController.new),
          photosProvider.overrideWithValue(PhotoStore(Directory.systemTemp)),
        ],
        child: const VisitApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Your first stop starts here'), findsOneWidget);
    await tester.tap(find.byKey(const Key('logVisit')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('saveVisit')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('saveVisit')));
    await tester.pumpAndSettle();
    expect(find.text('Enter the shop name.'), findsOneWidget);
    expect(find.text('Choose an outcome.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
