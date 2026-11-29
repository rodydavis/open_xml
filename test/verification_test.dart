import 'package:file/memory.dart';
import 'package:open_xml/open_xml.dart';
import 'package:test/test.dart';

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
  });
}
