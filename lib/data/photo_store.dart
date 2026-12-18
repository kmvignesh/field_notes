import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;

class PhotoStore {
  PhotoStore(this.directory, {ImagePicker? picker})
    : picker = picker ?? ImagePicker();
  final Directory directory;
  final ImagePicker picker;
  XFile? recovered;

  File file(String name) => File(p.join(directory.path, name));

  Future<String> persist(XFile source, String id) async {
    await directory.create(recursive: true);
    final name = id == 'recovered'
        ? 'recovered.jpg'
        : '$id${p.extension(source.path).isEmpty ? '.jpg' : p.extension(source.path)}';
    // Camera output is temporary. Flush a permanent copy before committing the row.
    final target = file(name);
    await target.writeAsBytes(await source.readAsBytes(), flush: true);
    return name;
  }

  Future<void> recover() async {
    if (!Platform.isAndroid) return;
    final result = await picker.retrieveLostData();
    if (result.exception != null) throw result.exception!;
    if (result.files?.isNotEmpty ?? false) {
      final name = await persist(result.files!.first, 'recovered');
      recovered = XFile(file(name).path);
    } else if (await file('recovered.jpg').exists()) {
      recovered = XFile(file('recovered.jpg').path);
    }
  }
}
