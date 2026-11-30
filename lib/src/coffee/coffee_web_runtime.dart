// SPDX-License-Identifier: Apache-2.0
// Pure dart:js_interop WebAssembly loader and linear-memory ABI bridge.

import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'coffee_types.dart';

@JS('globalThis')
external JSObject get _globalThis;

@JS('WebAssembly.instantiate')
external JSPromise<JSAny> _waInstantiate(JSAny source, JSObject imports);

@JS('BigInt')
external JSAny _jsBigInt(JSString s);

@JS('fetch')
external JSPromise<JSObject> _jsFetch(JSString url);

@JS('Reflect.apply')
external JSAny? _reflectApply(
  JSFunction target,
  JSAny? thisArg,
  JSArray<JSAny?> args,
);

@JS('Uint8Array')
extension type _JsU8._(JSObject _) implements JSObject {
  external factory _JsU8(JSObject buffer, [int byteOffset, int length]);
  external void set(JSUint8Array array, [int offset]);
  external JSUint8Array slice([int start, int end]);
}

@JS('DataView')
extension type _JsDv._(JSObject _) implements JSObject {
  external factory _JsDv(JSObject buffer);
  external int getUint8(int byteOffset);
  external int getInt32(int byteOffset, bool littleEndian);
  external int getUint32(int byteOffset, bool littleEndian);
  external double getFloat64(int byteOffset, bool littleEndian);
  external void setInt32(int byteOffset, int value, bool littleEndian);
  external void setUint32(int byteOffset, int value, bool littleEndian);
  external void setFloat64(int byteOffset, double value, bool littleEndian);
}

JSAny jsI64(int v) => _jsBigInt(v.toString().toJS);
int u32Mask(JSAny? v) => (v! as JSNumber).toDartInt.toUnsigned(32);
int i32Val(JSAny? v) => (v! as JSNumber).toDartInt.toSigned(32);

Future<JSObject> _fetchWasmBytes(String url) async {
  final resp = await _jsFetch(url.toJS).toDart;
  final ok = (resp['ok'] as JSBoolean?)?.toDart ?? false;
  if (!ok) {
    final status = (resp['status'] as JSNumber?)?.toDartInt ?? 0;
    throw CoffeeException(-4, 'Failed to fetch WASM from $url (HTTP $status)');
  }
  final buf = await resp.callMethod<JSPromise<JSAny>>('arrayBuffer'.toJS).toDart;
  return buf as JSObject;
}

const List<String> _defaultWasmUrls = <String>[
  'assets/coffee.wasm',
  'assets/packages/open_xml/assets/coffee.wasm',
];

Future<JSObject> _fetchDefaultWasmBytes() async {
  final errors = <String>[];
  for (final url in _defaultWasmUrls) {
    try {
      return await _fetchWasmBytes(url);
    } catch (e) {
      errors.add('$url ($e)');
    }
  }
  throw CoffeeException(
    -4,
    'Failed to fetch default coffee.wasm from any candidate URL: '
    '${errors.join('; ')}. Pass a custom URL or bytes to '
    'ensureCoffeeInitialized(...).',
  );
}

Future<JSAny> _resolveWasmSource(Object? source) async {
  if (source == null) {
    final pre = _globalThis['__coffeeWasmBytes'];
    if (pre != null) return pre;
    return _fetchDefaultWasmBytes();
  }
  if (source is String) return _fetchWasmBytes(source);
  if (source is Uint8List) return source.toJS;
  if (source is ByteBuffer) return source.asUint8List().toJS;
  return source as JSAny;
}

final class WasmRuntime {
  final JSObject exports;
  final JSObject _memory;
  final JSFunction _allocFn;
  final JSFunction _freeFn;

  WasmRuntime._(this.exports, this._memory, this._allocFn, this._freeFn);

  static Future<WasmRuntime> instantiate([Object? source]) async {
    final resolved = await _resolveWasmSource(source);
    final res = await _waInstantiate(resolved, JSObject()).toDart;
    final resObj = res as JSObject;
    final inst = resObj['instance'] as JSObject? ?? resObj;
    final exps = inst['exports']! as JSObject;
    final mem = exps['memory']! as JSObject;
    return WasmRuntime._(
      exps,
      mem,
      exps['coffee_ffi_alloc']! as JSFunction,
      exps['coffee_ffi_free']! as JSFunction,
    );
  }

  JSObject get _buf => _memory['buffer']! as JSObject;
  _JsDv get _dv => _JsDv(_buf);

  int alloc(int bytes) {
    final cap = bytes <= 0 ? 1 : bytes;
    final ptr = u32Mask(_allocFn.callAsFunction(null, cap.toJS));
    if (ptr == 0) {
      throw const CoffeeException(-2, 'coffee_ffi_alloc failed');
    }
    return ptr;
  }

  void free(int ptr, int bytes) {
    if (ptr != 0 && bytes > 0) {
      _freeFn.callAsFunction(null, ptr.toJS, bytes.toJS);
    }
  }

  int readU32(int addr) => _dv.getUint32(addr, true);
  int readI32(int addr) => _dv.getInt32(addr, true);
  double readF64(int addr) => _dv.getFloat64(addr, true);
  void writeU32(int addr, int v) => _dv.setUint32(addr, v.toUnsigned(32), true);
  void writeI32(int addr, int v) => _dv.setInt32(addr, v, true);
  void writeF64(int addr, double v) => _dv.setFloat64(addr, v, true);

  int readI64(int addr) {
    final dv = _dv;
    final lo = dv.getUint32(addr, true);
    final hi = dv.getInt32(addr + 4, true);
    return hi * 0x100000000 + lo;
  }

