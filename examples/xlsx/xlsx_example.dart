import 'package:file/local.dart';
import 'package:open_xml/open_xml.dart';

Future<void> main() async {
  const fs = LocalFileSystem();
  final workbook = await Workbook.create(fs);

  final sheet = workbook.addSheet('Sheet1');
  sheet.addRow().addCell('Hello Excel!');

  await workbook.save(fs.file('out/example.xlsx'));
  print('Created example.xlsx');
}
