// SPDX-License-Identifier: Apache-2.0
// Native FFI wrappers for CoffeePackage (OPC) and CoffeeValidator.

import 'dart:ffi';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import 'coffee_native_lib.dart';
import 'coffee_types.dart';

final class _PkgFns {
  final FreeMemDart memFree =
      coffeeLib.lookupFunction<FreeMemC, FreeMemDart>('coffee_pkg_ffi_mem_free');
  final FreeStrDart strFree =
      coffeeLib.lookupFunction<FreeStrC, FreeStrDart>('coffee_pkg_ffi_str_free');
  final int Function(Pointer<Pointer<Void>>) createBlank = coffeeLib
      .lookupFunction<Int Function(Pointer<Pointer<Void>>),
          int Function(Pointer<Pointer<Void>>)>('coffee_pkg_ffi_create_blank');
  final int Function(Pointer<Void>, int, Pointer<Pointer<Void>>) openMem =
      coffeeLib.lookupFunction<
          Int Function(Pointer<Void>, Size, Pointer<Pointer<Void>>),
          int Function(Pointer<Void>, int, Pointer<Pointer<Void>>)>(
          'coffee_pkg_ffi_open_mem');
  final int Function(Pointer<Void>, Pointer<Pointer<Uint8>>, Pointer<Size>)
      saveMem = coffeeLib.lookupFunction<
          Int Function(Pointer<Void>, Pointer<Pointer<Uint8>>, Pointer<Size>),
          int Function(Pointer<Void>, Pointer<Pointer<Uint8>>, Pointer<Size>)>(
          'coffee_pkg_ffi_save_mem');
  final void Function(Pointer<Void>) close = coffeeLib.lookupFunction<
      Void Function(Pointer<Void>),
      void Function(Pointer<Void>)>('coffee_pkg_ffi_close');
  final int Function(Pointer<Void>) partCount = coffeeLib.lookupFunction<
      Size Function(Pointer<Void>),
      int Function(Pointer<Void>)>('coffee_pkg_ffi_part_count');
  final int Function(Pointer<Void>, int, Pointer<Pointer<Utf8>>) partPathAt =
      coffeeLib.lookupFunction<
          Int Function(Pointer<Void>, Size, Pointer<Pointer<Utf8>>),
          int Function(Pointer<Void>, int, Pointer<Pointer<Utf8>>)>(
          'coffee_pkg_ffi_part_path_at');
  final int Function(Pointer<Void>, Pointer<Utf8>) hasPart =
      coffeeLib.lookupFunction<Int Function(Pointer<Void>, Pointer<Utf8>),
          int Function(Pointer<Void>, Pointer<Utf8>)>('coffee_pkg_ffi_has_part');
  final int Function(
      Pointer<Void>,
      Pointer<Utf8>,
      Pointer<Pointer<Uint8>>,
      Pointer<Size>) readPart = coffeeLib.lookupFunction<
      Int Function(
          Pointer<Void>, Pointer<Utf8>, Pointer<Pointer<Uint8>>, Pointer<Size>),
      int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Pointer<Uint8>>,
          Pointer<Size>)>('coffee_pkg_ffi_read_part');
  final int Function(
      Pointer<Void>,
      Pointer<Utf8>,
      Pointer<Utf8>,
      Pointer<Void>,
      int) putPart = coffeeLib.lookupFunction<
      Int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Utf8>, Pointer<Void>,
          Size),
      int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Utf8>, Pointer<Void>,
          int)>('coffee_pkg_ffi_put_part');
  final int Function(Pointer<Void>, Pointer<Utf8>) removePart = coffeeLib
      .lookupFunction<Int Function(Pointer<Void>, Pointer<Utf8>),
          int Function(Pointer<Void>, Pointer<Utf8>)>(
          'coffee_pkg_ffi_remove_part');
  final int Function(Pointer<Void>, Pointer<Size>) cleanUnusedParts =
      coffeeLib.lookupFunction<Int Function(Pointer<Void>, Pointer<Size>),
          int Function(Pointer<Void>, Pointer<Size>)>(
          'coffee_pkg_ffi_clean_unused_parts');
  final int Function(
      Pointer<Void>,
      int,
      int,
      Pointer<Pointer<Utf8>>,
      Pointer<Size>) validateMemJson = coffeeLib.lookupFunction<
      Int Function(
          Pointer<Void>, Size, Uint32, Pointer<Pointer<Utf8>>, Pointer<Size>),
      int Function(Pointer<Void>, int, int, Pointer<Pointer<Utf8>>,
          Pointer<Size>)>('coffee_val_ffi_validate_mem_json');
  final FreeStrDart valStrFree =
      coffeeLib.lookupFunction<FreeStrC, FreeStrDart>('coffee_val_ffi_str_free');
  final Pointer<Void> Function() zipNew = coffeeLib.lookupFunction<
      Pointer<Void> Function(),
      Pointer<Void> Function()>('coffee_zip_ffi_builder_new');
  final int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Void>, int) zipAdd =
      coffeeLib.lookupFunction<
          Int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Void>, Size),
          int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Void>, int)>(
          'coffee_zip_ffi_builder_add');
  final int Function(Pointer<Void>, Pointer<Pointer<Uint8>>, Pointer<Size>)
      zipFinish = coffeeLib.lookupFunction<
          Int Function(Pointer<Void>, Pointer<Pointer<Uint8>>, Pointer<Size>),
          int Function(Pointer<Void>, Pointer<Pointer<Uint8>>, Pointer<Size>)>(
          'coffee_zip_ffi_builder_finish');
  final void Function(Pointer<Void>) zipFree = coffeeLib.lookupFunction<
      Void Function(Pointer<Void>),
      void Function(Pointer<Void>)>('coffee_zip_ffi_builder_free');
  final FreeMemDart zipMemFree =
      coffeeLib.lookupFunction<FreeMemC, FreeMemDart>('coffee_zip_ffi_mem_free');
  final FreeStrDart zipStrFree =
      coffeeLib.lookupFunction<FreeStrC, FreeStrDart>('coffee_zip_ffi_str_free');
  final Pointer<Void> Function(Pointer<Void>, int) zipReaderOpen =
      coffeeLib.lookupFunction<
          Pointer<Void> Function(Pointer<Void>, Size),
          Pointer<Void> Function(Pointer<Void>, int)>(
          'coffee_zip_ffi_reader_open');
  final int Function(Pointer<Void>) zipReaderCount = coffeeLib.lookupFunction<
      Size Function(Pointer<Void>),
      int Function(Pointer<Void>)>('coffee_zip_ffi_reader_count');
  final int Function(Pointer<Void>, int, Pointer<Pointer<Utf8>>)
      zipReaderEntryName = coffeeLib.lookupFunction<
          Int Function(Pointer<Void>, Size, Pointer<Pointer<Utf8>>),
          int Function(Pointer<Void>, int, Pointer<Pointer<Utf8>>)>(
          'coffee_zip_ffi_reader_entry_name');
  final int Function(Pointer<Void>, int, Pointer<Pointer<Uint8>>, Pointer<Size>)
      zipReaderEntryRead = coffeeLib.lookupFunction<
          Int Function(
              Pointer<Void>, Size, Pointer<Pointer<Uint8>>, Pointer<Size>),
          int Function(
              Pointer<Void>, int, Pointer<Pointer<Uint8>>, Pointer<Size>)>(
          'coffee_zip_ffi_reader_entry_read');
  final void Function(Pointer<Void>) zipReaderClose = coffeeLib.lookupFunction<
      Void Function(Pointer<Void>),
      void Function(Pointer<Void>)>('coffee_zip_ffi_reader_close');
}

