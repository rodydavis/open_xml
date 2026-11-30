import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:open_xml/src/coffee/coffee_bridge.dart';

Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    print('Usage: dart tool/debug_pptx.dart <path/to/file.pptx>');
    return;
  }

  final file = File(args.first);
  if (!file.existsSync()) {
    print('File not found: ${file.path}');
    return;
  }

  await ensureCoffeeInitialized();
  final bytes = Uint8List.fromList(file.readAsBytesSync());
  final reader = CoffeeZipReader.openMem(bytes);
  try {
    final names = reader.entryNames;
    print('--- File Listing ---');
    for (final name in names) {
      print(name);
    }
    print('--------------------');

    print('\n--- [Content_Types].xml ---');
    _printFile(reader, names, '[Content_Types].xml');

    print('\n--- _rels/.rels ---');
    _printFile(reader, names, '_rels/.rels');

    print('\n--- ppt/_rels/presentation.xml.rels ---');
    _printFile(reader, names, 'ppt/_rels/presentation.xml.rels');

    print('\n--- ppt/slides/slide2.xml ---');
    _printFile(reader, names, 'ppt/slides/slide2.xml');

    print('\n--- ppt/slides/slide3.xml ---');
    _printFile(reader, names, 'ppt/slides/slide3.xml');

    print('\n--- ppt/slides/_rels/slide2.xml.rels ---');
    _printFile(reader, names, 'ppt/slides/_rels/slide2.xml.rels');
  } finally {
    reader.close();
  }
}

void _printFile(CoffeeZipReader reader, List<String> names, String name) {
  final idx = names.indexOf(name);
  if (idx >= 0) {
    print(utf8.decode(reader.readEntry(idx), allowMalformed: true));
  } else {
    print('NOT FOUND');
  }
}
