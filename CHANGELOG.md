## 1.0.0

### Highlights

- **Native & WebAssembly `coffee` engine**: Migrated the internal OOXML engine to vendored [`coffee`](https://github.com/rodydavis/coffee) — compiled via Dart Native Assets (`hook/build.dart`, ISO C99) on macOS, iOS, Android (16 KB ELF), Linux, and Windows, and executed via `assets/coffee.wasm` (`dart:js_interop`) on Web (`dart2js` / `dart2wasm`).
- **Full ISO/IEC 29500-4 validation**: `validateBytes`, `validateDirectory`, and `dart run open_xml:validate` now run `coffee`'s table-driven XSD + OPC validator across `.docx`, `.xlsx`, and `.pptx` packages.
- **Web / Flutter Web initialization API**: Exported `ensureCoffeeInitialized([wasmSource])` and `CoffeeException` from `package:open_xml/open_xml.dart` for explicit or automatic `assets/coffee.wasm` loading on Web.
- **Massive footprint & dependency reduction**: Removed ~253k LOC of generated `*.g.dart` schema bindings and tests; dropped `archive`, `xml`, `code_builder`, `dart_style`, and `recase` dependencies.

### Breaking Changes

- Removed the `package:xml` re-export from `package:open_xml/open_xml.dart`.
- Removed `build(XmlBuilder)` / `fromXml` methods from high-level model classes.
- Removed direct `*.g.dart` generated schema imports under `lib/src/generated/`.
- Replaced 9 leaked XSD-generated `P_ST_*` / `D_ST_*` enums with clean idiomatic Dart enums (`SlideTransitionSpeed`, `TransitionSideDirection`, `TransitionCornerDirection`, `TransitionInOutDirection`, `TransitionDirection`, `TlTriggerEvent`, `PresetColorVal`, `SystemColorVal`, `TextPresetTextShape`) along with `@Deprecated` compatibility typedefs.
- Raised minimum Dart SDK constraint to `^3.10.0` (for Native Assets / `hooks` + `code_assets`).

## 0.3.2

- Fix PowerPoint on Windows "needs to repair" errors by emitting valid OOXML in `slideLayout1.xml` (`<a:xfrm>` in `<p:grpSpPr>`, `type="blank" preserve="1"`, `<p:clrMapOvr>`), `slideMaster1.xml` (`<a:effectLst/>` in `<p:bgPr>`, remove macOS-proprietary `ma14:wrappingTextBoxFlag`), slide backgrounds (`<a:effectLst/>` in `<p:bgPr>`), `docProps/core.xml` (W3CDTF UTC timestamps), and `docProps/app.xml` (PowerPoint extended properties)
- Expand `validateDirectory` to validate slides, slide layouts, slide masters, notes, themes, table styles, core properties, and PresentationML structural invariants
- Add `align`, `verticalAlign`, and `fontFamily` support to `Slide.addTextBox`

## 0.3.1

- Migrate synchronous `pkg:file` operations to asynchronous ones to support web export in `WebFileSystem`
- Fix "Unsupported operation: Sync list not supported" error on web platform

## 0.3.0

- Migrate file system dependencies from `dart:io` to `pkg:file` for cross-platform compatibility (Web/Flutter)
- Refactor presentation generation logic into modular generators
- Remove old third-party validator submodule
- Fix MacOS Preview (Quick Look) for pptx files
- Add AI agent skills and generated exhaustive markdown documentation

## 0.2.0

- Add close to high level APIs
- Fix preview in quick look for pptx

## 0.1.0

- Add pptx parser and exporter
- Add xlsx parser and exporter
- Add docx parser and exporter
