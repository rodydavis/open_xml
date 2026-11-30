import 'dart:convert';
import 'dart:io' show ZLibCodec;
import 'dart:typed_data';

import 'package:file/memory.dart';
import 'package:open_xml/open_xml.dart';
import 'package:test/test.dart';

Future<void> _unzipToFs(
  Uint8List zipBytes,
  MemoryFileSystem fs,
  String rootDir,
) async {
  final bd = ByteData.sublistView(zipBytes);
  // Locate End of Central Directory (PK\x05\x06).
  var eocd = zipBytes.length - 22;
  while (eocd >= 0 && bd.getUint32(eocd, Endian.little) != 0x06054b50) {
    eocd--;
  }
  expect(eocd, greaterThanOrEqualTo(0), reason: 'Invalid ZIP archive');
  final entryCount = bd.getUint16(eocd + 10, Endian.little);
  var pos = bd.getUint32(eocd + 16, Endian.little);

  for (var i = 0; i < entryCount; i++) {
    expect(bd.getUint32(pos, Endian.little), equals(0x02014b50));
    final method = bd.getUint16(pos + 10, Endian.little);
    final compSize = bd.getUint32(pos + 20, Endian.little);
    final nameLen = bd.getUint16(pos + 28, Endian.little);
    final extraLen = bd.getUint16(pos + 30, Endian.little);
    final commentLen = bd.getUint16(pos + 32, Endian.little);
    final localOff = bd.getUint32(pos + 42, Endian.little);
    final name = utf8.decode(zipBytes.sublist(pos + 46, pos + 46 + nameLen));
    pos += 46 + nameLen + extraLen + commentLen;

    if (name.endsWith('/')) continue;
    final lNameLen = bd.getUint16(localOff + 26, Endian.little);
    final lExtraLen = bd.getUint16(localOff + 28, Endian.little);
    final dataStart = localOff + 30 + lNameLen + lExtraLen;
    final raw = zipBytes.sublist(dataStart, dataStart + compSize);
    final decoded = method == 8 ? ZLibCodec(raw: true).decode(raw) : raw;

    final target = fs.file('$rootDir/$name');
    await target.parent.create(recursive: true);
    await target.writeAsBytes(decoded);
  }
}

void main() {
  group('OpenXML Verification', () {
    test('Can create, validate, and parse a Word Paragraph', () async {
      final fs = MemoryFileSystem();
      final doc = await WordDocument.create(fs);
      doc.addParagraph(Paragraph(styleId: 'Heading1')..addText('Hello OpenXML'));

      final file = fs.file('/verify.docx');
      await doc.save(file);
      final (isValid, messages) = await doc.validate();
      expect(isValid, isTrue, reason: messages.join('\n'));
      await doc.close();

      final reopened = await WordDocument.open(file);
      expect(reopened.paragraphs, isNotEmpty);
      expect(reopened.paragraphs.first.styleId, equals('Heading1'));
      expect(reopened.paragraphs.first.text, equals('Hello OpenXML'));
      await reopened.close();
    });

    test('Can create, validate, and parse a Spreadsheet Row', () async {
      final fs = MemoryFileSystem();
      final wb = await Workbook.create(fs);
      final sheet = wb.addSheet('Data');
      sheet.addRow()
        ..addCell('Header')
        ..addCell(42);

      final file = fs.file('/verify.xlsx');
      await wb.save(file);
      final (isValid, messages) = await wb.validate();
      expect(isValid, isTrue, reason: messages.join('\n'));
      await wb.close();

      final reopened = await Workbook.open(file);
      expect(reopened.worksheets.length, equals(1));
      expect(reopened.worksheets.first.rows.first.index, equals(1));
      expect(reopened.worksheets.first.rows.first.cells.first.value, equals('Header'));
      expect(reopened.worksheets.first.rows.first.cells[1].value, equals(42.0));
      await reopened.close();
    });

    test('validateDirectory passes on an unpacked PPTX directory', () async {
      final fs = MemoryFileSystem();
      final pres = await Presentation.create(fs);
      pres.title = 'Unpacked Deck Title';
      pres.addSlide().addTitle('Unpacked Slide');
      final pptxFile = fs.file('/unpacked_test.pptx');
      await pres.save(pptxFile);
      await pres.close();

      final unpackedDir = fs.directory('/unpacked_pptx');
      await unpackedDir.create(recursive: true);

      final bytes = Uint8List.fromList(await pptxFile.readAsBytes());
      await _unzipToFs(bytes, fs, '/unpacked_pptx');

      final coreXml =
          unpackedDir.childFile('docProps/core.xml').readAsStringSync();
      expect(coreXml, contains('<dc:title>Unpacked Deck Title</dc:title>'));

      final (isValid, messages) = await validateDirectory(unpackedDir);
      expect(isValid, isTrue, reason: messages.join('\n'));
    });
  });
}
