import 'dart:typed_data';

import 'package:file/memory.dart';
import 'package:open_xml/open_xml.dart';
import 'package:open_xml/src/package/package.dart';
import 'package:test/test.dart';

final _png1x1 = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

void main() {
  group('PPTX Regression Test', () {
    test('Generate Presentation with all features and validate OOXML', () async {
      final fs = MemoryFileSystem();
      final pres = await Presentation.create(fs);

      // Slide 1: Title, Text, Notes, Comment, SolidBackground
      pres.addSlide()
        ..addTitle('Slide 1')
        ..addText('Content')
        ..addNote('Speaker notes for slide 1')
        ..addComment('Review this slide', author: 'Tester', initials: 'T')
        ..setBackground(SolidColorBackground(OpenXmlColor('112233')));

      // Slide 2: Transition + TextBox + GradientBackground
      final slide2 = pres.addSlide();
      slide2.setTransition(
        PushTransition(direction: TransitionSideDirection.r),
      );
      slide2.addTextBox(text: 'Floating Text', x: 100, y: 100);
      slide2.setBackground(
        LinearGradientBackground(
          angle: 45,
          stops: [
            GradientStop(OpenXmlColor('FF0000'), 0),
            GradientStop(OpenXmlColor('0000FF'), 100000),
          ],
        ),
      );

      final outputFile = fs.file('test_full.pptx');
      await pres.save(outputFile);

      final (isValid, messages) = await pres.validate();
      expect(isValid, isTrue, reason: messages.join('\n'));

      expect(outputFile.existsSync(), isTrue);
      expect(outputFile.lengthSync(), greaterThan(0));
      await pres.close();

      final pkg = await OoxmlPackage.open(outputFile);
      final layoutXml = await pkg.readPartAsString(
        'ppt/slideLayouts/slideLayout1.xml',
      );
      expect(layoutXml, contains('<p:grpSpPr'));
      expect(layoutXml, contains('<a:xfrm'));

      final masterXml = await pkg.readPartAsString(
        'ppt/slideMasters/slideMaster1.xml',
      );
      expect(masterXml, isNot(contains('wrappingTextBoxFlag')));
      expect(masterXml, contains('<p:txStyles'));

      final slide1Xml = await pkg.readPartAsString('ppt/slides/slide1.xml');
      expect(slide1Xml, contains('112233'));
      expect(slide1Xml, contains('Slide 1'));

      final slide2Xml = await pkg.readPartAsString('ppt/slides/slide2.xml');
      expect(slide2Xml, contains('<p:transition'));
      expect(slide2Xml, contains('<p:push'));
      expect(slide2Xml, contains('Floating Text'));
      expect(slide2Xml, contains('<a:gradFill'));
      await pkg.close();
    });

    test('Generate Presentation with Images and ImageBackground', () async {
      final fs = MemoryFileSystem();
      final dummyImg = fs.file('dummy.png');
      dummyImg.writeAsBytesSync(_png1x1);

      final pres = await Presentation.create(fs);
      final slide = pres.addSlide();
      slide.addImage(path: 'dummy.png');
      slide.setBackground(ImageBackground('dummy.png'));

      final outputFile = fs.file('test_images.pptx');
      await pres.save(outputFile);

      final (isValid, messages) = await pres.validate();
      expect(isValid, isTrue, reason: messages.join('\n'));
      expect(outputFile.existsSync(), isTrue);
      await pres.close();

      final pkg = await OoxmlPackage.open(outputFile);
      final slideXml = await pkg.readPartAsString('ppt/slides/slide1.xml');
      expect(slideXml, contains('<a:blipFill'));
      expect(slideXml, contains('<p:pic'));
      await pkg.close();
    });

    test(
      'validateDirectory catches malformed XML and invalid OOXML structure',
      () async {
        final fs = MemoryFileSystem();
        final dir = fs.directory('/invalid_pptx')..createSync(recursive: true);

        // Broken / unclosed XML in a slide part
        dir.childFile('ppt/slides/slide1.xml')
          ..parent.createSync(recursive: true)
          ..writeAsStringSync(
            '<?xml version="1.0" encoding="UTF-8"?><p:sld><unclosed></p:sld>',
          );

        final (isValid, messages) = await validateDirectory(dir);
        expect(isValid, isFalse);
        expect(messages.join('\n'), contains('FAILED'));
      },
    );

    test(
      'extensionless media paths produce valid [Content_Types].xml and PPTX',
      () async {
        final fs = MemoryFileSystem();
        final imgFile = fs.file('/tmp/v1.0/900')..createSync(recursive: true);
        imgFile.writeAsBytesSync(_png1x1);

        final pres = await Presentation.create(fs);
        pres.title = 'Custom Hymn Title';
        final slide = pres.addSlide(layout: 'Missing Custom Layout');
        slide.addImage(path: imgFile.path);

        final outFile = fs.file('/test_extless.pptx');
        await pres.save(outFile);

        final (isValid, messages) = await pres.validate();
        expect(isValid, isTrue, reason: messages.join('\n'));
        await pres.close();

        final pkg = await OoxmlPackage.open(outFile);
        final mediaParts = await pkg.listParts('ppt/media');
        expect(mediaParts, isNotEmpty);
        await pkg.close();
      },
    );
  });
}
