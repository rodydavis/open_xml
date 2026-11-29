import 'package:file/memory.dart';
import 'package:open_xml/src/package/package.dart';
import 'package:test/test.dart';

void main() {
  group('OoxmlPackage Exporter', () {
    test('OoxmlPackage creates a valid zip and reads parts back', () async {
      final fs = MemoryFileSystem();
      final package = await OoxmlPackage.create(fs);
      const partPath = 'word/document.xml';

      final sink = await package.createPart(partPath);
      sink.write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>');
      sink.write('<w:document><w:body>');
      for (var i = 0; i < 100; i++) {
        sink.write('<w:p><w:r><w:t>Paragraph $i</w:t></w:r></w:p>');
      }
      sink.write('</w:body></w:document>');
      await sink.flush();
      await sink.close();

      final tempOut = await fs.systemTempDirectory.createTemp('out_');
      final file = fs.file('${tempOut.path}/test.docx');
      await package.save(file);
      await package.close();

      expect(await file.exists(), isTrue);

      final reopened = await OoxmlPackage.open(file);
      expect(await reopened.hasPart('word/document.xml'), isTrue);
      expect(await reopened.hasPart('/word/document.xml'), isTrue);

      final content = await reopened.readPartAsString('word/document.xml');
      expect(content, contains('Paragraph 0'));
      expect(content, contains('Paragraph 99'));

      await reopened.close();
      await tempOut.delete(recursive: true);
    });
  });
}
