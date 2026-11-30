import 'dart:convert';
import 'dart:typed_data';

import 'package:file/memory.dart';
import 'package:open_xml/open_xml.dart';
import 'package:open_xml/src/coffee/coffee_bridge.dart';
import 'package:test/test.dart';

/// Minimal valid 2x1 PNG (width=2, height=1) to verify intrinsic aspect ratio.
final Uint8List _png2x1 = Uint8List.fromList(const <int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x02, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x02, 0x00, 0x00, 0x00, 0x7B, 0x40, 0xE8,
  0xDD, 0x00, 0x00, 0x00, 0x0F, 0x49, 0x44, 0x41,
  0x54, 0x78, 0x9C, 0x63, 0xF8, 0xCF, 0xC0, 0xC0,
  0xF0, 0x9F, 0x01, 0x00, 0x07, 0xFF, 0x01, 0xFF,
  0x01, 0x7F, 0x89, 0xA7, 0x00, 0x00, 0x00, 0x00,
  0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

Future<void> _expectValidBytes(Uint8List bytes) async {
  final (isValid, messages) = await validateBytes(bytes);
  expect(isValid, isTrue, reason: messages.join('\n'));
}

String _readPartXml(Uint8List bytes, String partPath) {
  final pkg = CoffeePackage.openMem(bytes);
  try {
    return utf8.decode(pkg.readPart(partPath));
  } finally {
    pkg.close();
  }
}

void main() {
  group('DOCX Tier 1 & 2 fixes', () {
    test('addEmptyParagraph eliminates phantom empty runs', () async {
      final fs = MemoryFileSystem();
      final doc = await WordDocument.create(fs);
      final p = Paragraph(styleId: 'Heading1')
        ..addRun(Run(text: 'Hello ', bold: true))
        ..addRun(Run(text: 'World', italic: true));
      doc.addParagraph(p);

      final file = fs.file('/no_phantom.docx');
      await doc.save(file);
      await doc.close();

      final bytes = Uint8List.fromList(await file.readAsBytes());
      await _expectValidBytes(bytes);

      final coffeeDoc = CoffeeDocx.openMem(bytes);
      try {
        final lastIdx = coffeeDoc.paragraphCount - 1;
        expect(coffeeDoc.paragraphRunCount(lastIdx), equals(2));
        expect(coffeeDoc.paragraphRunText(lastIdx, 0), equals('Hello '));
        expect(coffeeDoc.paragraphRunText(lastIdx, 1), equals('World'));
      } finally {
        coffeeDoc.close();
      }

      final docXml = _readPartXml(bytes, '/word/document.xml');
      expect(docXml, isNot(contains('<w:t></w:t>')));
      expect(docXml, isNot(contains('<w:t/>')));
    });

    test('paragraph comments do not duplicate paragraph text and unattached comments attach to para 0', () async {
      final fs = MemoryFileSystem();
      final doc = await WordDocument.create(fs);
      final attached = doc.addComment(
        'Inline feedback',
        author: 'Alice',
        initials: 'AL',
        date: DateTime.utc(2026, 2, 1, 12, 0, 0),
      );
      final unattached = doc.addComment(
        'Document-level note',
        author: 'Bob',
        initials: 'BO',
      );
      expect(unattached.author, equals('Bob'));

      final p = Paragraph()
        ..addText('UniqueAnchorPhrase')
        ..addComment(attached);
      doc.addParagraph(p);

      final file = fs.file('/comments.docx');
      await doc.save(file);
      await doc.close();

      final bytes = Uint8List.fromList(await file.readAsBytes());
      await _expectValidBytes(bytes);

      final docXml = _readPartXml(bytes, '/word/document.xml');
      final occurrences =
          RegExp('UniqueAnchorPhrase').allMatches(docXml).length;
      expect(occurrences, equals(1));

      final reopened = await WordDocument.open(file);
      expect(reopened.comments.length, equals(2));
      expect(
        reopened.comments.map((c) => c.text),
        containsAll(<String>['Inline feedback', 'Document-level note']),
      );
      await reopened.close();
    });

    test('Run.color normalization, fontSize guards, and ParagraphImage 0 aspect ratio', () async {
      final fs = MemoryFileSystem();
      final imgFile = fs.file('/img_2x1.png');
      await imgFile.writeAsBytes(_png2x1);

      final doc = await WordDocument.create(fs);
      final p = Paragraph()
        ..addRun(Run(text: 'c1', color: ' #F00 ', fontSize: 12))
        ..addRun(Run(text: 'c2', color: '0f0', fontSize: -5))
        ..addRun(Run(text: 'c3', color: '#FFFF0000', fontSize: double.nan))
        ..addRun(Run(text: 'c4', color: 'FF0000FF', fontSize: double.infinity))
        ..addRun(Run(text: 'c5', color: ' AUTO ', fontSize: double.negativeInfinity))
        ..addRun(Run(text: 'c6', color: '#1f4e79', fontSize: 0))
        ..addImage('/img_2x1.png', width: 0, height: 0);
      doc.addParagraph(p);

      final file = fs.file('/runs_and_image.docx');
      await doc.save(file);
      await doc.close();

      final bytes = Uint8List.fromList(await file.readAsBytes());
      await _expectValidBytes(bytes);

      final docXml = _readPartXml(bytes, '/word/document.xml');
      expect(docXml, contains('w:val="FF0000"'));
      expect(docXml, contains('w:val="00FF00"'));
      expect(docXml, contains('w:val="0000FF"'));
      expect(docXml, contains('w:val="auto"'));
      expect(docXml, contains('w:val="1F4E79"'));
      expect(docXml, isNot(contains('w:val="#')));
      expect(docXml, isNot(contains('w:val="-')));

      // Verify 2x1 image preserved 2:1 aspect ratio when width=0, height=0.
      final extentMatch =
          RegExp(r'<wp:extent cx="(\d+)" cy="(\d+)"').firstMatch(docXml);
      expect(extentMatch, isNotNull);
      final cx = int.parse(extentMatch!.group(1)!);
      final cy = int.parse(extentMatch.group(2)!);
      expect(cx, greaterThan(0));
      expect(cy, greaterThan(0));
      expect(cx, equals(cy * 2));
    });

    test('post-save mutations are reflected on subsequent save and validate, while mergeRuns still works', () async {
      final fs = MemoryFileSystem();
      final doc = await WordDocument.create(fs);
      final p1 = Paragraph(styleId: 'Normal')
        ..addRun(Run(text: 'Hello '))
        ..addRun(Run(text: 'World'));
      doc.addParagraph(p1);

      // Verify mergeRuns before save works and persists when no post-merge mutation occurs.
      final (mergedCount, _) = await doc.mergeRuns();
      expect(mergedCount, greaterThanOrEqualTo(1));

      final file1 = fs.file('/v1.docx');
      await doc.save(file1);
      final bytes1 = Uint8List.fromList(await file1.readAsBytes());
      await _expectValidBytes(bytes1);

      final coffee1 = CoffeeDocx.openMem(bytes1);
      try {
        expect(coffee1.paragraphRunCount(coffee1.paragraphCount - 1), equals(1));
      } finally {
        coffee1.close();
      }

      // Now mutate existing paragraph after save().
      p1.styleId = 'Heading1';
      (p1.elements.first as Run).text = 'Updated ';
      p1.addText('!');
      doc.addParagraph(Paragraph()..addText('Second para'));

      final (validAfterEdit, msgs) = await doc.validate();
      expect(validAfterEdit, isTrue, reason: msgs.join('\n'));

      final file2 = fs.file('/v2.docx');
      await doc.save(file2);
      await doc.close();

      final bytes2 = Uint8List.fromList(await file2.readAsBytes());
      await _expectValidBytes(bytes2);

      final reopened = await WordDocument.open(file2);
      expect(reopened.paragraphs.length, equals(2));
      expect(reopened.paragraphs[0].styleId, equals('Heading1'));
      expect(reopened.paragraphs[0].text, equals('Updated World!'));
      expect(reopened.paragraphs[1].text, equals('Second para'));
      await reopened.close();
    });
  });

  group('XLSX Tier 1 & 2 fixes', () {
    test('internal hyperlinks emit OOXML location without external rel and open() hydrates all hyperlinks', () async {
      final fs = MemoryFileSystem();
      final wb = await Workbook.create(fs);
      final s1 = wb.addSheet('Summary');
      wb.addSheet('Details');
      s1.addRow()
        ..addCell('External')
        ..addCell('Internal');
      s1.addHyperlink('A1', url: 'https://example.org', location: 'Visit');
      s1.addHyperlink('B1', location: 'Details!A1');

      final file = fs.file('/links.xlsx');
      await wb.save(file);
      await wb.close();

      final bytes = Uint8List.fromList(await file.readAsBytes());
      await _expectValidBytes(bytes);

      final sheetXml = _readPartXml(bytes, '/xl/worksheets/sheet1.xml');
      expect(sheetXml, contains('location="Details!A1"'));

      final reopened = await Workbook.open(file);
      final rs1 = reopened.worksheets.first;
      expect(rs1.hyperlinks.length, equals(2));
      expect(rs1.hyperlinks[0].cellRef, equals('A1'));
      expect(rs1.hyperlinks[0].url, equals('https://example.org'));
      expect(rs1.hyperlinks[1].cellRef, equals('B1'));
      expect(rs1.hyperlinks[1].url, isNull);
      expect(rs1.hyperlinks[1].location, equals('Details!A1'));
      await reopened.close();
    });

    test('open() hydrates comments outside usedRange and on empty sheets', () async {
      final fs = MemoryFileSystem();
      final wb = await Workbook.create(fs);
      final s1 = wb.addSheet('SparseComments');
      s1.addRow().addCell('A1');
      s1.addComment(40, 10, 'Far outside usedRange', author: 'Auditor');

      final s2 = wb.addSheet('EmptySheetWithComment');
      s2.addComment(5, 3, 'Comment on empty sheet', author: 'Reviewer');

      final file = fs.file('/comments.xlsx');
      await wb.save(file);
      await wb.close();

      final bytes = Uint8List.fromList(await file.readAsBytes());
      await _expectValidBytes(bytes);

      final reopened = await Workbook.open(file);
      expect(reopened.worksheets[0].comments.length, equals(1));
      expect(reopened.worksheets[0].comments.first.row, equals(40));
      expect(reopened.worksheets[0].comments.first.col, equals(10));
      expect(
        reopened.worksheets[0].comments.first.comment.text,
        equals('Far outside usedRange'),
      );

      expect(reopened.worksheets[1].rows, isEmpty);
      expect(reopened.worksheets[1].comments.length, equals(1));
      expect(reopened.worksheets[1].comments.first.row, equals(5));
      expect(reopened.worksheets[1].comments.first.col, equals(3));
      expect(
        reopened.worksheets[1].comments.first.comment.text,
        equals('Comment on empty sheet'),
      );
      await reopened.close();
    });

    test('blank cells hydrate as null, null cells are skipped on save, and addRow avoids sparse collisions', () async {
      final fs = MemoryFileSystem();
      final wb = await Workbook.create(fs);
      final s1 = wb.addSheet('Sparse');
      final sparseRow = Row(10)
        ..addCell(null)
        ..addCell(null)
        ..addCell('C10');
      s1.rows.add(sparseRow);

      final file1 = fs.file('/sparse1.xlsx');
      await wb.save(file1);
      await wb.close();

      final bytes1 = Uint8List.fromList(await file1.readAsBytes());
      await _expectValidBytes(bytes1);

      // Verify A10 and B10 are truly blank (cellType == 0) in coffee.
      final raw1 = CoffeeXlsx.openMem(bytes1);
      try {
        expect(raw1.cellType(0, 9, 0), equals(0));
        expect(raw1.cellType(0, 9, 1), equals(0));
        expect(raw1.cellType(0, 9, 2), equals(2));
      } finally {
        raw1.close();
      }

      // Open, inspect nulls, append via addRow(), and re-save.
      final reopened = await Workbook.open(file1);
      final rs = reopened.worksheets.first;
      expect(rs.rows.length, equals(1));
      expect(rs.rows.first.index, equals(10));
      expect(rs.rows.first.cells[0].value, isNull);
      expect(rs.rows.first.cells[1].value, isNull);
      expect(rs.rows.first.cells[2].value, equals('C10'));

      final appended = rs.addRow();
      expect(appended.index, equals(11));
      appended.addCell('A11');

      final file2 = fs.file('/sparse2.xlsx');
      await reopened.save(file2);
      await reopened.close();

      final bytes2 = Uint8List.fromList(await file2.readAsBytes());
      await _expectValidBytes(bytes2);

      // Confirm blank cells in row 10 stayed blank after round-trip save.
      final raw2 = CoffeeXlsx.openMem(bytes2);
      try {
        expect(raw2.cellType(0, 9, 0), equals(0));
        expect(raw2.cellType(0, 9, 1), equals(0));
        expect(raw2.getString(0, 9, 2), equals('C10'));
        expect(raw2.getString(0, 10, 0), equals('A11'));
      } finally {
        raw2.close();
      }
    });

    test('DateTime cells convert to/from Excel serial date (1899-12-30 UTC epoch)', () async {
      final fs = MemoryFileSystem();
      final wb = await Workbook.create(fs);
      final sheet = wb.addSheet('Dates');
      final targetDate = DateTime.utc(2026, 1, 15, 12, 0, 0);
      sheet.addRow().addCell(targetDate);

      final file = fs.file('/dates.xlsx');
      await wb.save(file);
      await wb.close();

      final bytes = Uint8List.fromList(await file.readAsBytes());
      await _expectValidBytes(bytes);

      // Verify saved serial number matches 1899-12-30 UTC epoch (46037.5).
      final raw = CoffeeXlsx.openMem(bytes);
      try {
        expect(raw.getNumber(0, 0, 0), closeTo(46037.5, 1e-6));
      } finally {
        raw.close();
      }

      // Patch style on A1 to built-in date format numFmtId=14 so coffee parses cellType == 6 (DATETIME).
      final pkg = CoffeePackage.openMem(bytes);
      final stylesXml = utf8.decode(pkg.readPart('/xl/styles.xml'));
      final patchedStyles = stylesXml.replaceFirst(
        '</cellXfs>',
        '<xf numFmtId="14" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/></cellXfs>',
      ).replaceFirst(
        RegExp(r'<cellXfs count="(\d+)">'),
        '<cellXfs count="2">',
      );
      pkg.putPart(
        '/xl/styles.xml',
        'application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml',
        Uint8List.fromList(utf8.encode(patchedStyles)),
      );
      final sheetXml = utf8.decode(pkg.readPart('/xl/worksheets/sheet1.xml'));
      final patchedSheet = sheetXml.replaceFirst(
        '<c r="A1">',
        '<c r="A1" s="1">',
      );
      pkg.putPart(
        '/xl/worksheets/sheet1.xml',
        'application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml',
        Uint8List.fromList(utf8.encode(patchedSheet)),
      );
      final dateBytes = pkg.saveMem();
      pkg.close();
      await _expectValidBytes(dateBytes);

      final dateFile = fs.file('/dates_styled.xlsx');
      await dateFile.writeAsBytes(dateBytes);
      final reopened = await Workbook.open(dateFile);
      final val = reopened.worksheets.first.rows.first.cells.first.value;
      expect(val, isA<DateTime>());
      expect(val, equals(targetDate));
      await reopened.close();
    });

    test('boolean formula results hydrate as bool via getCellCachedType', () async {
      final fs = MemoryFileSystem();
      final wb = await Workbook.create(fs);
      final sheet = wb.addSheet('Formulas');
      sheet.addRow()
        ..addCell(null, formula: '1>0')
        ..addCell(null, formula: '1=2')
        ..addCell(null, formula: 'SUM(10, 20)')
        ..addCell(null, formula: '"ok"');

      final file = fs.file('/bool_formulas.xlsx');
      await wb.save(file);
      await wb.close();

      final bytes = Uint8List.fromList(await file.readAsBytes());
      await _expectValidBytes(bytes);

      final reopened = await Workbook.open(file);
      final cells = reopened.worksheets.first.rows.first.cells;
      expect(cells[0].value, isA<bool>());
      expect(cells[0].value, isTrue);
      expect(cells[1].value, isA<bool>());
      expect(cells[1].value, isFalse);
      expect(cells[2].value, equals(30.0));
      expect(cells[3].value, equals('ok'));
      await reopened.close();
    });
  });
}
