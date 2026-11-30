// SPDX-License-Identifier: Apache-2.0
// Web (WASM) wrappers for CoffeePackage (OPC) and CoffeeValidator.

import 'dart:js_interop';
import 'dart:typed_data';

import 'coffee_types.dart';
import 'coffee_web_runtime.dart';

/// Web OPC ZIP package wrapper backed by `coffee_pkg_ffi_*` WASM exports.
class CoffeePackage {
  int _handle;
  CoffeePackage._(this._handle);

  int get _ptr {
    if (_handle == 0) {
      throw const CoffeeException(-1, 'CoffeePackage is closed');
    }
    return _handle;
  }

  static CoffeePackage createBlank() => webAbi.withScope((s) {
        final out = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt('coffee_pkg_ffi_create_blank', [out.toJS]),
          'pkg.createBlank',
        );
        return CoffeePackage._(webAbi.rt.readU32(out));
      });

  static CoffeePackage openMem(Uint8List bytes) => webAbi.withScope((s) {
        final out = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_pkg_ffi_open_mem',
            [s.bytesPtr(bytes), bytes.length.toJS, out.toJS],
          ),
          'pkg.openMem',
        );
        return CoffeePackage._(webAbi.rt.readU32(out));
      });

  Uint8List saveMem() => webAbi.withScope((s) {
        final outData = s.zeroU32();
        final outSize = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt(
              'coffee_pkg_ffi_save_mem', [_ptr.toJS, outData.toJS, outSize.toJS]),
          'pkg.saveMem',
        );
        return webAbi.takeBytes(
          webAbi.rt.readU32(outData),
          webAbi.rt.readU32(outSize),
          'coffee_pkg_ffi_mem_free',
        );
      });

  int get partCount => webAbi.callU32('coffee_pkg_ffi_part_count', [_ptr.toJS]);

  String partPathAt(int index) => webAbi.withScope((s) {
        final out = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt(
              'coffee_pkg_ffi_part_path_at', [_ptr.toJS, index.toJS, out.toJS]),
          'pkg.partPathAt',
        );
        return webAbi.takeString(
            webAbi.rt.readU32(out), 'coffee_pkg_ffi_str_free');
      });

  List<String> get partPaths =>
      List<String>.generate(partCount, partPathAt, growable: false);

  bool hasPart(String partName) => webAbi.withScope((s) =>
      webAbi.callInt('coffee_pkg_ffi_has_part', [_ptr.toJS, s.str(partName)]) !=
      0);

  Uint8List readPart(String partName) => webAbi.withScope((s) {
        final outData = s.zeroU32();
        final outSize = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_pkg_ffi_read_part',
            [_ptr.toJS, s.str(partName), outData.toJS, outSize.toJS],
          ),
          'pkg.readPart',
        );
        return webAbi.takeBytes(
          webAbi.rt.readU32(outData),
          webAbi.rt.readU32(outSize),
          'coffee_pkg_ffi_mem_free',
        );
      });

  void putPart(String partName, String contentType, Uint8List data) =>
      webAbi.withScope((s) {
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_pkg_ffi_put_part',
            [
              _ptr.toJS,
              s.str(partName),
              s.str(contentType),
              s.bytesPtr(data),
              data.length.toJS,
            ],
          ),
          'pkg.putPart',
        );
      });

  void removePart(String partName) => webAbi.withScope((s) {
        checkCoffeeStatus(
          webAbi.callInt(
              'coffee_pkg_ffi_remove_part', [_ptr.toJS, s.str(partName)]),
          'pkg.removePart',
        );
      });

  int cleanUnusedParts() => webAbi.withScope((s) {
        final out = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt(
              'coffee_pkg_ffi_clean_unused_parts', [_ptr.toJS, out.toJS]),
          'pkg.cleanUnusedParts',
        );
        return webAbi.rt.readU32(out);
      });

  void close() {
    if (_handle != 0) {
      webAbi.callVoid('coffee_pkg_ffi_close', [_handle.toJS]);
      _handle = 0;
    }
  }
}

/// Web OOXML validator backed by `coffee_val_ffi_validate_mem_json`.
class CoffeeValidator {
  CoffeeValidator._();

  static CoffeeValidationReport validateMem(Uint8List bytes, {int flags = 0}) =>
      webAbi.withScope((s) {
        final outJson = s.zeroU32();
        final outLen = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_val_ffi_validate_mem_json',
            [
              s.bytesPtr(bytes),
              bytes.length.toJS,
              flags.toJS,
              outJson.toJS,
              outLen.toJS,
            ],
          ),
          'validator.validateMem',
        );
        final jsonStr = webAbi.takeString(
            webAbi.rt.readU32(outJson), 'coffee_val_ffi_str_free');
        return CoffeeValidationReport.fromJsonString(jsonStr);
      });
}

/// Web raw ZIP archive builder backed by `coffee_zip_ffi_*` WASM exports.
class CoffeeZipBuilder {
  int _handle;
  CoffeeZipBuilder._(this._handle);

  int get _ptr {
    if (_handle == 0) {
      throw const CoffeeException(-1, 'CoffeeZipBuilder is closed');
    }
    return _handle;
  }

  /// Creates an empty in-memory raw ZIP archive builder.
  factory CoffeeZipBuilder() {
    final h = webAbi.callU32('coffee_zip_ffi_builder_new', const []);
    if (h == 0) {
      throw const CoffeeException(-2, 'zip.builderNew failed');
    }
    return CoffeeZipBuilder._(h);
  }

  /// Adds an arbitrary archive entry compressed with DEFLATE.
  void addEntry(String path, Uint8List bytes) => webAbi.withScope((s) {
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_zip_ffi_builder_add',
            [_ptr.toJS, s.str(path), s.bytesPtr(bytes), bytes.length.toJS],
          ),
          'zip.addEntry',
        );
      });

  /// Finalizes the ZIP archive and returns its owned bytes.
  Uint8List finish() => webAbi.withScope((s) {
        final outData = s.zeroU32();
        final outSize = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_zip_ffi_builder_finish',
            [_ptr.toJS, outData.toJS, outSize.toJS],
          ),
          'zip.finish',
        );
        return webAbi.takeBytes(
          webAbi.rt.readU32(outData),
          webAbi.rt.readU32(outSize),
          'coffee_zip_ffi_mem_free',
        );
      });

  void close() {
    if (_handle != 0) {
      webAbi.callVoid('coffee_zip_ffi_builder_free', [_handle.toJS]);
      _handle = 0;
    }
  }
}