final _pkgFns = _PkgFns();

/// Native OPC ZIP package wrapper backed by `coffee_pkg_ffi_*`.
class CoffeePackage {
  static final Finalizer<Pointer<Void>> _finalizer = Finalizer((handle) {
    if (handle != nullptr) {
      _pkgFns.close(handle);
    }
  });

  Pointer<Void> _handle;
  CoffeePackage._(this._handle) {
    _finalizer.attach(this, _handle, detach: this);
  }

  Pointer<Void> get _ptr {
    if (_handle == nullptr) {
      throw const CoffeeException(-1, 'CoffeePackage is closed');
    }
    return _handle;
  }

  /// Creates an empty blank OPC package.
  static CoffeePackage createBlank() => using((arena) {
        final out = arena<Pointer<Void>>();
        checkCoffeeStatus(_pkgFns.createBlank(out), 'pkg.createBlank');
        return CoffeePackage._(out.value);
      });

  /// Opens an existing OOXML/OPC package from memory bytes.
  static CoffeePackage openMem(Uint8List bytes) => using((arena) {
        final buf = copyBytesToArena(arena, bytes);
        final out = arena<Pointer<Void>>();
        checkCoffeeStatus(
          _pkgFns.openMem(buf.cast<Void>(), bytes.length, out),
          'pkg.openMem',
        );
        return CoffeePackage._(out.value);
      });

