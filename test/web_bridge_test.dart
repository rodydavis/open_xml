// SPDX-License-Identifier: Apache-2.0
// End-to-end Web (dart2js + dart2wasm) tests for open_xml backed by coffee.wasm.

@TestOn('browser')
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:file/memory.dart';
import 'package:open_xml/open_xml.dart';
import 'package:open_xml/src/coffee/coffee_bridge.dart';
import 'package:open_xml/src/package/package.dart';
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

void main() {
  setUpAll(() async {
    // Serve package-root `assets/coffee.wasm` via a hybrid VM HTTP server so
    // browser tests exercise the real `fetch` + `WebAssembly.instantiate` path
    // under both dart2js and dart2wasm.
    final channel = spawnHybridCode(r'''
      import 'dart:io';
      import 'package:stream_channel/stream_channel.dart';

      Future<void> hybridMain(StreamChannel<dynamic> channel) async {
        final wasmBytes = await File('assets/coffee.wasm').readAsBytes();
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        server.listen((req) {
          req.response.headers.set('Access-Control-Allow-Origin', '*');
          if (req.uri.path == '/assets/coffee.wasm') {
            req.response.headers.contentType = ContentType('application', 'wasm');
            req.response.add(wasmBytes);
          } else {
            req.response.statusCode = HttpStatus.notFound;
          }
          req.response.close();
        });
        channel.sink.add('http://127.0.0.1:${server.port}/assets/coffee.wasm');
        await channel.stream.drain<void>();
        await server.close(force: true);
      }
    ''');
    final wasmUrl = (await channel.stream.first) as String;
    await ensureCoffeeInitialized(wasmUrl);
    addTearDown(() => channel.sink.close());
  });

  group('OoxmlPackage (Web)', () {
    test('create, writePartBytes, readPart, listParts, cleanUnusedParts',
        () async {
      final fs = MemoryFileSystem();
      final pkg = await OoxmlPackage.create(fs);
      final payload = Uint8List.fromList(utf8.encode('<root>web</root>'));
      await pkg.writePartBytes('custom/data.xml', payload);
      expect(await pkg.hasPart('custom/data.xml'), isTrue);
      expect(await pkg.readPartAsBytes('custom/data.xml'), equals(payload));
      expect(await pkg.readPartAsString('custom/data.xml'),
          equals('<root>web</root>'));

      final parts = await pkg.listParts('custom');
      expect(parts, contains('custom/data.xml'));

      final outFile = fs.file('/pkg.zip');
      await pkg.save(outFile);
      await pkg.close();

      final reopened = await OoxmlPackage.open(outFile, fs: fs);
      expect(await reopened.hasPart('custom/data.xml'), isTrue);
      expect(await reopened.readPartAsString('custom/data.xml'),
          equals('<root>web</root>'));
      await reopened.close();

      // Verify cleanUnusedParts removes an unreferenced orphan part in a DOCX.
      final doc = await WordDocument.create(fs);
      doc.addParagraph(Paragraph()..addText('OPC orphan check'));
      final docFile = fs.file('/orphan_test.docx');
      await doc.save(docFile);
      await doc.close();

      final docPkg = await OoxmlPackage.open(docFile, fs: fs);
      await docPkg.writePartBytes(
        'word/media/orphan.bin',
        Uint8List.fromList(utf8.encode('unused')),
      );
      expect(await docPkg.hasPart('word/media/orphan.bin'), isTrue);
      final removed = await docPkg.cleanUnusedParts();
      expect(removed, greaterThanOrEqualTo(1));
      expect(await docPkg.hasPart('word/media/orphan.bin'), isFalse);
      await docPkg.close();

      // Verify large-buffer round-trip survives WASM linear memory.grow.
      final big = Uint8List(2 * 1024 * 1024);
      for (var i = 0; i < big.length; i += 4096) {
        big[i] = (i ~/ 4096) & 0xFF;
      }
      final bigPkg = await OoxmlPackage.create(fs);
      await bigPkg.writePartBytes('custom/big.bin', big);
      final bigOut = await bigPkg.readPartAsBytes('custom/big.bin');
      expect(bigOut.length, equals(big.length));
      expect(bigOut[0], equals(big[0]));
      expect(bigOut[big.length - 4096], equals(big[big.length - 4096]));
      await bigPkg.close();
    });
  });

  group('WordDocument (Web)', () {
    test(
        'paragraphs, bold/italic, hyperlinks, comments, mergeRuns, simplifyRedlines, save/reopen, validateBytes',
        () async {
      final fs = MemoryFileSystem();
      final doc = await WordDocument.create(fs);

      final heading = Paragraph(styleId: 'Heading1')..addText('Web Report');
      final comment = doc.addComment(
        'Reviewed in browser',
        author: 'WebReviewer',
      );
      heading.addComment(comment);
      doc.addParagraph(heading);

      final body = Paragraph()
        ..addText('Hello ')
        ..addText('Bold', bold: true)
        ..addText(' ')
        ..addText('Italic', italic: true)
        ..addHyperlink('Example', 'https://example.com');
      doc.addParagraph(body);

      final (merged, mergeMsg) = await doc.mergeRuns();
      expect(merged, greaterThanOrEqualTo(0));
      expect(mergeMsg, isNotEmpty);

      final (simplified, simpMsg) = await doc.simplifyRedlines();
      expect(simplified, greaterThanOrEqualTo(0));
      expect(simpMsg, isNotEmpty);

      final outFile = fs.file('/web_report.docx');
      await doc.save(outFile);
      await doc.close();

      final bytes = Uint8List.fromList(await outFile.readAsBytes());
      final (isValid, messages) = await validateBytes(bytes);
      expect(isValid, isTrue, reason: messages.join('\n'));

      final reopened = await WordDocument.open(outFile, fs: fs);
      expect(reopened.text, contains('Web Report'));
      expect(reopened.text, contains('Bold'));
      expect(reopened.text, contains('Italic'));
      expect(reopened.comments, isNotEmpty);
      expect(reopened.comments.first.author, equals('WebReviewer'));
      expect(reopened.comments.first.text, equals('Reviewed in browser'));
      await reopened.close();

      // Confirm hyperlink was written to /word/document.xml.
      final pkg = await OoxmlPackage.openBytes(bytes, fs);
      final xml = await pkg.readPartAsString('word/document.xml');
      expect(xml, contains('w:hyperlink'));
      expect(xml, contains('Example'));
      await pkg.close();
    });
  });

  group('Workbook (Web)', () {
    test(
        'sheets, values, formulas + recalc, hyperlinks, comments, save/reopen, validateBytes',
        () async {
      final fs = MemoryFileSystem();
      final wb = await Workbook.create(fs);
      final sheet = wb.addSheet('Metrics');

      sheet.addRow()
        ..addCell('Item')
        ..addCell(12.5);
      sheet.addRow()
        ..addCell('Bonus')
        ..addCell(27.5);
      sheet.addRow()
        ..addCell(true)
        ..addCell(null, formula: 'SUM(B1:B2)');

      sheet.addHyperlink('A1', url: 'https://example.com');
      sheet.addComment(1, 2, 'Q1 actuals', author: 'Analyst');

      final outFile = fs.file('/web_metrics.xlsx');
      await wb.save(outFile);
      await wb.close();

      final bytes = Uint8List.fromList(await outFile.readAsBytes());
      final (isValid, messages) = await validateBytes(bytes);
      expect(isValid, isTrue, reason: messages.join('\n'));

      final reopened = await Workbook.open(outFile);
      expect(reopened.worksheets.length, equals(1));
      final rs = reopened.worksheets.first;
      expect(rs.name, equals('Metrics'));
      expect(rs.rows[0].cells[0].value, equals('Item'));
      expect(rs.rows[0].cells[1].value, closeTo(12.5, 1e-6));
      expect(rs.rows[2].cells[0].value, isTrue);
      expect(rs.rows[2].cells[1].value, closeTo(40.0, 1e-6));
      expect(rs.rows[2].cells[1].formula, contains('SUM'));
      expect(rs.comments.length, equals(1));
      expect(rs.comments.first.comment.text, equals('Q1 actuals'));
      await reopened.close();
    });
  });

  group('Presentation (Web)', () {
    test(
        'slides, slide size, textboxes, rich runs with URL, bg solid/gradient/image, transitions, notes, comments, copySlideFrom, save/reopen, validateBytes',
        () async {
      final fs = MemoryFileSystem();
      final bgFile = fs.file('/bg.png');
      await bgFile.writeAsBytes(_png1x1);

      final pres = await Presentation.create(fs);
      pres.setAspectRatio(PresentationAspectRatio.widescreen_16_9);

      // Slide 1: solid background, textbox with rich run + URL, transition, notes, comment.
      final s1 = pres.addSlide();
      s1.setBackground(SolidColorBackground(OpenXmlColor('102030')));
      final tb = SlideTextBox(
        x: 457200,
        y: 457200,
        width: 5000000,
        height: 914400,
      )
        ..addRun(TextRun(
          text: 'Intro ',
          fontSize: 20,
          isBold: true,
          color: 'FFFFFF',
        ))
        ..addRun(TextRun(
          text: 'LinkRun',
          fontSize: 20,
          isBold: true,
          isItalic: true,
          color: '00AAFF',
          url: 'https://example.com',
          fontFamily: 'Arial',
        ));
      s1.elements.add(tb);
      s1.setTransition(FadeTransition(speed: SlideTransitionSpeed.med));
      s1.addNote('Speaker notes for slide 1');
      s1.addComment('Check contrast', author: 'Presenter');

      // Slide 2: radial gradient background + image.
      final s2 = pres.addSlide();
      s2.setBackground(RadialGradientBackground(
        pathType: PathShadeType.rect,
        stops: [
          GradientStop(OpenXmlColor('112233'), 0),
          GradientStop(OpenXmlColor('AABBCC'), 100000),
        ],
      ));
      s2.addImage(
        path: '/bg.png',
        x: 457200,
        y: 457200,
        width: 914400,
        height: 914400,
      );

      // Slide 3: image background with crop, alpha, duotone.
      final s3 = pres.addSlide();
      s3.setBackground(ImageBackground(
        '/bg.png',
        crop: const ImageCrop(l: 5000, t: 5000, r: 5000, b: 5000),
        alpha: 0.75,
        duotoneColor: OpenXmlColor('336699'),
      ));

      final outFile = fs.file('/web_deck.pptx');
      await pres.save(outFile);
      await pres.close();

      final bytes = Uint8List.fromList(await outFile.readAsBytes());
      final (isValid, messages) = await validateBytes(bytes);
      expect(isValid, isTrue, reason: messages.join('\n'));

      final reopened = await Presentation.open(outFile);
      expect(reopened.slideWidth, equals(12192000));
      expect(reopened.slideHeight, equals(6858000));
      expect(reopened.slides.length, equals(3));
      expect(reopened.slides[0].notes, equals('Speaker notes for slide 1'));
      expect(reopened.slides[0].comments.length, equals(1));
      expect(reopened.slides[0].comments.first.text, equals('Check contrast'));

      // Exercise copySlideFrom via addSlideFromSource.
      await reopened.addSlideFromSource('slide1.xml');
      expect(reopened.slides.length, equals(4));
      final copiedTextBoxes =
          reopened.slides[3].elements.whereType<SlideTextBox>().toList();
      expect(
        copiedTextBoxes.any(
          (b) => b.runs.any((r) => r.text.contains('LinkRun')),
        ),
        isTrue,
      );

      final (validAfterCopy, copyMsgs) = await reopened.validate();
      expect(validAfterCopy, isTrue, reason: copyMsgs.join('\n'));
      await reopened.close();
    });
  });

  group('CoffeeValidator (Web)', () {
    test('valid DOCX/XLSX/PPTX have 0 errors; broken XML catches XSD error',
        () async {
      final docx = CoffeeDocx.createBlank()..addParagraph('Valid DOCX');
      final docxBytes = docx.saveMem();
      docx.close();
      final docxReport = CoffeeValidator.validateMem(docxBytes);
      expect(docxReport.valid, isTrue);
      expect(docxReport.errorCount, equals(0));

      final xlsx = CoffeeXlsx.createBlank()..setString(0, 0, 0, 'Valid XLSX');
      final xlsxBytes = xlsx.saveMem();
      xlsx.close();
      final xlsxReport = CoffeeValidator.validateMem(xlsxBytes);
      expect(xlsxReport.valid, isTrue);
      expect(xlsxReport.errorCount, equals(0));

      final pptx = CoffeePptx.createBlank()
        ..addTextBox(0, 457200, 457200, 3000000, 914400, 'Valid PPTX');
      final pptxBytes = pptx.saveMem();
      pptx.close();
      final pptxReport = CoffeeValidator.validateMem(pptxBytes);
      expect(pptxReport.valid, isTrue);
      expect(pptxReport.errorCount, equals(0));

      // Corrupt /word/document.xml with broken XML and verify validator catches it.
      final pkg = CoffeePackage.openMem(docxBytes);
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
  });

  group('Stage B Wave 1 Web parity bindings & safety', () {
    test('CoffeeZipReader, XLSX/DOCX/PPTX parity APIs, and init idempotency',
        () async {
      // ZipReader
      final zb = CoffeeZipBuilder();
      final payload = Uint8List.fromList(utf8.encode('web zip body'));
      zb.addEntry('nested/file.txt', payload);
      final zipBytes = zb.finish();
      zb.close();

      final zr = CoffeeZipReader.openMem(zipBytes);
      expect(zr.entryCount, equals(1));
      expect(zr.entryNames, equals(<String>['nested/file.txt']));
      expect(zr.readEntry(0), equals(payload));
      zr.close();

      // XLSX: addHyperlinkEx, hyperlinkCount, getHyperlink, getCellCachedType, commentAt
      final wb = CoffeeXlsx.createBlank();
      wb.addSheet('Details');
      wb.setNumber(0, 0, 0, 10);
      wb.setNumber(0, 1, 0, 20);
      wb.setFormula(0, 2, 0, 'SUM(A1:A2)');
      wb.recalc();
      expect(wb.getCellCachedType(0, 2, 0), greaterThan(0));
      wb.addHyperlinkEx(0, 0, 1, 'https://example.org',
          display: 'Ext', isExternal: true);
      wb.addHyperlinkEx(0, 1, 1, 'Details!B5',
          display: 'Int', isExternal: false);
      expect(wb.hyperlinkCount(0), equals(2));
      final hl1 = wb.getHyperlink(0, 1);
      expect(hl1.target, equals('Details!B5'));
      expect(hl1.isExternal, isFalse);
      wb.setComment(0, 30, 5, 'Web note', author: 'WebAuth');
      final cmAt = wb.commentAt(0, 0);
      expect(cmAt.row, equals(30));
      expect(cmAt.col, equals(5));
      expect(cmAt.author, equals('WebAuth'));
      expect(cmAt.text, equals('Web note'));
      wb.close();

      // DOCX: addEmptyParagraph + paragraphAddComment + init idempotency with live handle
      final doc = CoffeeDocx.createBlank();
      final idx = doc.addEmptyParagraph(styleId: 'Heading1');
      expect(doc.paragraphRunCount(idx), equals(0));
      doc.addRun(idx, 'Web Heading');
      doc.paragraphAddComment(
        idx,
        author: 'WebEd',
        initials: 'WE',
        text: 'Web inline comment',
      );
      // Calling ensureCoffeeInitialized again must be a no-op and preserve live handles.
      await ensureCoffeeInitialized('http://invalid.invalid/should-not-fetch');
      expect(doc.paragraphText(idx), equals('Web Heading'));
      expect(doc.commentCount, equals(1));
      doc.close();

      // PPTX: setShapeTextAlign + getCoreProp
      final deck = CoffeePptx.createBlank();
      deck.setCoreProp('title', 'Web Deck');
      expect(deck.getCoreProp('title'), equals('Web Deck'));
      expect(deck.getCoreProp('subject'), isNull);
      deck.addTextBox(0, 457200, 457200, 4000000, 914400, 'Aligned');
      deck.setShapeTextAlign(0, deck.shapeCount(0) - 1,
          hAlign: 'ctr', vAnchor: 'ctr');
      final deckBytes = deck.saveMem();
      deck.close();
      expect(CoffeeValidator.validateMem(deckBytes).valid, isTrue);
    });
  });
}
