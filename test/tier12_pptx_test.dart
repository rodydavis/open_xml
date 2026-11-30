import 'dart:convert';
import 'dart:typed_data';

import 'package:file/memory.dart';
import 'package:open_xml/open_xml.dart';
import 'package:open_xml/src/coffee/coffee_bridge.dart';
import 'package:open_xml/src/package/package.dart';
import 'package:test/test.dart';

void main() {
  group('Stage B / Wave 2 — PPTX Tier 1 & 2 fixes', () {
    test('all 17 SlideTransition subclasses emit real OOXML tags and validate',
        () async {
      final cases = <(String, SlideTransition, String)>[
        (
          'PushTransition',
          PushTransition(direction: TransitionSideDirection.r),
          '<p:push dir="r"/>',
        ),
        (
          'WipeTransition',
          WipeTransition(direction: TransitionSideDirection.d),
          '<p:wipe dir="d"/>',
        ),
        (
          'CoverTransition (default)',
          CoverTransition(),
          '<p:cover',
        ),
        (
          'CoverTransition (corner)',
          CoverTransition(direction: TransitionCornerDirection.rd),
          '<p:cover dir="rd"/>',
        ),
        (
          'PullTransition (default)',
          PullTransition(),
          '<p:pull',
        ),
        (
          'PullTransition (corner)',
          PullTransition(direction: TransitionCornerDirection.lu),
          '<p:pull dir="lu"/>',
        ),
        (
          'SplitTransition',
          SplitTransition(
            orientation: TransitionDirection.horz,
            direction: TransitionInOutDirection.in_,
          ),
          '<p:split',
        ),
        (
          'BlindsTransition (vert)',
          BlindsTransition(orientation: TransitionDirection.vert),
          '<p:blinds dir="vert"/>',
        ),
        (
          'BlindsTransition (horz)',
          BlindsTransition(orientation: TransitionDirection.horz),
          '<p:blinds dir="horz"/>',
        ),
        (
          'CheckerTransition (vert)',
          CheckerTransition(orientation: TransitionDirection.vert),
          '<p:checker dir="vert"/>',
        ),
        (
          'CheckerTransition (horz)',
          CheckerTransition(orientation: TransitionDirection.horz),
          '<p:checker dir="horz"/>',
        ),
        (
          'ZoomTransition',
          ZoomTransition(direction: TransitionInOutDirection.in_),
          '<p:zoom dir="in"/>',
        ),
        (
          'FadeTransition',
          FadeTransition(throughBlack: true),
          '<p:fade',
        ),
        (
          'CutTransition',
          CutTransition(throughBlack: true),
          '<p:cut',
        ),
        (
          'CircleTransition',
          CircleTransition(),
          '<p:circle/>',
        ),
        (
          'DissolveTransition',
          DissolveTransition(),
          '<p:dissolve/>',
        ),
        (
          'NewsflashTransition',
          NewsflashTransition(),
          '<p:newsflash/>',
        ),
        (
          'PlusTransition',
          PlusTransition(),
          '<p:plus/>',
        ),
        (
          'RandomTransition',
          RandomTransition(),
          '<p:random/>',
        ),
        (
          'WedgeTransition',
          WedgeTransition(),
          '<p:wedge/>',
        ),
        (
          'DiamondTransition',
          DiamondTransition(),
          '<p:diamond/>',
        ),
      ];

      for (final (label, transition, expectedXml) in cases) {
        final fs = MemoryFileSystem();
        final pres = await Presentation.create(fs);
        pres.addSlide()
          ..addTextBox(text: label)
          ..setTransition(transition);

        final out = fs.file('/t.pptx');
        await pres.save(out);
        final bytes = Uint8List.fromList(await out.readAsBytes());
        await pres.close();

        final (isValid, messages) = await validateBytes(bytes);
        expect(
          isValid,
          isTrue,
          reason: '$label failed validation: ${messages.join('\n')}',
        );

        final pkg = await OoxmlPackage.open(out);
        final xml = await pkg.readPartAsString('ppt/slides/slide1.xml');
        await pkg.close();

        expect(
          xml,
          contains(expectedXml),
          reason: '$label did not emit expected XML ($expectedXml): $xml',
        );
      }
    });

    test('SlideTextBox align and verticalAlign emit algn and anchor', () async {
      final fs = MemoryFileSystem();
      final pres = await Presentation.create(fs);
      final slide = pres.addSlide();
      slide.addTextBox(
        text: 'Centered Both',
        x: 500000,
        y: 500000,
        width: 4000000,
        height: 1000000,
        align: 'ctr',
        verticalAlign: 'ctr',
      );
      slide.addTextBox(
        text: 'Right Bottom',
        x: 500000,
        y: 2000000,
        width: 4000000,
        height: 1000000,
        align: 'r',
        verticalAlign: 'b',
      );

      final out = fs.file('/align.pptx');
      await pres.save(out);
      final bytes = Uint8List.fromList(await out.readAsBytes());
      await pres.close();

      final (isValid, messages) = await validateBytes(bytes);
      expect(isValid, isTrue, reason: messages.join('\n'));

      final pkg = await OoxmlPackage.open(out);
      final xml = await pkg.readPartAsString('ppt/slides/slide1.xml');
      await pkg.close();

      expect(xml, contains('algn="ctr"'));
      expect(xml, contains('anchor="ctr"'));
      expect(xml, contains('algn="r"'));
      expect(xml, contains('anchor="b"'));
    });

    test('SlideShape is emitted cleanly instead of dropped', () async {
      final fs = MemoryFileSystem();
      final pres = await Presentation.create(fs);
      final slide = pres.addSlide();
      slide.elements.add(
        SlideShape(x: 123456, y: 234567, width: 345678, height: 456789),
      );

      final out = fs.file('/shape.pptx');
      await pres.save(out);
      final bytes = Uint8List.fromList(await out.readAsBytes());
      await pres.close();

      final (isValid, messages) = await validateBytes(bytes);
      expect(isValid, isTrue, reason: messages.join('\n'));

      final deck = CoffeePptx.openMem(bytes);
      try {
        expect(deck.shapeCount(0), equals(1));
        final bounds = deck.shapeBounds(0, 0);
        expect(bounds.xEmu, equals(123456));
        expect(bounds.yEmu, equals(234567));
        expect(bounds.cxEmu, equals(345678));
        expect(bounds.cyEmu, equals(456789));
      } finally {
        deck.close();
      }
    });

    test('Presentation.validate() rebuilds bytes after post-save mutations',
        () async {
      final fs = MemoryFileSystem();
      final pres = await Presentation.create(fs);
      final slide = pres.addSlide();
      slide.addTextBox(text: 'Valid initial state');

      final out = fs.file('/validate_post_save.pptx');
      await pres.save(out);

      final (initialValid, initialMsgs) = await pres.validate();
      expect(initialValid, isTrue, reason: initialMsgs.join('\n'));

      // Mutate after save() with an invalid alignment value; if validate()
      // returned stale _packageBytes it would silently return (true, []).
      slide.addTextBox(text: 'Mutated after save', align: 'invalid_align');
      await expectLater(pres.validate(), throwsA(isA<CoffeeException>()));

      await pres.close();
    });

    test('Presentation.title round-trips through save and open', () async {
      final fs = MemoryFileSystem();
      final pres = await Presentation.create(fs);
      pres.title = 'Q4 Engineering Review';
      pres.addSlide().addTextBox(text: 'Overview');

      final out = fs.file('/title_roundtrip.pptx');
      await pres.save(out);
      await pres.close();

      final reopened = await Presentation.open(out);
      expect(reopened.title, equals('Q4 Engineering Review'));
      await reopened.close();
    });

    test('_extractPlaceholderTypes does not cross </p:sp> boundaries',
        () async {
      final fs = MemoryFileSystem();
      final pres = await Presentation.create(fs);
      final slide = pres.addSlide();
      slide.addTextBox(
        text: 'Plain shape without placeholder',
        x: 100000,
        y: 100000,
        width: 2000000,
        height: 500000,
      );
      slide.addTextBox(
        text: 'Body placeholder shape',
        x: 100000,
        y: 800000,
        width: 2000000,
        height: 500000,
      );

      final out = fs.file('/ph_boundary.pptx');
      await pres.save(out);
      await pres.close();

      // Inject <p:ph type="body"/> ONLY into the second <p:sp> block.
      final origBytes = Uint8List.fromList(await out.readAsBytes());
      final pkg = CoffeePackage.openMem(origBytes);
      late Uint8List patchedBytes;
      try {
        final xml = utf8.decode(pkg.readPart('/ppt/slides/slide1.xml'));
        final firstSp = xml.indexOf('<p:sp>');
        expect(firstSp, greaterThan(0));
        final secondSp = xml.indexOf('<p:sp>', firstSp + 1);
        expect(secondSp, greaterThan(firstSp));
        final secondNvPr = xml.indexOf('<p:nvPr/>', secondSp);
        expect(secondNvPr, greaterThan(secondSp));
        final patchedXml = xml.replaceRange(
          secondNvPr,
          secondNvPr + '<p:nvPr/>'.length,
          '<p:nvPr><p:ph type="body"/></p:nvPr>',
        );
        pkg.putPart(
          '/ppt/slides/slide1.xml',
          'application/vnd.openxmlformats-officedocument.presentationml.slide+xml',
          Uint8List.fromList(utf8.encode(patchedXml)),
        );
        patchedBytes = pkg.saveMem();
      } finally {
        pkg.close();
      }

      final patchedFile = fs.file('/ph_boundary_patched.pptx');
      await patchedFile.writeAsBytes(patchedBytes);

      final reopened = await Presentation.open(patchedFile);
      final textBoxes =
          reopened.slides.first.elements.whereType<SlideTextBox>().toList();
      expect(textBoxes, hasLength(2));
      expect(textBoxes[0].placeholderType, isNull);
      expect(textBoxes[1].placeholderType, equals('body'));
      await reopened.close();
    });

    test('fontSize heuristic preserves 200pt banner and 1800/2400 hundredths-pt',
        () async {
      final fs = MemoryFileSystem();
      final pres = await Presentation.create(fs);
      final slide = pres.addSlide();
      slide.addTextBox(text: 'Banner 200pt', fontSize: 200);
      slide.addTextBox(text: 'Heading 24pt', fontSize: 24);
      slide.addTextBox(text: 'Legacy 2400', fontSize: 2400);
      slide.addTextBox(text: 'Legacy 1800', fontSize: 1800);

      final out = fs.file('/fontsize.pptx');
      await pres.save(out);
      final bytes = Uint8List.fromList(await out.readAsBytes());
      await pres.close();

      final (isValid, messages) = await validateBytes(bytes);
      expect(isValid, isTrue, reason: messages.join('\n'));

      final pkg = await OoxmlPackage.open(out);
      final xml = await pkg.readPartAsString('ppt/slides/slide1.xml');
      await pkg.close();

      expect(xml, contains('sz="20000"'));
      expect(xml, contains('sz="2400"'));
      expect(xml, contains('sz="1800"'));
      expect(xml, isNot(contains('sz="200"')));
    });
  });
}