  /// Serializes the package back to ZIP bytes.
  Uint8List saveMem() => using((arena) {
        final outData = arena<Pointer<Uint8>>();
        final outSize = arena<Size>();
        checkCoffeeStatus(
            _pkgFns.saveMem(_ptr, outData, outSize), 'pkg.saveMem');
        return takeNativeBytes(outData.value, outSize.value, _pkgFns.memFree);
      });

  int get partCount => _pkgFns.partCount(_ptr);

  String partPathAt(int index) => using((arena) {
        final outPath = arena<Pointer<Utf8>>();
        checkCoffeeStatus(
            _pkgFns.partPathAt(_ptr, index, outPath), 'pkg.partPathAt');
        return takeNativeString(outPath.value, _pkgFns.strFree);
      });

  List<String> get partPaths =>
      List<String>.generate(partCount, partPathAt, growable: false);

  bool hasPart(String partName) => using((arena) {
        final namePtr = partName.toNativeUtf8(allocator: arena);
        return _pkgFns.hasPart(_ptr, namePtr) != 0;
      });

  Uint8List readPart(String partName) => using((arena) {
        final namePtr = partName.toNativeUtf8(allocator: arena);
        final outData = arena<Pointer<Uint8>>();
        final outSize = arena<Size>();
        checkCoffeeStatus(
          _pkgFns.readPart(_ptr, namePtr, outData, outSize),
          'pkg.readPart',
        );
        return takeNativeBytes(outData.value, outSize.value, _pkgFns.memFree);
      });

  void putPart(String partName, String contentType, Uint8List data) =>
      using((arena) {
        final namePtr = partName.toNativeUtf8(allocator: arena);
        final ctPtr = contentType.toNativeUtf8(allocator: arena);
        final buf = copyBytesToArena(arena, data);
        checkCoffeeStatus(
          _pkgFns.putPart(_ptr, namePtr, ctPtr, buf.cast<Void>(), data.length),
          'pkg.putPart',
        );
      });

  void removePart(String partName) => using((arena) {
        final namePtr = partName.toNativeUtf8(allocator: arena);
        checkCoffeeStatus(_pkgFns.removePart(_ptr, namePtr), 'pkg.removePart');
      });

  int cleanUnusedParts() => using((arena) {
        final outRemoved = arena<Size>();
        checkCoffeeStatus(
          _pkgFns.cleanUnusedParts(_ptr, outRemoved),
          'pkg.cleanUnusedParts',
        );
        return outRemoved.value;
      });

  void close() {
    if (_handle != nullptr) {
      _finalizer.detach(this);
      _pkgFns.close(_handle);
      _handle = nullptr;
    }
  }
}

/// Native OOXML validator backed by `coffee_val_ffi_validate_mem_json`.
class CoffeeValidator {
  CoffeeValidator._();

  static CoffeeValidationReport validateMem(Uint8List bytes, {int flags = 0}) =>
      using((arena) {
        final buf = copyBytesToArena(arena, bytes);
        final outJson = arena<Pointer<Utf8>>();
        final outLen = arena<Size>();
        checkCoffeeStatus(
          _pkgFns.validateMemJson(
            buf.cast<Void>(),
            bytes.length,
            flags,
            outJson,
            outLen,
          ),
          'validator.validateMem',
        );
        final jsonStr = takeNativeString(outJson.value, _pkgFns.valStrFree);
        return CoffeeValidationReport.fromJsonString(jsonStr);
      });
}

/// Native raw ZIP archive builder backed by `coffee_zip_ffi_*`.
class CoffeeZipBuilder {
  static final Finalizer<Pointer<Void>> _finalizer = Finalizer((handle) {
    if (handle != nullptr) {
      _pkgFns.zipFree(handle);
    }
  });

  Pointer<Void> _handle;
  CoffeeZipBuilder._(this._handle) {
    _finalizer.attach(this, _handle, detach: this);
  }

