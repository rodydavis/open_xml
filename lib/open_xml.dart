/// Support for Open XML (OOXML) formatted documents.
///
/// Powered by the vendored ISO C99 `coffee` engine (Native Assets FFI on
/// mobile/desktop and WebAssembly on Web).
library;

export 'src/coffee/coffee_bridge.dart'
    show CoffeeException, ensureCoffeeInitialized;
export 'src/word/document.dart';
export 'src/word/paragraph.dart';
export 'src/word/run.dart';
export 'src/spreadsheet/workbook.dart';
export 'src/spreadsheet/worksheet.dart';
export 'src/spreadsheet/row.dart';
export 'src/presentation/presentation.dart';
export 'src/presentation/slide.dart';
export 'src/shared/comment.dart';
export 'src/shared/colors.dart';
export 'src/shared/enums.dart';
export 'src/validate/validate.dart';