  Uint8List readBytes(int ptr, int len) {
    if (ptr == 0 || len <= 0) return Uint8List(0);
    return _JsU8(_buf, ptr, len).slice(0, len).toDart;
  }

  int writeBytes(Uint8List data) {
    final cap = data.isEmpty ? 1 : data.length;
    final ptr = alloc(cap);
    if (data.isNotEmpty) _JsU8(_buf, ptr, data.length).set(data.toJS);
    return ptr;
  }

  (int, int) allocCString(String text) {
    final bytes = utf8.encode(text);
    final ptr = alloc(bytes.length + 1);
    final u8 = Uint8List(bytes.length + 1)..setRange(0, bytes.length, bytes);
    _JsU8(_buf, ptr, u8.length).set(u8.toJS);
    return (ptr, bytes.length + 1);
  }

  String readCString(int ptr) {
    if (ptr == 0) return '';
    final dv = _JsDv(_buf);
    var len = 0;
    while (dv.getUint8(ptr + len) != 0) {
      len++;
    }
    return len == 0
        ? ''
        : utf8.decode(readBytes(ptr, len), allowMalformed: true);
  }

  JSAny? callExport(String symbol, List<JSAny?> args) {
    final fn = exports[symbol];
    if (fn == null || fn.isUndefinedOrNull) {
      throw CoffeeException(-3, 'Missing WASM export: $symbol');
    }
    return _reflectApply(fn as JSFunction, null, args.toJS);
  }
}

final class WebScope {
  final WasmRuntime _rt;
  final List<(int, int)> _allocs = [];
  WebScope(this._rt);

  int track(int ptr, int bytes) {
    _allocs.add((ptr, bytes));
    return ptr;
  }

  int alloc(int bytes) => track(_rt.alloc(bytes), bytes <= 0 ? 1 : bytes);

  int zeroU32() {
    final p = alloc(4);
    _rt.writeU32(p, 0);
    return p;
  }

  int zeroI32() {
    final p = alloc(4);
    _rt.writeI32(p, 0);
    return p;
  }

  int zeroI64() {
    final p = alloc(8);
    _rt.writeU32(p, 0);
    _rt.writeU32(p + 4, 0);
    return p;
  }

  int zeroF64() {
    final p = alloc(8);
    _rt.writeF64(p, 0.0);
    return p;
  }

  JSAny str(String v) {
    final sp = _rt.allocCString(v);
    return track(sp.$1, sp.$2).toJS;
  }

  JSAny optStr(String? v) => v == null ? 0.toJS : str(v);

  JSAny bytesPtr(Uint8List b) {
    final cap = b.isEmpty ? 1 : b.length;
    return track(_rt.writeBytes(b), cap).toJS;
  }

  JSAny i32Arr(List<int> vals) {
    final cap = vals.isEmpty ? 1 : vals.length;
    final arr = alloc(cap * 4);
    for (var i = 0; i < vals.length; i++) {
      _rt.writeI32(arr + i * 4, vals[i]);
    }
    return arr.toJS;
  }

  JSAny u32Arr(List<int> vals) {
    final cap = vals.isEmpty ? 1 : vals.length;
    final arr = alloc(cap * 4);
    for (var i = 0; i < vals.length; i++) {
      _rt.writeU32(arr + i * 4, vals[i]);
    }
    return arr.toJS;
  }

  void dispose() {
    for (var i = _allocs.length - 1; i >= 0; i--) {
      _rt.free(_allocs[i].$1, _allocs[i].$2);
    }
  }
}

final class WebAbi {
  final WasmRuntime rt;
  WebAbi(this.rt);

  T withScope<T>(T Function(WebScope s) fn) {
    final s = WebScope(rt);
    try {
      return fn(s);
    } finally {
      s.dispose();
    }
  }

  JSAny? raw(String sym, [List<JSAny?> args = const []]) =>
      rt.callExport(sym, args);
  int callInt(String sym, [List<JSAny?> args = const []]) =>
      i32Val(raw(sym, args));
  int callU32(String sym, [List<JSAny?> args = const []]) =>
      u32Mask(raw(sym, args));
  void callVoid(String sym, [List<JSAny?> args = const []]) => raw(sym, args);

  Uint8List takeBytes(int ptr, int size, String freeSym) {
    if (ptr == 0) return Uint8List(0);
    try {
      return rt.readBytes(ptr, size);
    } finally {
      callVoid(freeSym, [ptr.toJS, size.toJS]);
    }
  }

  String takeString(int ptr, String freeSym) {
    if (ptr == 0) return '';
    try {
      return rt.readCString(ptr);
    } finally {
      callVoid(freeSym, [ptr.toJS]);
    }
  }

  String? takeNullableString(int ptr, String freeSym) {
    if (ptr == 0) return null;
    try {
      return rt.readCString(ptr);
    } finally {
      callVoid(freeSym, [ptr.toJS]);
    }
  }
}

WebAbi? _webAbi;
Future<void>? _pendingInit;

WebAbi get webAbi {
  final abi = _webAbi;
  if (abi != null) return abi;
  throw const CoffeeException(
    -1,
    'Call await ensureCoffeeInitialized(...) before using coffee on Web',
  );
}

Future<void> initWebCoffee([Object? wasmSource]) async {
  if (_webAbi != null) return;
  if (_pendingInit != null) {
    return _pendingInit;
  }
  final fut = WasmRuntime.instantiate(wasmSource).then((rt) {
    _webAbi = WebAbi(rt);
  });
  _pendingInit = fut;
  try {
    await fut;
  } finally {
    if (identical(_pendingInit, fut)) {
      _pendingInit = null;
    }
  }
}
