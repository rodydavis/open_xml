# OpenXML

A comprehensive Dart package for generating, parsing, and validating Office Open XML (OOXML) documents (`.docx`, `.xlsx`, `.pptx`), powered by the vendored ISO C99 `coffee` engine.

## Features

- **Word Processing (`.docx`)**
  - Create and edit documents with paragraphs and text runs.
  - Text styling (bold, italic, underline, color, font size/family).
  - Insert images and hyperlinks.
  - Add comments to text ranges.
  - **Convert Markdown to Docx**.
  - **Parse existing Docx files** to extract text and structure.

- **Spreadsheets (`.xlsx`)**
  - Create multi-sheet workbooks.
  - Add rows and cells with typed values (text, numbers, boolean, date).
  - Support for **Formulas** and shared strings.
  - Manage hyperlinks and internal navigation.
  - **Convert JSON, CSV, and SQLite data to Excel**.
  - **Parse existing Xlsx files** to read data.

- **Presentations (`.pptx`)**
  - Create presentations with custom slides.
  - Support for text, images, and shapes.
  - Edit slide background (solid colors, images).
  - Add **Speaker Notes**.
  - **Convert Markdown to PowerPoint slides**.
  - **Type-safe generation from Templates** (bind data to existing slide layouts).

- **ISO/IEC 29500-4 Validation**
  - Table-driven XSD + OPC package validation via `validateBytes`, `validateDirectory`, and the `open_xml:validate` CLI.

## Platform Support

`open_xml` uses Dart Native Assets (`hook/build.dart`) to compile the vendored ISO C99 `coffee` engine on native platforms and ships `assets/coffee.wasm` for browsers:

| Platform | Backend | Notes |
| --- | --- | --- |
| **macOS** (`arm64`, `x86_64`) | Native Assets (C99 FFI) | Compiled automatically by `dart` / `flutter` |
| **iOS** (`arm64`, simulator) | Native Assets (C99 FFI) | Compiled automatically by Flutter |
| **Android** (`arm64-v8a`, `armeabi-v7a`, `x86_64`, `x86`) | Native Assets (C99 FFI) | 16 KB ELF page-size compatible |
| **Linux** (`x86_64`, `arm64`) | Native Assets (C99 FFI) | Requires standard C toolchain (`clang`/`gcc`) |
| **Windows** (`x64`, `arm64`) | Native Assets (C11 FFI) | Requires MSVC / Clang toolchain |
| **Web** (`dart2js`, `dart2wasm`) | WebAssembly (`assets/coffee.wasm`) | Pure `dart:js_interop`, zero JS dependencies |
| **Flutter** (Mobile, Desktop, Web) | Native Assets + WASM | Works with `package:file` (`LocalFileSystem`, `MemoryFileSystem`) |

Requires Dart SDK `^3.10.0`.

## Getting Started

Add `open_xml` to your `pubspec.yaml`:

```yaml
dependencies:
  open_xml: ^1.0.0
```

### Web & Flutter Web Setup (`coffee.wasm`)

On native platforms (`macOS`, `iOS`, `Android`, `Linux`, `Windows`), `ensureCoffeeInitialized()` is a no-op and Native Assets are loaded automatically.

On Web (`dart2js` and `dart2wasm`), `open_xml` automatically loads `coffee.wasm` on first use by checking these URLs in order:

1. `assets/coffee.wasm`
2. `assets/packages/open_xml/assets/coffee.wasm` (standard Flutter Web asset bundle path)

For Flutter Web apps, declare the package asset in your app's `pubspec.yaml` (or serve `assets/coffee.wasm` from your web root):

```yaml
flutter:
  assets:
    - packages/open_xml/assets/coffee.wasm
```

You can also initialize explicitly with a custom URL, `Uint8List`, or `ByteBuffer` (for example, from a CDN or `rootBundle.load`) before calling document APIs:

```dart
import 'package:open_xml/open_xml.dart';

Future<void> initWeb() async {
  // Auto-detects assets/coffee.wasm or assets/packages/open_xml/assets/coffee.wasm
  await ensureCoffeeInitialized();

  // Or pass a custom URL / Uint8List / ByteBuffer:
  // await ensureCoffeeInitialized('/static/coffee.wasm');
}
```

Errors from the native or WASM engine throw `CoffeeException`.

## Usage

### Word (`.docx`)

Create a simple document with styled text and hyperlinks:

```dart
import 'package:open_xml/open_xml.dart';
import 'package:file/local.dart';

Future<void> main() async {
  const fs = LocalFileSystem();
  final doc = await WordDocument.create(fs);

  // Add a paragraph with styled text
  doc.addParagraph(
    Paragraph()
      ..addRun(Run(text: 'Hello, '))
      ..addRun(Run(text: 'World!', bold: true, color: 'FF0000', fontSize: 24)),
  );

  // Add a hyperlink
  doc.addParagraph(
    Paragraph()
      ..addHyperlink(
        'Visit Pub.dev',
        'https://pub.dev',
      ),
  );

  await doc.save(fs.file('example.docx'));
}
```

