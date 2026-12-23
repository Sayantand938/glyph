import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:glyph/shared/media/media_store.dart';

void main() {
  late Directory tempDir;
  late MediaStore store;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('glyph-media-test');
    store = MediaStore(tempDir);
  });

  tearDown(() async {
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test('saveImage writes bytes and returns a valid reference', () async {
    final ref = await store.saveImage(Uint8List.fromList([1, 2, 3]), 'png');
    expect(store.isValidRef(ref), isTrue);
    expect(ref, startsWith('media/'));
    expect(ref, endsWith('.png'));
    final file = File(store.resolvePath(ref));
    expect(await file.readAsBytes(), [1, 2, 3]);
  });

  test('saveImage sanitizes the extension', () async {
    final ref = await store.saveImage(Uint8List.fromList([1]), 'JPEG');
    expect(ref, endsWith('.jpeg'));
    await expectLater(
      store.saveImage(Uint8List.fromList([1]), '***'),
      throwsArgumentError,
    );
  });

  test('rejects path traversal and malformed references', () {
    expect(store.isValidRef('../etc/passwd'), isFalse);
    expect(store.isValidRef('/abs/path.png'), isFalse);
    expect(store.isValidRef('media/../../x.png'), isFalse);
    expect(store.isValidRef('media/a b.png'), isFalse);
    expect(store.isValidRef('media/ok-name_1.png'), isTrue);
  });

  test('resolvePath throws on invalid reference', () {
    expect(() => store.resolvePath('../x.png'), throwsArgumentError);
  });

  test('cleanupOrphans deletes unreferenced files only', () async {
    final keep = await store.saveImage(Uint8List.fromList([1]), 'png');
    final orphan = await store.saveImage(Uint8List.fromList([2]), 'png');

    final deleted = await store.cleanupOrphans([keep]);

    expect(deleted, 1);
    expect(File(store.resolvePath(keep)).existsSync(), isTrue);
    expect(File(store.resolvePath(orphan)).existsSync(), isFalse);
  });

  test('cleanupOrphans on a missing directory returns 0', () async {
    final missing = MediaStore(Directory('${tempDir.path}/nope'));
    expect(await missing.cleanupOrphans([]), 0);
  });

  test('extractMediaRefs finds references in text', () {
    const text = 'before ![](media/abc-123.png) middle media/x_y.jpeg after';
    expect(extractMediaRefs(text), [
      'media/abc-123.png',
      'media/x_y.jpeg',
    ]);
  });
}
