import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:open_xml/src/coffee/coffee_bridge.dart';
import 'package:test/test.dart';

/// Normalizes dynamic attributes (IDs, timestamps) for golden XML comparison.
String cleanXml(String content) {
  var out = content.replaceAll(' standalone="yes"', '');
  out = out.replaceAll(RegExp(r'\b(id|r:id|Id|name|Target)="[^"]*"'), r'$1="X"');
  out = out.replaceAll(
    RegExp(r'<(dcterms:created|dcterms:modified|dc:creator|cp:lastModifiedBy|cp:revision|dc:title)[^>]*>.*?</\1>'),
    r'<$1/>',
  );
  return out;
}

/// Compares two PPTX files structurally using `CoffeePackage`.
Future<void> expectPptxMatches(
  String actualPath,
  String expectedPath, {
  bool ignoreIds = true,
}) async {
  await ensureCoffeeInitialized();
  final actualBytes = Uint8List.fromList(File(actualPath).readAsBytesSync());
  final expectedBytes = Uint8List.fromList(File(expectedPath).readAsBytesSync());

  final actualPkg = CoffeePackage.openMem(actualBytes);
  final expectedPkg = CoffeePackage.openMem(expectedBytes);
  try {
    final expectedSet = expectedPkg.partPaths.toSet();
    for (final path in actualPkg.partPaths) {
      if (!expectedSet.contains(path)) continue;
      if (path.endsWith('.xml') || path.endsWith('.rels')) {
        final actualContent =
            utf8.decode(actualPkg.readPart(path), allowMalformed: true);
        final expectedContent =
            utf8.decode(expectedPkg.readPart(path), allowMalformed: true);
        expect(
          cleanXml(actualContent),
          equals(cleanXml(expectedContent)),
          reason: 'Content mismatch in $path',
        );
      }
    }
  } finally {
    actualPkg.close();
    expectedPkg.close();
  }
}
