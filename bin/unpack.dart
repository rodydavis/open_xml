import 'dart:io';
import 'dart:typed_data';

import 'package:open_xml/src/coffee/coffee_bridge.dart';
import 'package:path/path.dart' as p;

/// Unpack Office files (DOCX, PPTX, XLSX) into a directory using `coffee`.
Future<(int?, String)> unpack(
  String inputFile,
  String outputDirectory, {
  bool mergeRunsOpt = true,
  bool simplifyRedlinesOpt = true,
}) async {
  final inputPath = File(inputFile);
  final outputPath = Directory(outputDirectory);
  final suffix = p.extension(inputFile).toLowerCase();

  if (!inputPath.existsSync()) {
    return (null, 'Error: $inputFile does not exist');
  }

  if (!const {'.docx', '.pptx', '.xlsx'}.contains(suffix)) {
    return (null, 'Error: $inputFile must be a .docx, .pptx, or .xlsx file');
  }

  await ensureCoffeeInitialized();
  try {
    var bytes = Uint8List.fromList(inputPath.readAsBytesSync());
    var extra = '';

    if (suffix == '.docx' && (mergeRunsOpt || simplifyRedlinesOpt)) {
      final doc = CoffeeDocx.openMem(bytes);
      try {
        if (simplifyRedlinesOpt) {
          final count = doc.simplifyRedlines();
          extra += ', simplified $count tracked changes';
        }
        if (mergeRunsOpt) {
          final count = doc.mergeRuns();
          extra += ', merged $count runs';
        }
        bytes = doc.saveMem();
      } finally {
        doc.close();
      }
    }

    if (!outputPath.existsSync()) {
      outputPath.createSync(recursive: true);
    }

    final canonicalRoot = p.canonicalize(outputPath.path);
    final zip = CoffeeZipReader.openMem(bytes);
    var xmlCount = 0;
    try {
      final count = zip.entryCount;
      for (var i = 0; i < count; i++) {
        final rawPath = zip.entryName(i).replaceAll(r'\', '/');
        var rel = rawPath;
        while (rel.startsWith('/')) {
          rel = rel.substring(1);
        }
        if (rel.isEmpty || rel.endsWith('/')) {
          continue;
        }
        if (rel.split('/').contains('..')) {
          throw FormatException('Unsafe ZIP entry path: $rawPath');
        }
        final outPath = p.join(outputPath.path, rel);
        final canonicalOut = p.canonicalize(outPath);
        if (!p.isWithin(canonicalRoot, canonicalOut)) {
          throw FormatException('ZIP entry escapes output directory: $rawPath');
        }
        final outFile = File(outPath);
        outFile.parent.createSync(recursive: true);
        outFile.writeAsBytesSync(zip.readEntry(i));
        final ext = p.extension(rel).toLowerCase();
        if (ext == '.xml' || ext == '.rels') {
          xmlCount++;
        }
      }
    } finally {
      zip.close();
    }

    return (null, 'Unpacked $inputFile ($xmlCount XML files)$extra');
  } catch (e) {
    return (null, 'Error unpacking: $e');
  }
}

Future<void> main(List<String> args) async {
  if (args.length < 2) {
    print(
      'Usage: dart run open_xml:unpack <input_file> <output_directory> [--merge-runs false] [--simplify-redlines false]',
    );
    exit(1);
  }

  final inputFile = args[0];
  final outputDirectory = args[1];
  var mergeRunsFlag = true;
  var simplifyRedlinesFlag = true;

  for (var i = 2; i < args.length; i++) {
    if (args[i] == '--merge-runs' && i + 1 < args.length) {
      mergeRunsFlag = args[++i].toLowerCase() == 'true';
    } else if (args[i] == '--simplify-redlines' && i + 1 < args.length) {
      simplifyRedlinesFlag = args[++i].toLowerCase() == 'true';
    }
  }

  final result = await unpack(
    inputFile,
    outputDirectory,
    mergeRunsOpt: mergeRunsFlag,
    simplifyRedlinesOpt: simplifyRedlinesFlag,
  );

  print(result.$2);

  if (result.$2.startsWith('Error')) {
    exit(1);
  }
}
