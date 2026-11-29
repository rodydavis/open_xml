import 'package:file/memory.dart';
import 'package:open_xml/open_xml.dart';
import 'package:test/test.dart';

void main() {
  group('WordDocument Builder', () {
    test('Can build a Word Paragraph with Run and Text and round-trip', () async {
      final fs = MemoryFileSystem();
      final doc = await WordDocument.create(fs);
      final p = Paragraph(styleId: 'Heading1')
        ..addRun(Run(text: 'Hello World', bold: true, fontSize: 14));
      doc.addParagraph(p);

      final outFile = fs.file('/builder_test.docx');
      await doc.save(outFile);
      final (isValid, messages) = await doc.validate();
      expect(isValid, isTrue, reason: messages.join('\n'));
      await doc.close();

      final reopened = await WordDocument.open(outFile);
      expect(reopened.text, contains('Hello World'));
      expect(reopened.paragraphs.first.styleId, equals('Heading1'));
      await reopened.close();
    });
  });
}