  Pointer<Void> get _ptr {
    if (_handle == nullptr) {
      throw const CoffeeException(-1, 'CoffeeZipBuilder is closed');
    }
    return _handle;
  }

  /// Creates an empty in-memory raw ZIP archive builder.
  factory CoffeeZipBuilder() {
    final h = _pkgFns.zipNew();
    if (h == nullptr) {
      throw const CoffeeException(-2, 'zip.builderNew failed');
    }
    return CoffeeZipBuilder._(h);
  }

  /// Adds an arbitrary archive entry compressed with DEFLATE.
  void addEntry(String path, Uint8List bytes) => using((arena) {
        final pathPtr = path.toNativeUtf8(allocator: arena);
        final buf = copyBytesToArena(arena, bytes);
        checkCoffeeStatus(
          _pkgFns.zipAdd(_ptr, pathPtr, buf.cast<Void>(), bytes.length),
          'zip.addEntry',
        );
      });

  /// Finalizes the ZIP archive and returns its owned bytes.
  Uint8List finish() => using((arena) {
        final outData = arena<Pointer<Uint8>>();
        final outSize = arena<Size>();
        checkCoffeeStatus(
          _pkgFns.zipFinish(_ptr, outData, outSize),
          'zip.finish',
        );
        return takeNativeBytes(outData.value, outSize.value, _pkgFns.zipMemFree);
      });

  void close() {
    if (_handle != nullptr) {
      _finalizer.detach(this);
      _pkgFns.zipFree(_handle);
      _handle = nullptr;
    }
  }
}

final class _ZipReaderToken {
  final Pointer<Void> handle;
  final Pointer<Uint8> buf;
  const _ZipReaderToken(this.handle, this.buf);
}

/// Native raw ZIP archive reader backed by `coffee_zip_ffi_reader_*`.
class CoffeeZipReader {
  static final Finalizer<_ZipReaderToken> _finalizer = Finalizer((token) {
    if (token.handle != nullptr) {
      _pkgFns.zipReaderClose(token.handle);
    }
    if (token.buf != nullptr) {
      calloc.free(token.buf);
    }
  });

  Pointer<Void> _handle;
  Pointer<Uint8> _buf;
  CoffeeZipReader._(this._handle, this._buf) {
    _finalizer.attach(this, _ZipReaderToken(_handle, _buf), detach: this);
  }

  Pointer<Void> get _ptr {
    if (_handle == nullptr) {
      throw const CoffeeException(-1, 'CoffeeZipReader is closed');
    }
    return _handle;
  }

  /// Opens an in-memory raw ZIP archive for entry enumeration and extraction.
  static CoffeeZipReader openMem(Uint8List bytes) {
    final cap = bytes.isEmpty ? 1 : bytes.length;
    final buf = calloc<Uint8>(cap);
    if (bytes.isNotEmpty) {
      buf.asTypedList(bytes.length).setAll(0, bytes);
    }
    final h = _pkgFns.zipReaderOpen(buf.cast<Void>(), bytes.length);
    if (h == nullptr) {
      calloc.free(buf);
      throw const CoffeeException(-2, 'zip.readerOpen failed');
    }
    return CoffeeZipReader._(h, buf);
  }

  int get entryCount => _pkgFns.zipReaderCount(_ptr);

  String entryName(int index) => using((arena) {
        final outName = arena<Pointer<Utf8>>();
        checkCoffeeStatus(
          _pkgFns.zipReaderEntryName(_ptr, index, outName),
          'zip.entryName',
        );
        return takeNativeString(outName.value, _pkgFns.zipStrFree);
      });

  Uint8List readEntry(int index) => using((arena) {
        final outData = arena<Pointer<Uint8>>();
        final outSize = arena<Size>();
        checkCoffeeStatus(
          _pkgFns.zipReaderEntryRead(_ptr, index, outData, outSize),
          'zip.readEntry',
        );
        return takeNativeBytes(outData.value, outSize.value, _pkgFns.zipMemFree);
      });

  List<String> get entryNames =>
      List<String>.generate(entryCount, entryName, growable: false);

  void close() {
    if (_handle != nullptr) {
      _finalizer.detach(this);
      _pkgFns.zipReaderClose(_handle);
      _handle = nullptr;
    }
    if (_buf != nullptr) {
      calloc.free(_buf);
      _buf = nullptr;
    }
  }
}
