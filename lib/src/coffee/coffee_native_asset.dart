// SPDX-License-Identifier: Apache-2.0
// Dart Native Assets hook binding and POSIX dladdr / Win32 module resolver.

import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

typedef _DlAddrC = Int Function(Pointer<Void>, Pointer<Pointer<Char>>);
typedef _DlAddrDart = int Function(Pointer<Void>, Pointer<Pointer<Char>>);

typedef _GetModuleHandleExWC = Int32 Function(
  Uint32,
  Pointer<Void>,
  Pointer<Pointer<Void>>,
);
typedef _GetModuleHandleExWDart = int Function(
  int,
  Pointer<Void>,
  Pointer<Pointer<Void>>,
);

typedef _GetModuleFileNameWC = Uint32 Function(
  Pointer<Void>,
  Pointer<Uint16>,
  Uint32,
);
typedef _GetModuleFileNameWDart = int Function(
  Pointer<Void>,
  Pointer<Uint16>,
  int,
);

@Native<Uint32 Function()>(
  symbol: 'coffee_ffi_abi_version',
  assetId: 'package:open_xml/src/coffee/coffee_native_asset.dart',
)
external int coffeeAssetAbiVersion();

String _readCStringPtr(Pointer<Char> ptr) {
  final u8 = ptr.cast<Uint8>();
  var len = 0;
  while (u8[len] != 0) {
    len++;
  }
  return len == 0
      ? ''
      : utf8.decode(u8.asTypedList(len), allowMalformed: true);
}

Pointer<Void> _mallocZeroPtrs(int count) {
  final proc = DynamicLibrary.process();
  final callocFn = proc.lookupFunction<
      Pointer<Void> Function(Size, Size),
      Pointer<Void> Function(int, int)>('calloc');
  return callocFn(count, sizeOf<Pointer<Void>>());
}

void _freeSysPtr(Pointer<Void> p) {
  final proc = DynamicLibrary.process();
  final freeFn = proc.lookupFunction<
      Void Function(Pointer<Void>),
      void Function(Pointer<Void>)>('free');
  freeFn(p);
}

String? _dladdrPath(Pointer<Void> addr) {
  final info = _mallocZeroPtrs(4).cast<Pointer<Char>>();
  try {
    final dladdr = DynamicLibrary.process()
        .lookupFunction<_DlAddrC, _DlAddrDart>('dladdr');
    if (dladdr(addr, info) == 0 || info.value == nullptr) return null;
    final path = _readCStringPtr(info.value);
    return path.isEmpty ? null : path;
  } finally {
    _freeSysPtr(info.cast<Void>());
  }
}

String? _win32ModulePath(Pointer<Void> addr) {
  const flags = 0x00000004 | 0x00000002; // FROM_ADDRESS | UNCHANGED_REFCOUNT
  const maxChars = 4096;
  final k32 = DynamicLibrary.open('kernel32.dll');
  final getHandle = k32.lookupFunction<_GetModuleHandleExWC,
      _GetModuleHandleExWDart>('GetModuleHandleExW');
  final getFileName = k32.lookupFunction<_GetModuleFileNameWC,
      _GetModuleFileNameWDart>('GetModuleFileNameW');
  final hMod = calloc<Pointer<Void>>();
  final buf = calloc<Uint16>(maxChars);
  try {
    if (getHandle(flags, addr, hMod) == 0 || hMod.value == nullptr) {
      return null;
    }
    final len = getFileName(hMod.value, buf, maxChars);
    if (len == 0 || len >= maxChars) return null;
    return String.fromCharCodes(buf.asTypedList(len));
  } finally {
    calloc.free(buf);
    calloc.free(hMod);
  }
}

/// Resolves the bundled Native Asset shared library path when available.
String? resolveNativeAssetPath() {
  try {
    // Ensure Dart's Native Asset loader loads the library before address lookup.
    coffeeAssetAbiVersion();
    final addr = Native.addressOf<NativeFunction<Uint32 Function()>>(
      coffeeAssetAbiVersion,
    );
    if (Platform.isWindows) {
      return _win32ModulePath(addr.cast<Void>());
    }
    return _dladdrPath(addr.cast<Void>());
  } catch (_) {
    return null;
  }
}

/// Opens the bundled Native Asset library via `dladdr`/Win32 or platform fallback.
DynamicLibrary openCoffeeNativeLibrary() {
  final override = Platform.environment['COFFEE_LIB_PATH'] ??
      Platform.environment['COFFEE_LIB'];
  if (override != null && override.isNotEmpty) {
    return DynamicLibrary.open(override);
  }
  final assetPath = resolveNativeAssetPath();
  if (assetPath != null) {
    return DynamicLibrary.open(assetPath);
  }
  if (Platform.isWindows) {
    try {
      coffeeAssetAbiVersion();
    } catch (_) {}
    return DynamicLibrary.open('coffee.dll');
  }
  return DynamicLibrary.process();
}
