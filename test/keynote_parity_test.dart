import 'dart:io';

import 'package:file/local.dart';
import 'package:open_xml/open_xml.dart';
import 'package:open_xml/src/package/package.dart';
import 'package:test/test.dart';

void main() {
  group('Keynote Parity Tests', () {
    test('Generated PPTX is a valid ZIP archive with OPC parts', () async {
      const fs = LocalFileSystem();
      final outDir = Directory.systemTemp.createTempSync('open_xml_test');
      final file = fs.file('${outDir.path}/test.pptx');

      final pres = await Presentation.create(fs);
      pres.addSlide().addTitle('Deflate Test');
      await pres.save(file);
      await pres.close();

      final pkg = await OoxmlPackage.open(file);
      final parts = await pkg.listParts();
      expect(parts, isNotEmpty);
      expect(parts, contains('ppt/presentation.xml'));
      expect(parts, contains('ppt/slides/slide1.xml'));
      await pkg.close();

      outDir.deleteSync(recursive: true);
    });

    test('Generated PPTX passes strict coffee OOXML validation', () async {
      const fs = LocalFileSystem();
      final outDir = Directory.systemTemp.createTempSync('open_xml_test');
      final file = fs.file('${outDir.path}/test.pptx');

      final pres = await Presentation.create(fs);
      pres.addSlide().addTitle('Validated Slide');
      await pres.save(file);

      final (isValid, messages) = await pres.validate();
      expect(isValid, isTrue, reason: messages.join('\n'));
      await pres.close();

      outDir.deleteSync(recursive: true);
    });

    test('slideMaster1.xml contains required master elements', () async {
      const fs = LocalFileSystem();
      final outDir = Directory.systemTemp.createTempSync('open_xml_test');
      final file = fs.file('${outDir.path}/test.pptx');

      final pres = await Presentation.create(fs);
      pres.addSlide();
      await pres.save(file);
      await pres.close();

      final pkg = await OoxmlPackage.open(file);
      final content = await pkg.readPartAsString(
        'ppt/slideMasters/slideMaster1.xml',
      );
      expect(content, contains('<p:sldMaster'));
      expect(content, contains('<p:cSld'));
      expect(content, contains('<p:txStyles'));
      expect(content, contains('<p:clrMap'));
      await pkg.close();

      outDir.deleteSync(recursive: true);
    });

    test('slide text runs contain title text in a:r / a:t', () async {
      const fs = LocalFileSystem();
      final outDir = Directory.systemTemp.createTempSync('open_xml_test');
      final file = fs.file('${outDir.path}/test.pptx');

      final pres = await Presentation.create(fs);
      pres.addSlide().addTitle('My Keynote Title');
      await pres.save(file);
      await pres.close();

      final pkg = await OoxmlPackage.open(file);
      final content = await pkg.readPartAsString('ppt/slides/slide1.xml');
      expect(content, contains('<a:r>'));
      expect(content, contains('My Keynote Title'));
      await pkg.close();

      outDir.deleteSync(recursive: true);
    });
  });
}