### Spreadsheet (`.xlsx`)

Create a spreadsheet, add data, and use formulas:

```dart
import 'package:open_xml/open_xml.dart';
import 'package:file/local.dart';

Future<void> main() async {
  const fs = LocalFileSystem();
  final workbook = await Workbook.create(fs);
  final sheet = workbook.addSheet('Sales Report');

  // Header Row
  sheet.addRow()
    ..addCell('Product')
    ..addCell('Price')
    ..addCell('Quantity')
    ..addCell('Total');

  // Data Rows
  sheet.addRow()
    ..addCell('Apples')
    ..addCell(1.20)
    ..addCell(50)
    ..addCell('', formula: 'B2*C2');

  sheet.addRow()
    ..addCell('Oranges')
    ..addCell(0.80)
    ..addCell(100)
    ..addCell('', formula: 'B3*C3');

  await workbook.save(fs.file('sales.xlsx'));
}
```

### PowerPoint (`.pptx`)

Create a presentation with slides, text, and speaker notes:

```dart
import 'package:file/local.dart';
import 'package:open_xml/open_xml.dart';

Future<void> main() async {
  const fs = LocalFileSystem();
  final pres = await Presentation.create(fs);

  // Title Slide
  final slide = pres.addSlide();
  slide.addTitle('OpenXML for Dart');
  slide.addText('Generate PowerPoint files programmatically.');
  slide.addNote('Do not forget to mention the robust API.');

  await pres.save(fs.file('presentation.pptx'));
}
```

## CLI Commands

`open_xml` ships command-line utilities for validating, unpacking, and repacking OOXML archives:

```bash
# Validate a .docx, .xlsx, .pptx archive or unpacked directory (ISO/IEC 29500-4 XSD + OPC)
dart run open_xml:validate path/to/file.docx
dart run open_xml:validate path/to/unpacked_dir --auto-repair

# Unpack an OOXML archive into a directory (with optional DOCX run merging & redline simplification)
dart run open_xml:unpack path/to/file.docx out/unpacked
dart run open_xml:unpack path/to/file.docx out/unpacked --merge-runs false --simplify-redlines false

# Repack a directory back into a .docx, .xlsx, or .pptx archive
dart run open_xml:pack out/unpacked path/to/repacked.docx
```

## Advanced Features

### Type-Safe Slides from Templates

You can use an existing `.pptx` file as a template and generate type-safe Dart bindings for it:

```bash
dart run tool/pptx_type_generator.dart --input templates/company_theme.pptx --output lib/theme_bindings.dart --class-name ThemePresentation
```

```dart
import 'package:open_xml/open_xml.dart';
import 'lib/theme_bindings.dart';

Future<void> main() async {
  final pres = await Presentation.open(fs.file('templates/company_theme.pptx'));
  final myPres = ThemePresentation(pres);

  myPres.addTitleAndContentSlide(
    title: 'Quarterly Review'.toTextRun(),
    content: 'Revenue is up 20%'.toTextRun(),
  );

  await pres.save(fs.file('review.pptx'));
}
```

### Markdown Conversion & Data Converters

- **Markdown to Docx / PPTX**: Convert headings, lists, code blocks, and formatting into Word documents or PowerPoint slides.
- **Data Converters**: Import CSV, JSON, and SQLite query results directly into Excel worksheets (see `examples/`).

## Maintainers: Syncing Vendored `coffee`

To refresh the vendored `third_party/coffee/coffee.h` and `assets/coffee.wasm` from a sibling `../coffee` checkout (after running `make amalgamate` and `make wasm` in `../coffee`):

```bash
bash tool/sync_coffee.sh
# Or specify a custom coffee checkout path:
bash tool/sync_coffee.sh /path/to/coffee
```

## Documentation & Examples

Detailed guides and examples are available in the repository:

- [Core Concepts](https://github.com/rodydavis/open_xml/blob/main/docs/open_xml_core.md)
- [Word Documents (.docx)](https://github.com/rodydavis/open_xml/blob/main/docs/open_xml_docx.md)
- [Spreadsheets (.xlsx)](https://github.com/rodydavis/open_xml/blob/main/docs/open_xml_xlsx.md)
- [Presentations (.pptx)](https://github.com/rodydavis/open_xml/blob/main/docs/open_xml_pptx.md)
- [AI Agent Skills](https://github.com/rodydavis/open_xml/tree/main/skills) (`npx skills add rodydavis/open_xml`)
