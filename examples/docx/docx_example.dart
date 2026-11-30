import 'package:file/local.dart';
import 'package:open_xml/open_xml.dart';

Future<void> main() async {
  const fs = LocalFileSystem();
  final doc = await WordDocument.create(fs);

  doc.addParagraph(Paragraph()..addRun(Run(text: 'Hello from OpenXML Dart!')));

  await doc.save(fs.file('out/example.docx'));
  print('Created example.docx');
}
