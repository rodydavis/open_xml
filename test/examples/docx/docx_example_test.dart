import 'package:file/local.dart';
import 'package:open_xml/open_xml.dart';
import 'package:test/test.dart';

Future<void> exampleMain() async {
  const fs = LocalFileSystem();
  final doc = await WordDocument.create(fs);
  doc.addParagraph(Paragraph()..addText('Hello from OpenXML Dart!'));

  final outFile = fs.file('out/example.docx');
  await outFile.parent.create(recursive: true);
  await doc.save(outFile);
  await doc.close();
  print('Created example.docx');
}

void main() {
  test('docx_example', () async {
    await exampleMain();
  });
}
