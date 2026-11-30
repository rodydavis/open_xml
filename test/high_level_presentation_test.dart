import 'dart:typed_data';

import 'package:file/memory.dart';
import 'package:open_xml/open_xml.dart';
import 'package:test/test.dart';

// Valid 1x1 red PNG (68 bytes).
final _tinyPng = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x02, 0x00, 0x00, 0x00, 0x90, 0x77, 0x53,
  0xDE, 0x00, 0x00, 0x00, 0x0C, 0x49, 0x44, 0x41,
  0x54, 0x08, 0xD7, 0x63, 0xF8, 0xCF, 0xC0, 0x00,
  0x00, 0x03, 0x01, 0x01, 0x00, 0x18, 0xDD, 0x8D,
  0xB0, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E,
  0x44, 0xAE, 0x42, 0x60,
]);

void main() {
  group('Presentation High-Level API', () {
    test('create and save presentation', () async {
      final fs = MemoryFileSystem();
      final pres = await Presentation.create(fs);
      pres.addSlide()
        ..addTitle('Test Slide')
        ..addText('Test Content');

      final file = fs.file('test_output.pptx');
      if (file.existsSync()) file.deleteSync();

      await pres.save(file);

      // Cleanup
      if (file.existsSync()) file.deleteSync();
    });

    test('open and parse presentation', () async {
      final fs = MemoryFileSystem();
      final pres = await Presentation.create(fs);
      pres.addSlide()
        ..addTitle('Test Slide')
        ..addText('Test Content');

      final file = fs.file('test_parser.pptx');
      await pres.save(file);

      final parsedPres = await Presentation.open(file);
      // Need getter to access slides
      // Assuming getter exists or will be added
      expect(parsedPres.slides.length, 1);
      final slide = parsedPres.slides.first;
      final titleElem = slide.elements.whereType<SlideTextBox>().firstWhere(
        (e) => e.placeholderType == 'ctrTitle' || e.placeholderType == 'title',
      );
      expect(titleElem.runs.map((r) => r.text).join(' '), 'Test Slide');

      final textElem = slide.elements.whereType<SlideTextBox>().firstWhere(
        (e) => e.placeholderType == 'body',
      );
      expect(textElem.runs.map((r) => r.text).join(' '), 'Test Content');

      // Cleanup
      if (file.existsSync()) file.deleteSync();
    });

    test('save with validate: false produces valid archive', () async {
      final fs = MemoryFileSystem();
      final pres = await Presentation.create(fs);
      pres.addSlide()
        ..addTitle('Fast Export')
        ..addText('Skip redundant post-save validation');

      final file = fs.file('fast_export.pptx');
      await pres.save(file, validate: false);

      expect(file.existsSync(), isTrue);
      final bytes = Uint8List.fromList(await file.readAsBytes());
      final (isValid, messages) = await validateBytes(bytes);
      expect(isValid, isTrue, reason: messages.join('\n'));
    });

    test('in-memory Uint8List on ImageBackground and SlideImage without fs',
        () async {
      final fs = MemoryFileSystem();
      final pres = await Presentation.create(fs);

      final s1 = pres.addSlide();
      s1.setBackground(ImageBackground('', bytes: _tinyPng, alpha: 0.85));
      s1.addImage(
        bytes: _tinyPng,
        x: 914400,
        y: 914400,
        width: 1828800,
        height: 1828800,
      );
      expect(s1.getAllReferencedMediaPaths(), isEmpty);

      final s2 = pres.addSlide();
      s2.setBackground(ImageBackground.fromBytes(_tinyPng));
      s2.elements.add(
        SlideImage(
          bytes: _tinyPng,
          x: 0,
          y: 0,
          width: 914400,
          height: 914400,
        ),
      );
      expect(s2.getAllReferencedMediaPaths(), isEmpty);

      final file = fs.file('in_memory_media.pptx');
      await pres.save(file, validate: false);

      final bytes = Uint8List.fromList(await file.readAsBytes());
      final (isValid, messages) = await validateBytes(bytes);
      expect(isValid, isTrue, reason: messages.join('\n'));

      final mediaFiles = await pres.getMediaFiles();
      expect(mediaFiles, hasLength(1));

      final reopened = await Presentation.open(file);
      expect(reopened.slides, hasLength(2));
      expect(reopened.slides[0].elements.whereType<SlideImage>(), hasLength(1));
      expect(reopened.slides[1].elements.whereType<SlideImage>(), hasLength(1));
    });
  });
}
