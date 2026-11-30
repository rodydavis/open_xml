import 'dart:convert';
import 'dart:io' as io;
import 'dart:typed_data';

import 'package:file/local.dart';
import 'package:file/memory.dart';
import 'package:open_xml/open_xml.dart';
import 'package:open_xml/src/coffee/coffee_bridge.dart';
import 'package:open_xml/src/package/package.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../bin/pack.dart' as pack_cli;
import '../bin/unpack.dart' as unpack_cli;

void main() {
  group('bin/unpack.dart -> bin/pack.dart -> validateBytes round-trip', () {
    late io.Directory tempDir;

    setUp(() {
      tempDir = io.Directory.systemTemp.createTempSync('open_xml_tier12_');
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('round-trips a real .docx preserving [Content_Types].xml and *.rels', () async {
      const fs = LocalFileSystem();
      final srcPath = p.join(tempDir.path, 'sample.docx');
      final unpackedDir = p.join(tempDir.path, 'unpacked_docx');
      final repackedPath = p.join(tempDir.path, 'repacked.docx');

      final doc = await WordDocument.create(fs);
      doc.addParagraph(Paragraph()..addRun(Run(text: 'Hello unpack round-trip')));
      await doc.save(fs.file(srcPath));
      await doc.close();

      final (_, unpackMsg) = await unpack_cli.unpack(srcPath, unpackedDir);
      expect(unpackMsg, startsWith('Unpacked '));

      expect(
        io.File(p.join(unpackedDir, '[Content_Types].xml')).existsSync(),
        isTrue,
        reason: '[Content_Types].xml must be extracted',
      );
      expect(
        io.File(p.join(unpackedDir, '_rels', '.rels')).existsSync(),
        isTrue,
        reason: '_rels/.rels must be extracted',
      );
      expect(
        io.File(p.join(unpackedDir, 'word', 'document.xml')).existsSync(),
        isTrue,
      );

      final (_, packMsg) = await pack_cli.pack(unpackedDir, repackedPath);
      expect(packMsg, startsWith('Successfully packed'));

      final repackedBytes = Uint8List.fromList(
        io.File(repackedPath).readAsBytesSync(),
      );
      final (isValid, messages) = await validateBytes(repackedBytes);
      expect(isValid, isTrue, reason: messages.join('\n'));
    });

    test('round-trips a real .pptx preserving [Content_Types].xml and *.rels', () async {
      const fs = LocalFileSystem();
      final srcPath = p.join(tempDir.path, 'sample.pptx');
      final unpackedDir = p.join(tempDir.path, 'unpacked_pptx');
      final repackedPath = p.join(tempDir.path, 'repacked.pptx');

      final pres = await Presentation.create(fs);
      final slide = pres.addSlide();
      slide.addTitle('Tier 1/2 Unpack Test');
      slide.addText('Verifying raw ZIP extraction and repack.');
      await pres.save(fs.file(srcPath));
      await pres.close();

      final (_, unpackMsg) = await unpack_cli.unpack(srcPath, unpackedDir);
      expect(unpackMsg, startsWith('Unpacked '));

      expect(
        io.File(p.join(unpackedDir, '[Content_Types].xml')).existsSync(),
        isTrue,
        reason: '[Content_Types].xml must be extracted',
      );
      expect(
        io.File(p.join(unpackedDir, '_rels', '.rels')).existsSync(),
        isTrue,
        reason: '_rels/.rels must be extracted',
      );
      expect(
        io.File(
          p.join(unpackedDir, 'ppt', '_rels', 'presentation.xml.rels'),
        ).existsSync(),
        isTrue,
        reason: 'ppt/_rels/presentation.xml.rels must be extracted',
      );

      final (_, packMsg) = await pack_cli.pack(unpackedDir, repackedPath);
      expect(packMsg, startsWith('Successfully packed'));

      final repackedBytes = Uint8List.fromList(
        io.File(repackedPath).readAsBytesSync(),
      );
      final (isValid, messages) = await validateBytes(repackedBytes);
      expect(isValid, isTrue, reason: messages.join('\n'));
    });

    test('rejects ZIP entries with .. path traversal', () async {
      await ensureCoffeeInitialized();
      final evilZipPath = p.join(tempDir.path, 'traversal.docx');
      final outDir = p.join(tempDir.path, 'safe_out');

      // Build a valid ZIP with same-length placeholder, then patch header names
      // to '../escaped.txt' to simulate an externally crafted malicious archive.
      final zip = CoffeeZipBuilder();
      late Uint8List zipBytes;
      try {
        zip.addEntry(
          'xx/escaped.txt',
          Uint8List.fromList(utf8.encode('pwned')),
        );
        zipBytes = Uint8List.fromList(zip.finish());
      } finally {
        zip.close();
      }

      final needle = utf8.encode('xx/escaped.txt');
      final replacement = utf8.encode('../escaped.txt');
      var patched = 0;
      for (var i = 0; i <= zipBytes.length - needle.length; i++) {
        var match = true;
        for (var j = 0; j < needle.length; j++) {
          if (zipBytes[i + j] != needle[j]) {
            match = false;
            break;
          }
        }
        if (match) {
          zipBytes.setRange(i, i + replacement.length, replacement);
          patched++;
        }
      }
      expect(patched, greaterThanOrEqualTo(2));
      io.File(evilZipPath).writeAsBytesSync(zipBytes);

      final (_, msg) = await unpack_cli.unpack(
        evilZipPath,
        outDir,
        mergeRunsOpt: false,
        simplifyRedlinesOpt: false,
      );
      expect(msg, startsWith('Error unpacking:'));
      expect(io.File(p.join(tempDir.path, 'escaped.txt')).existsSync(), isFalse);
    });
  });

  group('OoxmlPackage & _PartBufferSink', () {
    test('inferPartContentType maps .webp to image/webp', () {
      expect(inferPartContentType('word/media/pic.webp'), 'image/webp');
      expect(inferPartContentType('/ppt/media/HERO.WEBP'), 'image/webp');
    });

    test('addError before close() does not commit partial bytes', () async {
      final pkg = await OoxmlPackage.create(MemoryFileSystem());
      try {
        final sink = await pkg.createPart('custom/partial.txt');
        sink.write('partial data');
        sink.addError(StateError('stream aborted'));

        await expectLater(sink.close(), throwsA(isA<StateError>()));
        await expectLater(sink.done, throwsA(isA<StateError>()));
        expect(await pkg.hasPart('custom/partial.txt'), isFalse);
      } finally {
        await pkg.close();
      }
    });

    test('close() completes done with error when _onClose throws (never hangs)', () async {
      final pkg = await OoxmlPackage.create(MemoryFileSystem());
      final sink = await pkg.createPart('custom/after_close.txt');
      sink.write('hello');
      // Closing the underlying package causes _pkg.putPart inside _onClose to throw.
      await pkg.close();

      await expectLater(
        sink.close().timeout(const Duration(seconds: 2)),
        throwsA(isA<CoffeeException>()),
      );
      await expectLater(
        sink.done.timeout(const Duration(seconds: 2)),
        throwsA(isA<CoffeeException>()),
      );
    });
  });
}
