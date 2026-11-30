import 'dart:io';
import 'dart:typed_data';

import 'package:open_xml/src/coffee/coffee_bridge.dart';
import 'package:path/path.dart' as p;

/// Pack a directory into a DOCX, PPTX, or XLSX file using `CoffeeZipBuilder`.
Future<(int?, String)> pack(String inputDirectory, String outputFile) async {
  final inputDir = Directory(inputDirectory);
  final outputPath = File(outputFile);
  final suffix = p.extension(outputFile).toLowerCase();

  if (!inputDir.existsSync()) {
    return (null, 'Error: $inputDirectory is not a directory');
  }

  if (!const {'.docx', '.pptx', '.xlsx'}.contains(suffix)) {
    return (null, 'Error: $outputFile must be a .docx, .pptx, or .xlsx file');
  }

  await ensureCoffeeInitialized();
  final zip = CoffeeZipBuilder();
  try {
    for (final entity in inputDir.listSync(recursive: true)) {
      if (entity is! File) continue;
      final name = p.basename(entity.path);
      if (name == '.DS_Store') continue;
      final rel = p
          .relative(entity.path, from: inputDir.path)
          .replaceAll(r'\', '/');
      final entryPath = rel.startsWith('/') ? rel.substring(1) : rel;
      final bytes = Uint8List.fromList(entity.readAsBytesSync());
      zip.addEntry(entryPath, bytes);
    }

    outputPath.parent.createSync(recursive: true);
    outputPath.writeAsBytesSync(zip.finish());
    return (null, 'Successfully packed ${inputDir.path} to $outputFile');
  } catch (e) {
    return (null, 'Error packing: $e');
  } finally {
    zip.close();
  }
}

Future<void> main(List<String> args) async {
  if (args.length < 2) {
    print('Usage: dart run open_xml:pack <input_directory> <output_file>');
    exit(1);
  }

  final result = await pack(args[0], args[1]);
  print(result.$2);

  if (result.$2.startsWith('Error')) {
    exit(1);
  }
}
