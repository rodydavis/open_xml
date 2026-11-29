import 'dart:typed_data';

import 'package:file/memory.dart';
import 'package:open_xml/open_xml.dart';
import 'package:open_xml/src/package/package.dart';
import 'package:test/test.dart';

final _png1x1 = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x02, 0x00, 0x00, 0x00, 0x90, 0x77, 0x53, 0xDE, 0x00, 0x00, 0x00,
  0x0C, 0x49, 0x44, 0x41, 0x54, 0x08, 0xD7, 0x63, 0xF8, 0xCF, 0xC0, 0x00,
  0x00, 0x03, 0x01, 0x01, 0x00, 0x18, 0xDD, 0x8D, 0xB0, 0x00, 0x00, 0x00,
  0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

void main() {
  group('Slide', () {
    test('addTextBox adds SlideTextBox element', () {
      final slide = Slide(1);
      slide.addTextBox(
        text: 'Hello World',
        x: 0,
        y: 0,
        fontSize: 1800,
        isBold: false,
      );

      expect(slide.elements.length, 1);
      final element = slide.elements.first as SlideTextBox;
      expect(element.runs.first.text, equals('Hello World'));
      expect(element.x, equals(0));
      expect(element.y, equals(0));
      expect(element.runs.first.fontSize, equals(1800));
      expect(element.runs.first.isBold, isFalse);
    });

    test('addImage adds SlideImage element', () {
      final slide = Slide(1);
      slide.addImage(path: 'image.png', x: 50, y: 50);

      expect(slide.elements.length, 1);
      final element = slide.elements.first as SlideImage;
      expect(element.path, 'image.png');
      expect(element.x, 50);
      expect(element.y, 50);
    });

    test('setTransition sets transition property', () {
      final slide = Slide(1);
      final transition = FadeTransition();
      slide.setTransition(transition);

      expect(slide.transition, isNotNull);
      expect(slide.transition, equals(transition));
    });

    test('getAllReferencedImagePaths returns correct paths', () {
      final slide = Slide(1);
      slide.addImage(path: 'img1.png');
      slide.setBackground(ImageBackground('bg.jpg'));
      slide.addTextBox(text: 'text');

      final paths = slide.getAllReferencedMediaPaths();
      expect(paths, containsAll(['img1.png', 'bg.jpg']));
      expect(paths.length, 2);
    });

    test('getAllReferencedHyperlinks returns correct links', () {
      final slide = Slide(1);
      final box = SlideTextBox();
      box.addRun(TextRun(text: 'Google', url: 'https://google.com'));
      box.addRun(TextRun(text: 'Internal', url: '#slide2'));
      slide.elements.add(box);

      final links = slide.getAllReferencedHyperlinks();
      expect(links, containsAll(['https://google.com', '#slide2']));
      expect(links.length, 2);
    });

    test('image background with stretch mode', () {
      final slide = Slide(1);
      slide.setBackground(
        ImageBackground('image.png', mode: ImageStretchMode()),
      );
      expect(slide.background, isA<ImageBackground>());
    });

    test('image background with tile mode', () {
      final slide = Slide(1);
      slide.setBackground(
        ImageBackground(
          'image.png',
          mode: ImageTileMode(align: RectAlignment.ctr),
        ),
      );
      expect(slide.background, isA<ImageBackground>());
    });

    test('image background with manual crop generates srcRect', () async {
      final fs = MemoryFileSystem();
      fs.file('/img.png').writeAsBytesSync(_png1x1);

      final pres = await Presentation.create(fs);
      pres.addSlide().setBackground(
        ImageBackground(
          '/img.png',
          mode: ImageStretchMode(),
          crop: const ImageCrop(l: 25000, r: 25000),
        ),
      );

      final outFile = fs.file('/crop_test.pptx');
      await pres.save(outFile);
      await pres.close();

      final pkg = await OoxmlPackage.open(outFile);
      final xml = await pkg.readPartAsString('ppt/slides/slide1.xml');
      expect(xml, contains('srcRect'));
      expect(xml, contains('l="25000"'));
      expect(xml, contains('r="25000"'));
      await pkg.close();
    });

    test('addTextBox generates font typeface and color in XML', () async {
      final fs = MemoryFileSystem();
      final pres = await Presentation.create(fs);
      pres.addSlide().addTextBox(
        text: 'End of Verse 1',
        align: 'r',
        verticalAlign: 'ctr',
        fontFamily: 'Inter',
        color: 'FFFFFF',
      );

      final outFile = fs.file('/textbox_test.pptx');
      await pres.save(outFile);
      await pres.close();

      final pkg = await OoxmlPackage.open(outFile);
      final xml = await pkg.readPartAsString('ppt/slides/slide1.xml');
      expect(xml, contains('End of Verse 1'));
      expect(xml, contains('typeface="Inter"'));
      expect(xml, contains('FFFFFF'));
      await pkg.close();
    });
  });
}
