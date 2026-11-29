import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:args/args.dart';
import 'package:open_xml/src/coffee/coffee_bridge.dart';
import 'package:path/path.dart' as p;

String _toPascalCase(String input) {
  final words = input
      .replaceAll(RegExp(r'[^a-zA-Z0-9]+'), ' ')
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty);
  return words
      .map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase())
      .join();
}

Future<void> main(List<String> arguments) async {
  final parser = ArgParser()
    ..addOption('input', abbr: 'i', help: 'Path to the input .pptx file')
    ..addOption('output', abbr: 'o', help: 'Path to the output .dart file')
    ..addOption('class-name', abbr: 'c', help: 'Name of the generated class');

  final argResults = parser.parse(arguments);

  if (!argResults.wasParsed('input') || !argResults.wasParsed('output')) {
    print(
      'Usage: dart tool/pptx_type_generator.dart --input <path> --output <path>',
    );
    exit(1);
  }

  final inputPath = argResults['input'] as String;
  final outputPath = argResults['output'] as String;
  final className = argResults.wasParsed('class-name')
      ? argResults['class-name'] as String
      : '${_toPascalCase(p.basenameWithoutExtension(inputPath))}Presentation';

  final inputFile = File(inputPath);
  if (!inputFile.existsSync()) {
    print('Error: Input file does not exist: $inputPath');
    exit(1);
  }

  print('Generating PPTX types...');
  print('  Input: $inputPath');
  print('  Output: $outputPath');

  await ensureCoffeeInitialized();
  final bytes = Uint8List.fromList(inputFile.readAsBytesSync());
  final pkg = CoffeePackage.openMem(bytes);
  final layouts = <LayoutInfo>[];

  try {
    for (final rawPath in pkg.partPaths) {
      final rel = rawPath.startsWith('/') ? rawPath.substring(1) : rawPath;
      if (!rel.startsWith('ppt/slideLayouts/slideLayout') ||
          !rel.endsWith('.xml')) {
        continue;
      }

      final content = utf8.decode(pkg.readPart(rawPath), allowMalformed: true);
      final nameMatch = RegExp(
        r'<p:cSld[^>]*name="([^"]+)"',
      ).firstMatch(content);
      var layoutName = nameMatch?.group(1);
      if (layoutName == null || layoutName.isEmpty) {
        layoutName = p.basenameWithoutExtension(rel);
      }

      final placeholders = <PlaceholderInfo>[];
      for (final match in RegExp(r'<p:ph[^>]*>').allMatches(content)) {
        final tag = match.group(0)!;
        final type = _getAttribute(tag, 'type');
        final idx = _getAttribute(tag, 'idx');
        if (type != null) {
          placeholders.add(
            PlaceholderInfo(
              type: type,
              idx: idx != null ? int.tryParse(idx) : null,
            ),
          );
        }
      }

      print('  Found Layout: "$layoutName" ($rel)');
      layouts.add(
        LayoutInfo(
          filename: p.basename(rel),
          name: layoutName,
          placeholders: placeholders,
        ),
      );
    }
  } finally {
    pkg.close();
  }

  final buf = StringBuffer()
    ..writeln("import 'package:open_xml/open_xml.dart';")
    ..writeln()
    ..writeln('extension type $className(Presentation presentation) {');

  for (final layout in layouts) {
    final sanitized = layout.name.replaceAll(RegExp(r'[^a-zA-Z0-9 ]'), '');
    final methodName = 'add${_toPascalCase(sanitized)}Slide';
    final usedParamNames = <String>{};
    final params = <String>[];
    final body = <String>[
      "    final slide = presentation.addSlide(layout: '${layout.name}');",
    ];

    for (final ph in layout.placeholders) {
      String paramName;
      String paramType;
      switch (ph.type) {
        case 'title':
        case 'ctrTitle':
        case 'subTitle':
          paramName = ph.type == 'ctrTitle' ? 'title' : ph.type;
          paramType = 'TextRun';
        case 'body':
          paramName = 'bullets';
          paramType = 'List<TextRun>';
        case 'pic':
          paramName = 'image';
          paramType = 'ImageReference';
        case 'dt':
        case 'sldNum':
        case 'ftr':
          continue;
        default:
          paramName = ph.type;
          paramType = 'TextRun';
      }

      if (usedParamNames.contains(paramName)) {
        var counter = 2;
        while (usedParamNames.contains('$paramName$counter')) {
          counter++;
        }
        paramName = '$paramName$counter';
      }
      usedParamNames.add(paramName);
      params.add('required $paramType $paramName');

      final idxLine = ph.idx != null ? 'placeholderIdx: ${ph.idx}, ' : '';
      if (ph.type == 'title' ||
          ph.type == 'ctrTitle' ||
          ph.type == 'subTitle') {
        body.add(
          "    final titleBox_$paramName = SlideTextBox(placeholderType: '${ph.type}', $idxLine);",
        );
        body.add('    titleBox_$paramName.addRun($paramName);');
        body.add('    slide.elements.add(titleBox_$paramName);');
      } else if (ph.type == 'body') {
        body.add(
          "    final bodyBox_$paramName = SlideTextBox(placeholderType: 'body', $idxLine);",
        );
        body.add('    for (final val in $paramName) {');
        body.add('      bodyBox_$paramName.addRun(val);');
        body.add('    }');
        body.add('    slide.elements.add(bodyBox_$paramName);');
      } else if (ph.type == 'pic') {
        body.add(
          "    slide.elements.add(SlideImage(path: $paramName.path, placeholderType: 'pic', $idxLine));",
        );
      }
    }

    body.add('    return slide;');
    final paramList = params.isEmpty ? '' : '{${params.join(', ')}}';
    buf
      ..writeln('  Slide $methodName($paramList) {')
      ..writeln(body.join('\n'))
      ..writeln('  }')
      ..writeln();
  }

  buf
    ..writeln('}')
    ..writeln()
    ..writeln('class ImageReference {')
    ..writeln('  final String path;')
    ..writeln('  ImageReference(this.path);')
    ..writeln('}')
    ..writeln()
    ..writeln('extension StringToImageRef on String {')
    ..writeln('  ImageReference toImageReference() => ImageReference(this);')
    ..writeln('}')
    ..writeln()
    ..writeln('extension StringToTextRun on String {')
    ..writeln('  TextRun toTextRun() => TextRun(text: this);')
    ..writeln('}');

  File(outputPath).writeAsStringSync(buf.toString());
  print('Generated $outputPath');
}

String? _getAttribute(String tag, String attr) {
  final match = RegExp('$attr="([^"]+)"').firstMatch(tag);
  return match?.group(1);
}

class LayoutInfo {
  final String filename;
  final String name;
  final List<PlaceholderInfo> placeholders;

  LayoutInfo({
    required this.filename,
    required this.name,
    required this.placeholders,
  });
}

class PlaceholderInfo {
  final String type;
  final int? idx;

  PlaceholderInfo({required this.type, this.idx});
}
