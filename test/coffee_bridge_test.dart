// SPDX-License-Identifier: Apache-2.0
// Unit tests for the vendored coffee Native Assets + FFI bridge.

import 'dart:convert';
import 'dart:typed_data';

import 'package:open_xml/src/coffee/coffee_bridge.dart';
import 'package:open_xml/src/util/media_utils.dart';
import 'package:test/test.dart';

/// Minimal valid 1x1 red PNG bytes.
final Uint8List _png1x1 = Uint8List.fromList(const <int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x02, 0x00, 0x00, 0x00, 0x90, 0x77, 0x53, 0xDE, 0x00, 0x00, 0x00,
  0x0C, 0x49, 0x44, 0x41, 0x54, 0x08, 0xD7, 0x63, 0xF8, 0xCF, 0xC0, 0x00,
  0x00, 0x03, 0x01, 0x01, 0x00, 0x18, 0xDD, 0x8D, 0xB0, 0x00, 0x00, 0x00,
  0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

/// Minimal MP4 ftyp header stub for video embedding round-trip tests.
final Uint8List _mp4Stub = Uint8List.fromList(const <int>[
  0x00, 0x00, 0x00, 0x14, 0x66, 0x74, 0x79, 0x70, 0x69, 0x73, 0x6F, 0x6D,
  0x00, 0x00, 0x02, 0x00, 0x69, 0x73, 0x6F, 0x6D,
]);

void main() {
  setUpAll(() async {
    await ensureCoffeeInitialized();
  });

  group('CoffeePackage & CoffeeValidator', () {
    test('round-trips parts, removes unused parts, and validates XML', () {
      final docx = CoffeeDocx.createBlank();
      docx.addParagraph('Hello OPC');
      final validBytes = docx.saveMem();
      docx.close();

      final validReport = CoffeeValidator.validateMem(validBytes);
      expect(validReport.valid, isTrue);
      expect(validReport.errorCount, equals(0));
      expect(validReport.opcParts, greaterThan(0));

      // Inject an unreferenced orphan part and verify cleanUnusedParts removes it.
      final pkg = CoffeePackage.openMem(validBytes);
      expect(pkg.hasPart('/word/document.xml'), isTrue);
      expect(pkg.partCount, greaterThan(0));
      expect(pkg.partPaths, contains('/word/document.xml'));

      final orphanBytes = Uint8List.fromList(utf8.encode('orphan payload'));
      pkg.putPart(
        '/word/media/orphan.bin',
        'application/octet-stream',
        orphanBytes,
      );
      expect(pkg.hasPart('/word/media/orphan.bin'), isTrue);
      expect(pkg.readPart('/word/media/orphan.bin'), equals(orphanBytes));

      final removed = pkg.cleanUnusedParts();
      expect(removed, greaterThanOrEqualTo(1));
      expect(pkg.hasPart('/word/media/orphan.bin'), isFalse);

      // Corrupt /word/document.xml with broken XML and check validator catches it.
      pkg.putPart(
        '/word/document.xml',
        'application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml',
        Uint8List.fromList(utf8.encode('<w:document><unclosed></w:document>')),
      );
      final brokenBytes = pkg.saveMem();
      pkg.close();

      final badReport = CoffeeValidator.validateMem(brokenBytes);
      expect(badReport.valid, isFalse);
      expect(badReport.errorCount, greaterThan(0));
      expect(badReport.errors, isNotEmpty);
    });

    test('createBlank / putPart / removePart round-trip', () {
      final pkg = CoffeePackage.createBlank();
      final payload = Uint8List.fromList(utf8.encode('<root/>'));
      pkg.putPart('/custom/item.xml', 'application/xml', payload);
      expect(pkg.hasPart('/custom/item.xml'), isTrue);
      final saved = pkg.saveMem();
      pkg.close();

      final reopened = CoffeePackage.openMem(saved);
      expect(reopened.hasPart('/custom/item.xml'), isTrue);
      expect(reopened.readPart('/custom/item.xml'), equals(payload));
      reopened.removePart('/custom/item.xml');
      expect(reopened.hasPart('/custom/item.xml'), isFalse);
      reopened.close();
    });
  });

  group('CoffeeDocx', () {
    test('round-trips paragraphs, runs, hyperlinks, images, comments, cleanup',
        () {
      final doc = CoffeeDocx.createBlank();
      doc.addParagraph('Heading Text', styleId: 'Heading1');
      final headingIdx = doc.paragraphCount - 1;
      doc.addParagraph('Body ');
      final bodyIdx = doc.paragraphCount - 1;
      doc.addRun(
        bodyIdx,
        'BoldRun',
        font: 'Calibri',
        sizeHalfPt: 24,
        bold: true,
        italic: true,
        underline: true,
        colorHex: '1F4E79',
      );
      doc.addImageMem(_png1x1, 914400, 914400, altDescription: '1x1 Red');
      final commentId = doc.addComment(
        'Heading Text',
        'Reviewer',
        'Looks great!',
        initials: 'RV',
      );
      expect(commentId, greaterThanOrEqualTo(0));
      expect(doc.mergeRuns(), greaterThanOrEqualTo(0));
      expect(doc.simplifyRedlines(), greaterThanOrEqualTo(0));

      final bytes = doc.saveMem();
      doc.close();

      final report = CoffeeValidator.validateMem(bytes);
      expect(report.valid, isTrue, reason: '${report.errors.map((e) => e.message)}');

      final reopened = CoffeeDocx.openMem(bytes);
      expect(reopened.paragraphCount, greaterThanOrEqualTo(3));
      expect(reopened.paragraphText(headingIdx), equals('Heading Text'));
      expect(reopened.paragraphStyleId(headingIdx), equals('Heading1'));
      expect(reopened.paragraphText(bodyIdx), contains('BoldRun'));
      expect(reopened.paragraphRunCount(bodyIdx), greaterThanOrEqualTo(2));
      expect(reopened.commentCount, equals(1));
      final c = reopened.getComment(0);
      expect(c.author, equals('Reviewer'));
      expect(c.text, equals('Looks great!'));
      reopened.close();

      // Verify addHyperlink emits w:hyperlink into /word/document.xml.
      final linkDoc = CoffeeDocx.createBlank();
      linkDoc.addHyperlink(
        'https://example.com',
        'Example Link',
        tooltip: 'Visit Example',
      );
      final linkBytes = linkDoc.saveMem();
      linkDoc.close();
      final linkPkg = CoffeePackage.openMem(linkBytes);
      final docXml = utf8.decode(linkPkg.readPart('/word/document.xml'));
      expect(docXml, contains('w:hyperlink'));
      expect(docXml, contains('Example Link'));
      linkPkg.close();
    });
  });

  group('CoffeeXlsx', () {
    test('round-trips sheets, values, formulas, recalc, hyperlinks, comments',
        () {
      final wb = CoffeeXlsx.createBlank();
      final idx = wb.addSheet('Metrics');
      expect(wb.sheetNames, contains('Metrics'));
      expect(wb.findSheet('Metrics'), equals(idx));

      wb.setString(idx, 0, 0, 'Item');
      wb.setNumber(idx, 0, 1, 10.5);
      wb.setNumber(idx, 1, 1, 29.5);
      wb.setBool(idx, 2, 0, true);
      wb.setFormula(idx, 2, 1, 'SUM(B1:B2)');
      wb.recalc();

      expect(wb.getNumber(idx, 2, 1), closeTo(40.0, 1e-6));
      expect(wb.getFormula(idx, 2, 1), contains('SUM'));

      wb.addHyperlink(
        idx,
        0,
        0,
        'https://example.com',
        display: 'Item',
        tooltip: 'Open link',
      );
      wb.setComment(idx, 0, 1, 'Q1 actuals', author: 'Analyst');

      final range = wb.usedRange(idx);
      expect(range.isEmpty, isFalse);
      expect(wb.maxRow(idx), greaterThanOrEqualTo(2));
      expect(wb.maxCol(idx), greaterThanOrEqualTo(1));

      final bytes = wb.saveMem();
      wb.close();

      final report = CoffeeValidator.validateMem(bytes);
      expect(report.valid, isTrue, reason: '${report.errors.map((e) => e.message)}');

      final reopened = CoffeeXlsx.openMem(bytes);
      final rIdx = reopened.findSheet('Metrics')!;
      expect(reopened.getString(rIdx, 0, 0), equals('Item'));
      expect(reopened.getNumber(rIdx, 2, 1), closeTo(40.0, 1e-6));
      expect(reopened.getBool(rIdx, 2, 0), isTrue);
      expect(reopened.commentCount(rIdx), equals(1));
      final cm = reopened.getComment(rIdx, 0, 1);
      expect(cm, isNotNull);
      expect(cm!.text, equals('Q1 actuals'));
      reopened.close();
    });
  });

  group('CoffeePptx', () {
    test(
        'round-trips slides, rich runs, media, bg solid/gradient/image, notes, comments, copySlideFrom',
        () {
      final deck = CoffeePptx.createBlank();
      deck.setSlideSize(12192000, 6858000);
      final sz = deck.slideSize;
      expect(sz.cxEmu, equals(12192000));
      expect(sz.cyEmu, equals(6858000));

      // Slide 0: solid bg + textbox + rich run with URL + notes + comment + transition.
      deck.setBgSolid(0, 0x102030);
      final tbId = deck.addTextBox(0, 457200, 457200, 5000000, 914400, 'Intro ');
      deck.shapeAddRun(
        0,
        tbId,
        'LinkRun',
        fontFamily: 'Arial',
        fontPt: 20.0,
        rgb24: 0x00AAFF,
        bold: true,
        italic: true,
        url: 'https://example.com',
      );
      deck.setTransition(0, 1, speed: 1);
      deck.setNotes(0, 'Speaker notes for slide 1');
      deck.addComment(0, 'Presenter', 'PR', 'Check contrast', posX: 100, posY: 200);

      // Slide 1: multi-stop radial gradient + image + video.
      final s1 = deck.addSlide();
      deck.setBgGradientEx(
        s1,
        isRadial: true,
        pathType: 1,
        angleDeg: 45,
        stops: const [
          CoffeePptxGradStop(posPct: 0, rgb24: 0x112233),
          CoffeePptxGradStop(posPct: 100000, rgb24: 0xAABBCC),
        ],
      );
      deck.addImageMem(s1, _png1x1, 457200, 457200, 914400, 914400);
      deck.addVideo(
        s1,
        _mp4Stub,
        1828800,
        457200,
        1828800,
        1371600,
        posterImage: _png1x1,
      );

      // Slide 2: background image with crop/alpha/duotone.
      final s2 = deck.addSlide();
      deck.setBgImage(
        s2,
        _png1x1,
        tileMode: false,
        cropL: 5000,
        cropT: 5000,
        cropR: 5000,
        cropB: 5000,
        alphaPct: 75000,
        duotoneRgb: 0x336699,
      );

      // Copy slide 0 into a second deck via copySlideFrom.
      final dst = CoffeePptx.createBlank();
      final copiedIdx = dst.copySlideFrom(deck, 0);
      expect(copiedIdx, greaterThanOrEqualTo(1));
      expect(dst.slideExtractText(copiedIdx), contains('LinkRun'));
      dst.close();

      final bytes = deck.saveMem();
      deck.close();

      final report = CoffeeValidator.validateMem(bytes);
      expect(report.valid, isTrue, reason: '${report.errors.map((e) => e.message)}');

      final reopened = CoffeePptx.openMem(bytes);
      expect(reopened.slideCount, equals(3));
      expect(reopened.shapeCount(0), greaterThanOrEqualTo(1));
      expect(reopened.slideExtractText(0), contains('LinkRun'));
      expect(reopened.notes(0), equals('Speaker notes for slide 1'));
      expect(reopened.commentCount(0), equals(1));
      expect(reopened.getComment(0, 0), equals('Check contrast'));
      reopened.close();
    });

    test('setShapeTextAlign and getCoreProp round-trip', () {
      final deck = CoffeePptx.createBlank();
      deck.setCoreProp('title', 'Quarterly Deck');
      expect(deck.getCoreProp('title'), equals('Quarterly Deck'));
      expect(deck.getCoreProp('subject'), isNull);
      deck.addTextBox(0, 457200, 457200, 4000000, 914400, 'Centered');
      final shapeIdx = deck.shapeCount(0) - 1;
      deck.setShapeTextAlign(0, shapeIdx, hAlign: 'ctr', vAnchor: 'ctr');
      final bytes = deck.saveMem();
      deck.close();

      final report = CoffeeValidator.validateMem(bytes);
      expect(report.valid, isTrue,
          reason: '${report.errors.map((e) => e.message)}');

      final reopened = CoffeePptx.openMem(bytes);
      expect(reopened.getCoreProp('title'), equals('Quarterly Deck'));
      reopened.close();

      final pkg = CoffeePackage.openMem(bytes);
      final slideXml = utf8.decode(pkg.readPart('/ppt/slides/slide1.xml'));
      expect(slideXml, contains('algn="ctr"'));
      expect(slideXml, contains('anchor="ctr"'));
      pkg.close();
    });
  });

  group('Stage B Wave 1 parity bindings & safety', () {
    test('CoffeeZipReader reads raw ZIP entries including [Content_Types].xml',
        () {
      final builder = CoffeeZipBuilder();
      final hello = Uint8List.fromList(utf8.encode('hello zip'));
      final meta = Uint8List.fromList(utf8.encode('<Types/>'));
      builder.addEntry('dir/hello.txt', hello);
      builder.addEntry('[Content_Types].xml', meta);
      final zipBytes = builder.finish();
      builder.close();

      final reader = CoffeeZipReader.openMem(zipBytes);
      expect(reader.entryCount, equals(2));
      expect(reader.entryNames,
          containsAll(<String>['dir/hello.txt', '[Content_Types].xml']));
      final idx = reader.entryNames.indexOf('dir/hello.txt');
      expect(reader.entryName(idx), equals('dir/hello.txt'));
      expect(reader.readEntry(idx), equals(hello));
      reader.close();
    });

    test('CoffeeXlsx addHyperlinkEx, getHyperlink, getCellCachedType, commentAt',
        () {
      final wb = CoffeeXlsx.createBlank();
      wb.addSheet('Details');
      wb.setNumber(0, 0, 0, 15.0);
      wb.setNumber(0, 1, 0, 25.0);
      wb.setFormula(0, 2, 0, 'SUM(A1:A2)');
      wb.recalc();
      expect(wb.getCellCachedType(0, 2, 0), greaterThan(0));

      wb.addHyperlinkEx(
        0,
        0,
        1,
        'https://example.org',
        display: 'ExtLink',
        isExternal: true,
      );
      wb.addHyperlinkEx(
        0,
        1,
        1,
        'Details!B5',
        display: 'Jump',
        isExternal: false,
      );
      expect(wb.hyperlinkCount(0), equals(2));

      // Comment far outside usedRange
      wb.setComment(0, 40, 8, 'Far note', author: 'Auditor');
      expect(wb.commentCount(0), equals(1));
      final cmAt = wb.commentAt(0, 0);
      expect(cmAt.row, equals(40));
      expect(cmAt.col, equals(8));
      expect(cmAt.author, equals('Auditor'));
      expect(cmAt.text, equals('Far note'));

      final bytes = wb.saveMem();
      wb.close();

      final report = CoffeeValidator.validateMem(bytes);
      expect(report.valid, isTrue,
          reason: '${report.errors.map((e) => e.message)}');

      final reopened = CoffeeXlsx.openMem(bytes);
      expect(reopened.hyperlinkCount(0), equals(2));
      final hl0 = reopened.getHyperlink(0, 0);
      expect(hl0.row, equals(0));
      expect(hl0.col, equals(1));
      expect(hl0.target, equals('https://example.org'));
      expect(hl0.display, equals('ExtLink'));
      expect(hl0.isExternal, isTrue);

      final hl1 = reopened.getHyperlink(0, 1);
      expect(hl1.row, equals(1));
      expect(hl1.col, equals(1));
      expect(hl1.target, equals('Details!B5'));
      expect(hl1.display, equals('Jump'));
      expect(hl1.isExternal, isFalse);

      final reopenedCm = reopened.commentAt(0, 0);
      expect(reopenedCm.row, equals(40));
      expect(reopenedCm.col, equals(8));
      expect(reopenedCm.author, equals('Auditor'));
      expect(reopenedCm.text, equals('Far note'));
      reopened.close();
    });

    test('CoffeeDocx addEmptyParagraph and paragraphAddComment', () {
      final doc = CoffeeDocx.createBlank();
      final beforeCount = doc.paragraphCount;
      final idx = doc.addEmptyParagraph(styleId: 'Heading2');
      expect(doc.paragraphCount, equals(beforeCount + 1));
      expect(doc.paragraphRunCount(idx), equals(0));
      expect(doc.paragraphStyleId(idx), equals('Heading2'));
      doc.addRun(idx, 'Section Title', bold: true);
      doc.paragraphAddComment(
        idx,
        author: 'Editor',
        initials: 'ED',
        dateIso: '2026-01-15T10:00:00Z',
        text: 'Inline comment',
      );
      // Must not duplicate the paragraph
      expect(doc.paragraphCount, equals(beforeCount + 1));

      final bytes = doc.saveMem();
      doc.close();

      final report = CoffeeValidator.validateMem(bytes);
      expect(report.valid, isTrue,
          reason: '${report.errors.map((e) => e.message)}');

      final reopened = CoffeeDocx.openMem(bytes);
      expect(reopened.paragraphCount, equals(beforeCount + 1));
      expect(reopened.paragraphText(idx), equals('Section Title'));
      expect(reopened.commentCount, equals(1));
      final cm = reopened.getComment(0);
      expect(cm.author, equals('Editor'));
      expect(cm.text, equals('Inline comment'));
      reopened.close();
    });

    test('MediaUtils.getImageDimensions handles Uint8List subviews', () {
      final padded = Uint8List(16 + _png1x1.length);
      padded.setRange(16, 16 + _png1x1.length, _png1x1);
      final subview = Uint8List.sublistView(padded, 16);
      final dims = MediaUtils.getImageDimensions(subview);
      expect(dims, isNotNull);
      expect(dims!.width, equals(1));
      expect(dims.height, equals(1));
    });
  });
}
