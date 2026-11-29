import 'package:file/local.dart';
import 'package:open_xml/open_xml.dart';
import 'package:test/test.dart';

Future<void> exampleMain() async {
  const fs = LocalFileSystem();
  final wb = await Workbook.create(fs);
  wb.addSheet('Sheet1').addRow().addCell('Hello Excel!');

  final outFile = fs.file('out/example.xlsx');
  await outFile.parent.create(recursive: true);
  await wb.save(outFile);
  await wb.close();
  print('Created example.xlsx');
}

void main() {
  test('xlsx_example', () async {
    await exampleMain();
  });
}
