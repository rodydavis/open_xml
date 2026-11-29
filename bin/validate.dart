import 'dart:io' show exit, stderr;
import 'dart:typed_data';

import 'package:file/file.dart';
import 'package:file/local.dart';
import 'package:open_xml/src/validate/validate.dart';
import 'package:path/path.dart' as p;

/// Command line tool to validate Office document archives or unpacked directories.
Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    print(
      'Usage: dart run open_xml:validate <path> [--original <original_file>] [--auto-repair] [--author NAME]',
    );
    exit(1);
  }

  const fs = LocalFileSystem();
  final pathStr = args[0];
  String? originalFile;
  var autoRepair = false;
  var author = 'OpenXML';

  for (var i = 1; i < args.length; i++) {
    if (args[i] == '--original' && i + 1 < args.length) {
      originalFile = args[++i];
    } else if (args[i] == '--auto-repair') {
      autoRepair = true;
    } else if (args[i] == '--author' && i + 1 < args.length) {
      author = args[++i];
    }
  }

  final isDir = fs.directory(pathStr).existsSync();
  final target = isDir ? fs.directory(pathStr) : fs.file(pathStr);

  if (!target.existsSync()) {
    stderr.writeln('Error: $pathStr does not exist');
    exit(1);
  }

  if (target is File) {
    final ext = p.extension(originalFile ?? target.path).toLowerCase();
    if (!const {'.docx', '.pptx', '.xlsx'}.contains(ext)) {
      stderr.writeln(
        'Error: Cannot determine file type or unsupported type: $ext',
      );
      exit(1);
    }
    final bytes = Uint8List.fromList(await target.readAsBytes());
    final (success, messages) = await validateBytes(bytes);
    for (final message in messages) {
      print(message);
    }
    exit(success ? 0 : 1);
  } else {
    final (success, messages) = await validateDirectory(
      target as Directory,
      autoRepair: autoRepair,
      author: author,
    );
    for (final message in messages) {
      print(message);
    }
    exit(success ? 0 : 1);
  }
}
