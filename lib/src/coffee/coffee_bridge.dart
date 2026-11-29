// SPDX-License-Identifier: Apache-2.0
// Conditional Native (FFI) vs Web (WASM) entry point for vendored coffee.

export 'coffee_types.dart';
export 'coffee_bridge_native.dart'
    if (dart.library.js_interop) 'coffee_bridge_web.dart';
