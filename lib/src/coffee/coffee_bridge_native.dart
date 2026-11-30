// SPDX-License-Identifier: Apache-2.0
// Native FFI implementation of the internal coffee bridge.

export 'coffee_native_docx.dart' show CoffeeDocx;
export 'coffee_native_pkg.dart'
    show CoffeePackage, CoffeeValidator, CoffeeZipBuilder, CoffeeZipReader;
export 'coffee_native_pptx.dart' show CoffeePptx;
export 'coffee_native_xlsx.dart' show CoffeeXlsx;

/// No-op on Native platforms (Native Assets library loads on demand).
Future<void> ensureCoffeeInitialized([Object? wasmSource]) async {}
