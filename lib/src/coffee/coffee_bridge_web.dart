// SPDX-License-Identifier: Apache-2.0
// Web (WASM) implementation of the internal coffee bridge.

import 'coffee_web_runtime.dart';

export 'coffee_web_docx.dart' show CoffeeDocx;
export 'coffee_web_pkg.dart'
    show CoffeePackage, CoffeeValidator, CoffeeZipBuilder, CoffeeZipReader;
export 'coffee_web_pptx.dart' show CoffeePptx;
export 'coffee_web_xlsx.dart' show CoffeeXlsx;

/// Lazily instantiates `coffee.wasm` on Web platforms.
Future<void> ensureCoffeeInitialized([Object? wasmSource]) =>
    initWebCoffee(wasmSource);
