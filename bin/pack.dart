import 'dart:io';
import 'dart:typed_data';

import 'package:open_xml/src/coffee/coffee_bridge.dart';
import 'package:open_xml/src/package/package.dart';
import 'package:path/path.dart' as p;

/// Pack a directory into a DOCX, PPTX, or XLSX file using `CoffeePackage`.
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
  final pkg = CoffeePackage.createBlank();
  try {
    for (final entity in inputDir.listSync(recursive: true)) {
      if (entity is! File) continue;
      final name = p.basename(entity.path);
      if (name == '.DS_Store') continue;
      final rel = p
          .relative(entity.path, from: inputDir.path)
          .replaceAll(r'\', '/');
      if (rel == '[Content_Types].xml') continue;
      final norm = normalizeOpcPartPath(rel);
      final bytes = Uint8List.fromList(entity.readAsBytesSync());
      pkg.putPart(norm, inferPartContentType(norm), bytes);
    }

    outputPath.parent.createSync(recursive: true);
    outputPath.writeAsBytesSync(pkg.saveMem());
    return (null, 'Successfully packed ${inputDir.path} to $outputFile');
  } catch (e) {
    return (null, 'Error packing: $e');
  } finally {
    pkg.close();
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
