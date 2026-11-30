// SPDX-License-Identifier: Apache-2.0
// Web (WASM) wrappers for CoffeePackage (OPC) and CoffeeValidator.

import 'dart:js_interop';
import 'dart:typed_data';

import 'coffee_types.dart';
import 'coffee_web_runtime.dart';

/// Web OPC ZIP package wrapper backed by `coffee_pkg_ffi_*` WASM exports.
class CoffeePackage {
  static final Finalizer<int> _finalizer = Finalizer((handle) {
    if (handle != 0) {
      webAbi.callVoid('coffee_pkg_ffi_close', [handle.toJS]);
    }
  });

  int _handle;
  CoffeePackage._(this._handle) {
    _finalizer.attach(this, _handle, detach: this);
  }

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
      _finalizer.detach(this);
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
  static final Finalizer<int> _finalizer = Finalizer((handle) {
    if (handle != 0) {
      webAbi.callVoid('coffee_zip_ffi_builder_free', [handle.toJS]);
    }
  });

  int _handle;
  CoffeeZipBuilder._(this._handle) {
    _finalizer.attach(this, _handle, detach: this);
  }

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
      _finalizer.detach(this);
      webAbi.callVoid('coffee_zip_ffi_builder_free', [_handle.toJS]);
      _handle = 0;
    }
  }
}

final class _WebZipReaderToken {
  final int handle;
  final int bufPtr;
  final int bufCap;
  const _WebZipReaderToken(this.handle, this.bufPtr, this.bufCap);
}

/// Web raw ZIP archive reader backed by `coffee_zip_ffi_reader_*` WASM exports.
class CoffeeZipReader {
  static final Finalizer<_WebZipReaderToken> _finalizer = Finalizer((token) {
    if (token.handle != 0) {
      webAbi.callVoid('coffee_zip_ffi_reader_close', [token.handle.toJS]);
    }
    if (token.bufPtr != 0) {
      webAbi.rt.free(token.bufPtr, token.bufCap);
    }
  });

  int _handle;
  int _bufPtr;
  int _bufCap;
  CoffeeZipReader._(this._handle, this._bufPtr, this._bufCap) {
    _finalizer.attach(
      this,
      _WebZipReaderToken(_handle, _bufPtr, _bufCap),
      detach: this,
    );
  }

  int get _ptr {
    if (_handle == 0) {
      throw const CoffeeException(-1, 'CoffeeZipReader is closed');
    }
    return _handle;
  }

  /// Opens an in-memory raw ZIP archive for entry enumeration and extraction.
  static CoffeeZipReader openMem(Uint8List bytes) {
    final cap = bytes.isEmpty ? 1 : bytes.length;
    final bufPtr = webAbi.rt.writeBytes(bytes);
    final h = webAbi.callU32(
      'coffee_zip_ffi_reader_open',
      [bufPtr.toJS, bytes.length.toJS],
    );
    if (h == 0) {
      webAbi.rt.free(bufPtr, cap);
      throw const CoffeeException(-2, 'zip.readerOpen failed');
    }
    return CoffeeZipReader._(h, bufPtr, cap);
  }

  int get entryCount =>
      webAbi.callU32('coffee_zip_ffi_reader_count', [_ptr.toJS]);

  String entryName(int index) => webAbi.withScope((s) {
        final outName = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_zip_ffi_reader_entry_name',
            [_ptr.toJS, index.toJS, outName.toJS],
          ),
          'zip.entryName',
        );
        return webAbi.takeString(
          webAbi.rt.readU32(outName),
          'coffee_zip_ffi_str_free',
        );
      });

  Uint8List readEntry(int index) => webAbi.withScope((s) {
        final outData = s.zeroU32();
        final outSize = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_zip_ffi_reader_entry_read',
            [_ptr.toJS, index.toJS, outData.toJS, outSize.toJS],
          ),
          'zip.readEntry',
        );
        return webAbi.takeBytes(
          webAbi.rt.readU32(outData),
          webAbi.rt.readU32(outSize),
          'coffee_zip_ffi_mem_free',
        );
      });

  List<String> get entryNames =>
      List<String>.generate(entryCount, entryName, growable: false);

  void close() {
    if (_handle != 0) {
      _finalizer.detach(this);
      webAbi.callVoid('coffee_zip_ffi_reader_close', [_handle.toJS]);
      _handle = 0;
    }
    if (_bufPtr != 0) {
      webAbi.rt.free(_bufPtr, _bufCap);
      _bufPtr = 0;
      _bufCap = 0;
    }
  }
}
