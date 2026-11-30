// SPDX-License-Identifier: Apache-2.0
// Shared Native DynamicLibrary singleton and FFI memory/string helpers.

import 'dart:convert';
import 'dart:ffi';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import 'coffee_native_asset.dart';

DynamicLibrary? _cachedLib;

/// Returns the singleton native `coffee` [DynamicLibrary].
DynamicLibrary get coffeeLib => _cachedLib ??= openCoffeeNativeLibrary();

typedef FreeMemC = Void Function(Pointer<Void>, Size);
typedef FreeMemDart = void Function(Pointer<Void>, int);
typedef FreeStrC = Void Function(Pointer<Utf8>);
typedef FreeStrDart = void Function(Pointer<Utf8>);

/// Allocates a native byte buffer copy of [bytes] in [arena].
Pointer<Uint8> copyBytesToArena(Arena arena, Uint8List bytes) {
  final cap = bytes.isEmpty ? 1 : bytes.length;
  final ptr = arena<Uint8>(cap);
  if (bytes.isNotEmpty) {
    ptr.asTypedList(bytes.length).setAll(0, bytes);
  }
  return ptr;
}

/// Copies a native byte buffer to a Dart [Uint8List] and frees it via [freeFn].
Uint8List takeNativeBytes(
  Pointer<Uint8> ptr,
  int size,
  FreeMemDart freeFn,
) {
  if (ptr == nullptr) return Uint8List(0);
  try {
    if (size <= 0) return Uint8List(0);
    return Uint8List.fromList(ptr.asTypedList(size));
  } finally {
    freeFn(ptr.cast<Void>(), size);
  }
}

/// Decodes a NUL-terminated native UTF-8 string with `allowMalformed: true`.
String decodeNativeUtf8(Pointer<Utf8> ptr) {
  final len = ptr.length;
  if (len == 0) return '';
  return utf8.decode(ptr.cast<Uint8>().asTypedList(len), allowMalformed: true);
}

/// Reads an owned C UTF-8 string and frees it via [freeFn].
String takeNativeString(Pointer<Utf8> ptr, FreeStrDart freeFn) {
  if (ptr == nullptr) return '';
  try {
    return decodeNativeUtf8(ptr);
  } finally {
    freeFn(ptr);
  }
}

/// Reads a nullable owned C UTF-8 string and frees it via [freeFn].
String? takeNullableNativeString(Pointer<Utf8> ptr, FreeStrDart freeFn) {
  if (ptr == nullptr) return null;
  try {
    return decodeNativeUtf8(ptr);
  } finally {
    freeFn(ptr);
  }
}

/// Allocates an optional UTF-8 C string in [arena] (returns `nullptr` if null).
Pointer<Utf8> optUtf8(Arena arena, String? value) =>
    value == null ? nullptr : value.toNativeUtf8(allocator: arena);
