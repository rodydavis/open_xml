import 'dart:typed_data';

import 'package:file/file.dart';
import 'package:open_xml/src/coffee/coffee_bridge.dart';
import 'package:open_xml/src/package/package.dart';
import 'package:path/path.dart' as p;

/// Validates an OOXML archive in memory using the vendored `coffee` validator.
Future<(bool, List<String>)> validateBytes(Uint8List bytes) async {
  await ensureCoffeeInitialized();
  final report = CoffeeValidator.validateMem(bytes);
  final messages = <String>[
    'OOXML validation (${report.opcParts} OPC parts, ${report.xmlParts} XML parts):',
  ];

  for (final issue in report.issues) {
    final loc = issue.line > 0 ? ':${issue.line}:${issue.col}' : '';
    final part = issue.part.isNotEmpty ? '${issue.part}$loc: ' : '';
    final spec = issue.spec.isNotEmpty ? ' [${issue.spec}]' : '';
    messages.add('  [${issue.severity}] $part${issue.message}$spec');
  }

  if (report.valid) {
    messages.add('All validations PASSED!');
  } else {
    messages.add(
      'Validation FAILED (${report.errorCount} error(s), ${report.warningCount} warning(s)).',
    );
  }

  return (report.valid, messages);
}

/// Validates an unpacked Office document directory by packing its parts via
/// `CoffeePackage` and running `CoffeeValidator.validateMem`.
Future<(bool, List<String>)> validateDirectory(
  Directory directory, {
  bool autoRepair = false,
  String author = 'OpenXML',
}) async {
  await ensureCoffeeInitialized();
  final pkg = CoffeePackage.createBlank();
  try {
    Future<void> addDir(Directory dir, String relPrefix) async {
      await for (final entity in dir.list(recursive: false)) {
        final name = p.basename(entity.path);
        if (name == '.DS_Store') continue;
        final rel = relPrefix.isEmpty ? name : '$relPrefix/$name';
        if (entity is Directory) {
          await addDir(entity, rel);
        } else if (entity is File) {
          if (rel == '[Content_Types].xml') continue;
          final bytes = Uint8List.fromList(await entity.readAsBytes());
          final norm = normalizeOpcPartPath(rel);
          pkg.putPart(norm, inferPartContentType(norm), bytes);
        }
      }
    }

    await addDir(directory, '');
    final packedBytes = pkg.saveMem();
    return await validateBytes(packedBytes);
  } finally {
    pkg.close();
  }
}
