// SPDX-License-Identifier: Apache-2.0
// Native FFI wrapper for CoffeeXlsx (`coffee_xlsx_ffi_*`).

import 'dart:ffi';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import 'coffee_native_lib.dart';
import 'coffee_types.dart';

final class _XlsxFns {
  final FreeMemDart memFree = coffeeLib
      .lookupFunction<FreeMemC, FreeMemDart>('coffee_xlsx_ffi_mem_free');
  final FreeStrDart strFree = coffeeLib
      .lookupFunction<FreeStrC, FreeStrDart>('coffee_xlsx_ffi_str_free');
  final int Function(Pointer<Pointer<Void>>) createBlank = coffeeLib
      .lookupFunction<Int Function(Pointer<Pointer<Void>>),
          int Function(Pointer<Pointer<Void>>)>('coffee_xlsx_ffi_create_blank');
  final int Function(Pointer<Utf8>, int, int, int, Pointer<Utf8>, Pointer<Utf8>,
          Pointer<Pointer<Void>>) createBlankEx =
      coffeeLib.lookupFunction<
          Int Function(Pointer<Utf8>, Uint32, Uint32, Int, Pointer<Utf8>,
              Pointer<Utf8>, Pointer<Pointer<Void>>),
          int Function(Pointer<Utf8>, int, int, int, Pointer<Utf8>,
              Pointer<Utf8>, Pointer<Pointer<Void>>)>(
          'coffee_xlsx_ffi_create_blank_ex');
  final int Function(Pointer<Uint8>, int, Pointer<Pointer<Void>>) openMem =
      coffeeLib.lookupFunction<
          Int Function(Pointer<Uint8>, Size, Pointer<Pointer<Void>>),
          int Function(Pointer<Uint8>, int, Pointer<Pointer<Void>>)>(
          'coffee_xlsx_ffi_open_mem');
  final int Function(Pointer<Void>, Pointer<Pointer<Uint8>>, Pointer<Size>)
      saveMem = coffeeLib.lookupFunction<
          Int Function(Pointer<Void>, Pointer<Pointer<Uint8>>, Pointer<Size>),
          int Function(Pointer<Void>, Pointer<Pointer<Uint8>>, Pointer<Size>)>(
          'coffee_xlsx_ffi_save_mem');
  final void Function(Pointer<Void>) close = coffeeLib.lookupFunction<
      Void Function(Pointer<Void>),
      void Function(Pointer<Void>)>('coffee_xlsx_ffi_close');
  final int Function(Pointer<Void>) sheetCount = coffeeLib.lookupFunction<
      Size Function(Pointer<Void>),
      int Function(Pointer<Void>)>('coffee_xlsx_ffi_sheet_count');
  final Pointer<Utf8> Function(Pointer<Void>, int) sheetName =
      coffeeLib.lookupFunction<Pointer<Utf8> Function(Pointer<Void>, Size),
          Pointer<Utf8> Function(Pointer<Void>, int)>(
          'coffee_xlsx_ffi_sheet_name');
  final int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Size>) addSheet =
      coffeeLib.lookupFunction<
          Int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Size>),
          int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Size>)>(
          'coffee_xlsx_ffi_add_sheet');
  final int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Size>) findSheet =
      coffeeLib.lookupFunction<
          Int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Size>),
          int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Size>)>(
          'coffee_xlsx_ffi_find_sheet');
  final int Function(Pointer<Void>, int, Pointer<Uint32>) maxRow = coffeeLib
      .lookupFunction<Int Function(Pointer<Void>, Size, Pointer<Uint32>),
          int Function(Pointer<Void>, int, Pointer<Uint32>)>(
          'coffee_xlsx_ffi_sheet_max_row');
  final int Function(Pointer<Void>, int, Pointer<Uint32>) maxCol = coffeeLib
      .lookupFunction<Int Function(Pointer<Void>, Size, Pointer<Uint32>),
          int Function(Pointer<Void>, int, Pointer<Uint32>)>(
          'coffee_xlsx_ffi_sheet_max_col');
  final int Function(
      Pointer<Void>,
      int,
      Pointer<Uint32>,
      Pointer<Uint32>,
      Pointer<Uint32>,
      Pointer<Uint32>,
      Pointer<Int>) usedRange = coffeeLib.lookupFunction<
      Int Function(Pointer<Void>, Size, Pointer<Uint32>, Pointer<Uint32>,
          Pointer<Uint32>, Pointer<Uint32>, Pointer<Int>),
      int Function(Pointer<Void>, int, Pointer<Uint32>, Pointer<Uint32>,
          Pointer<Uint32>, Pointer<Uint32>, Pointer<Int>)>(
      'coffee_xlsx_ffi_sheet_used_range');
  final int Function(Pointer<Void>, int, int, int, double) setNumber = coffeeLib
      .lookupFunction<Int Function(Pointer<Void>, Size, Uint32, Uint32, Double),
          int Function(Pointer<Void>, int, int, int, double)>(
          'coffee_xlsx_ffi_set_number');
  final int Function(Pointer<Void>, int, int, int, Pointer<Utf8>) setString =
      coffeeLib.lookupFunction<
          Int Function(Pointer<Void>, Size, Uint32, Uint32, Pointer<Utf8>),
          int Function(Pointer<Void>, int, int, int, Pointer<Utf8>)>(
          'coffee_xlsx_ffi_set_string');
  final int Function(Pointer<Void>, int, int, int, int) setBool = coffeeLib
      .lookupFunction<Int Function(Pointer<Void>, Size, Uint32, Uint32, Int),
          int Function(Pointer<Void>, int, int, int, int)>(
          'coffee_xlsx_ffi_set_bool');
  final int Function(Pointer<Void>, int, int, int, Pointer<Utf8>) setFormula =
      coffeeLib.lookupFunction<
          Int Function(Pointer<Void>, Size, Uint32, Uint32, Pointer<Utf8>),
          int Function(Pointer<Void>, int, int, int, Pointer<Utf8>)>(
          'coffee_xlsx_ffi_set_formula');
  final int Function(Pointer<Void>, int, int, int) getCellType = coffeeLib
      .lookupFunction<Int Function(Pointer<Void>, Size, Uint32, Uint32),
          int Function(Pointer<Void>, int, int, int)>(
          'coffee_xlsx_ffi_get_cell_type');
  final int Function(Pointer<Void>, int, int, int) getCellCachedType = coffeeLib
      .lookupFunction<Int Function(Pointer<Void>, Size, Uint32, Uint32),
          int Function(Pointer<Void>, int, int, int)>(
          'coffee_xlsx_ffi_get_cell_cached_type');
  final int Function(Pointer<Void>, int, int, int, Pointer<Double>) getNumber =
      coffeeLib.lookupFunction<
          Int Function(Pointer<Void>, Size, Uint32, Uint32, Pointer<Double>),
          int Function(Pointer<Void>, int, int, int, Pointer<Double>)>(
          'coffee_xlsx_ffi_get_number');
  final int Function(Pointer<Void>, int, int, int, Pointer<Int>) getBool =
      coffeeLib.lookupFunction<
          Int Function(Pointer<Void>, Size, Uint32, Uint32, Pointer<Int>),
          int Function(Pointer<Void>, int, int, int, Pointer<Int>)>(
          'coffee_xlsx_ffi_get_cell_bool');
  final int Function(Pointer<Void>, int, int, int, Pointer<Pointer<Utf8>>)
      getString = coffeeLib.lookupFunction<
          Int Function(
              Pointer<Void>, Size, Uint32, Uint32, Pointer<Pointer<Utf8>>),
          int Function(Pointer<Void>, int, int, int, Pointer<Pointer<Utf8>>)>(
          'coffee_xlsx_ffi_get_cell_string');
  final int Function(Pointer<Void>, int, int, int, Pointer<Pointer<Utf8>>)
      getDisplayStr = coffeeLib.lookupFunction<
          Int Function(
              Pointer<Void>, Size, Uint32, Uint32, Pointer<Pointer<Utf8>>),
          int Function(Pointer<Void>, int, int, int, Pointer<Pointer<Utf8>>)>(
          'coffee_xlsx_ffi_get_display_str');
  final int Function(Pointer<Void>, int, int, int, Pointer<Pointer<Utf8>>)
      getFormula = coffeeLib.lookupFunction<
          Int Function(
              Pointer<Void>, Size, Uint32, Uint32, Pointer<Pointer<Utf8>>),
          int Function(Pointer<Void>, int, int, int, Pointer<Pointer<Utf8>>)>(
          'coffee_xlsx_ffi_get_formula');
  final int Function(Pointer<Void>) recalc = coffeeLib.lookupFunction<
      Int Function(Pointer<Void>),
      int Function(Pointer<Void>)>('coffee_xlsx_ffi_recalc');
  final int Function(Pointer<Void>, int, int, int, Pointer<Utf8>, Pointer<Utf8>,
      Pointer<Utf8>) addHyperlink = coffeeLib.lookupFunction<
      Int Function(Pointer<Void>, Size, Uint32, Uint32, Pointer<Utf8>,
          Pointer<Utf8>, Pointer<Utf8>),
      int Function(Pointer<Void>, int, int, int, Pointer<Utf8>, Pointer<Utf8>,
          Pointer<Utf8>)>('coffee_xlsx_ffi_add_hyperlink');
  final int Function(Pointer<Void>, int, int, int, Pointer<Utf8>, Pointer<Utf8>)
      setComment = coffeeLib.lookupFunction<
          Int Function(Pointer<Void>, Size, Uint32, Uint32, Pointer<Utf8>,
              Pointer<Utf8>),
          int Function(
              Pointer<Void>, int, int, int, Pointer<Utf8>, Pointer<Utf8>)>(
          'coffee_xlsx_ffi_set_comment');
  final int Function(Pointer<Void>, int) commentCount = coffeeLib
      .lookupFunction<Size Function(Pointer<Void>, Size),
          int Function(Pointer<Void>, int)>('coffee_xlsx_ffi_comment_count');
  final int Function(Pointer<Void>, int, int, int, Pointer<Pointer<Utf8>>,
      Pointer<Pointer<Utf8>>) getComment = coffeeLib.lookupFunction<
      Int Function(Pointer<Void>, Size, Uint32, Uint32, Pointer<Pointer<Utf8>>,
          Pointer<Pointer<Utf8>>),
      int Function(Pointer<Void>, int, int, int, Pointer<Pointer<Utf8>>,
          Pointer<Pointer<Utf8>>)>('coffee_xlsx_ffi_get_comment');
  final int Function(
      Pointer<Void>,
      int,
      int,
      int,
      Pointer<Utf8>,
      Pointer<Utf8>,
      int) addHyperlinkEx = coffeeLib.lookupFunction<
      Int Function(Pointer<Void>, Size, Size, Size, Pointer<Utf8>,
          Pointer<Utf8>, Int),
      int Function(Pointer<Void>, int, int, int, Pointer<Utf8>, Pointer<Utf8>,
          int)>('coffee_xlsx_ffi_add_hyperlink_ex');
  final int Function(Pointer<Void>, int) hyperlinkCount = coffeeLib
      .lookupFunction<Size Function(Pointer<Void>, Size),
          int Function(Pointer<Void>, int)>('coffee_xlsx_ffi_hyperlink_count');
  final int Function(
      Pointer<Void>,
      int,
      int,
      Pointer<Size>,
      Pointer<Size>,
      Pointer<Pointer<Utf8>>,
      Pointer<Pointer<Utf8>>,
      Pointer<Int>) getHyperlink = coffeeLib.lookupFunction<
      Int Function(Pointer<Void>, Size, Size, Pointer<Size>, Pointer<Size>,
          Pointer<Pointer<Utf8>>, Pointer<Pointer<Utf8>>, Pointer<Int>),
      int Function(Pointer<Void>, int, int, Pointer<Size>, Pointer<Size>,
          Pointer<Pointer<Utf8>>, Pointer<Pointer<Utf8>>, Pointer<Int>)>(
      'coffee_xlsx_ffi_get_hyperlink');
  final int Function(
      Pointer<Void>,
      int,
      int,
      Pointer<Size>,
      Pointer<Size>,
      Pointer<Pointer<Utf8>>,
      Pointer<Pointer<Utf8>>) commentAt = coffeeLib.lookupFunction<
      Int Function(Pointer<Void>, Size, Size, Pointer<Size>, Pointer<Size>,
          Pointer<Pointer<Utf8>>, Pointer<Pointer<Utf8>>),
      int Function(Pointer<Void>, int, int, Pointer<Size>, Pointer<Size>,
          Pointer<Pointer<Utf8>>, Pointer<Pointer<Utf8>>)>(
      'coffee_xlsx_ffi_comment_at');
}

final _xlsxFns = _XlsxFns();

/// Native SpreadsheetML (.xlsx) wrapper backed by `coffee_xlsx_ffi_*`.
class CoffeeXlsx {
  static final Finalizer<Pointer<Void>> _finalizer = Finalizer((handle) {
    if (handle != nullptr) {
      _xlsxFns.close(handle);
    }
  });

  Pointer<Void> _handle;
  CoffeeXlsx._(this._handle) {
    _finalizer.attach(this, _handle, detach: this);
  }

  Pointer<Void> get _ptr {
    if (_handle == nullptr) {
      throw const CoffeeException(-1, 'CoffeeXlsx is closed');
    }
    return _handle;
  }

  static CoffeeXlsx createBlank({String? sheetName}) => using((arena) {
        final out = arena<Pointer<Void>>();
        if (sheetName == null) {
          checkCoffeeStatus(_xlsxFns.createBlank(out), 'xlsx.createBlank');
        } else {
          checkCoffeeStatus(
            _xlsxFns.createBlankEx(
              sheetName.toNativeUtf8(allocator: arena),
              1,
              0,
              0,
              nullptr,
              nullptr,
              out,
            ),
            'xlsx.createBlankEx',
          );
        }
        return CoffeeXlsx._(out.value);
      });

  static CoffeeXlsx openMem(Uint8List bytes) => using((arena) {
        final buf = copyBytesToArena(arena, bytes);
        final out = arena<Pointer<Void>>();
        checkCoffeeStatus(
          _xlsxFns.openMem(buf, bytes.length, out),
          'xlsx.openMem',
        );
        return CoffeeXlsx._(out.value);
      });

  Uint8List saveMem() => using((arena) {
        final outData = arena<Pointer<Uint8>>();
        final outSize = arena<Size>();
        checkCoffeeStatus(
            _xlsxFns.saveMem(_ptr, outData, outSize), 'xlsx.saveMem');
        return takeNativeBytes(outData.value, outSize.value, _xlsxFns.memFree);
      });

  int get sheetCount => _xlsxFns.sheetCount(_ptr);

  String sheetName(int sheetIndex) {
    final ptr = _xlsxFns.sheetName(_ptr, sheetIndex);
    return ptr == nullptr ? '' : decodeNativeUtf8(ptr);
  }

  List<String> get sheetNames =>
      List<String>.generate(sheetCount, sheetName, growable: false);

  int addSheet(String name) => using((arena) {
        final outIdx = arena<Size>();
        checkCoffeeStatus(
          _xlsxFns.addSheet(
              _ptr, name.toNativeUtf8(allocator: arena), outIdx),
          'xlsx.addSheet',
        );
        return outIdx.value;
      });

  int? findSheet(String name) => using((arena) {
        final outIdx = arena<Size>();
        final st = _xlsxFns.findSheet(
            _ptr, name.toNativeUtf8(allocator: arena), outIdx);
        return st == 0 ? outIdx.value : null;
      });

  int maxRow(int sheetIndex) => using((arena) {
        final out = arena<Uint32>();
        checkCoffeeStatus(_xlsxFns.maxRow(_ptr, sheetIndex, out), 'xlsx.maxRow');
        return out.value;
      });

  int maxCol(int sheetIndex) => using((arena) {
        final out = arena<Uint32>();
        checkCoffeeStatus(_xlsxFns.maxCol(_ptr, sheetIndex, out), 'xlsx.maxCol');
        return out.value;
      });

  CoffeeXlsxUsedRange usedRange(int sheetIndex) => using((arena) {
        final r0 = arena<Uint32>();
        final c0 = arena<Uint32>();
        final r1 = arena<Uint32>();
        final c1 = arena<Uint32>();
        final empty = arena<Int>();
        checkCoffeeStatus(
          _xlsxFns.usedRange(_ptr, sheetIndex, r0, c0, r1, c1, empty),
          'xlsx.usedRange',
        );
        return CoffeeXlsxUsedRange(
          r0: r0.value,
          c0: c0.value,
          r1: r1.value,
          c1: c1.value,
          isEmpty: empty.value != 0,
        );
      });

  void setNumber(int sheetIndex, int row, int col, double value) =>
      checkCoffeeStatus(
        _xlsxFns.setNumber(_ptr, sheetIndex, row, col, value),
        'xlsx.setNumber',
      );

  void setString(int sheetIndex, int row, int col, String value) =>
      using((arena) {
        checkCoffeeStatus(
          _xlsxFns.setString(
            _ptr,
            sheetIndex,
            row,
            col,
            value.toNativeUtf8(allocator: arena),
          ),
          'xlsx.setString',
        );
      });

  void setBool(int sheetIndex, int row, int col, bool value) =>
      checkCoffeeStatus(
        _xlsxFns.setBool(_ptr, sheetIndex, row, col, value ? 1 : 0),
        'xlsx.setBool',
      );

  void setFormula(int sheetIndex, int row, int col, String formula) =>
      using((arena) {
        checkCoffeeStatus(
          _xlsxFns.setFormula(
            _ptr,
            sheetIndex,
            row,
            col,
            formula.toNativeUtf8(allocator: arena),
          ),
          'xlsx.setFormula',
        );
      });

  int cellType(int sheetIndex, int row, int col) =>
      _xlsxFns.getCellType(_ptr, sheetIndex, row, col);

  int getCellCachedType(int sheet, int row, int col) =>
      _xlsxFns.getCellCachedType(_ptr, sheet, row, col);

  double getNumber(int sheetIndex, int row, int col) => using((arena) {
        final out = arena<Double>();
        checkCoffeeStatus(
          _xlsxFns.getNumber(_ptr, sheetIndex, row, col, out),
          'xlsx.getNumber',
        );
        return out.value;
      });

  bool getBool(int sheetIndex, int row, int col) => using((arena) {
        final out = arena<Int>();
        checkCoffeeStatus(
          _xlsxFns.getBool(_ptr, sheetIndex, row, col, out),
          'xlsx.getBool',
        );
        return out.value != 0;
      });

  String getString(int sheetIndex, int row, int col) => using((arena) {
        final out = arena<Pointer<Utf8>>();
        checkCoffeeStatus(
          _xlsxFns.getString(_ptr, sheetIndex, row, col, out),
          'xlsx.getString',
        );
        return takeNativeString(out.value, _xlsxFns.strFree);
      });

  String getDisplayString(int sheetIndex, int row, int col) => using((arena) {
        final out = arena<Pointer<Utf8>>();
        checkCoffeeStatus(
          _xlsxFns.getDisplayStr(_ptr, sheetIndex, row, col, out),
          'xlsx.getDisplayString',
        );
        return takeNativeString(out.value, _xlsxFns.strFree);
      });

  String? getFormula(int sheetIndex, int row, int col) => using((arena) {
        final out = arena<Pointer<Utf8>>();
        final st = _xlsxFns.getFormula(_ptr, sheetIndex, row, col, out);
        if (st != 0) return null;
        return takeNullableNativeString(out.value, _xlsxFns.strFree);
      });

  void recalc() => checkCoffeeStatus(_xlsxFns.recalc(_ptr), 'xlsx.recalc');

  void addHyperlink(
    int sheetIndex,
    int row,
    int col,
    String targetUri, {
    String? display,
    String? tooltip,
  }) =>
      using((arena) {
        checkCoffeeStatus(
          _xlsxFns.addHyperlink(
            _ptr,
            sheetIndex,
            row,
            col,
            targetUri.toNativeUtf8(allocator: arena),
            optUtf8(arena, display),
            optUtf8(arena, tooltip),
          ),
          'xlsx.addHyperlink',
        );
      });

  void addHyperlinkEx(
    int sheet,
    int row,
    int col,
    String target, {
    String? display,
    bool isExternal = true,
  }) =>
      using((arena) {
        checkCoffeeStatus(
          _xlsxFns.addHyperlinkEx(
            _ptr,
            sheet,
            row,
            col,
            target.toNativeUtf8(allocator: arena),
            optUtf8(arena, display),
            isExternal ? 1 : 0,
          ),
          'xlsx.addHyperlinkEx',
        );
      });

  int hyperlinkCount(int sheet) => _xlsxFns.hyperlinkCount(_ptr, sheet);

  CoffeeXlsxHyperlink getHyperlink(int sheet, int index) => using((arena) {
        final outRow = arena<Size>();
        final outCol = arena<Size>();
        final outTarget = arena<Pointer<Utf8>>();
        final outDisplay = arena<Pointer<Utf8>>();
        final outIsExternal = arena<Int>();
        checkCoffeeStatus(
          _xlsxFns.getHyperlink(
            _ptr,
            sheet,
            index,
            outRow,
            outCol,
            outTarget,
            outDisplay,
            outIsExternal,
          ),
          'xlsx.getHyperlink',
        );
        final targetPtr = outTarget.value;
        final displayPtr = outDisplay.value;
        try {
          final disp =
              displayPtr == nullptr ? null : decodeNativeUtf8(displayPtr);
          return CoffeeXlsxHyperlink(
            row: outRow.value,
            col: outCol.value,
            target: targetPtr == nullptr ? '' : decodeNativeUtf8(targetPtr),
            display: (disp == null || disp.isEmpty) ? null : disp,
            isExternal: outIsExternal.value != 0,
          );
        } finally {
          if (targetPtr != nullptr) _xlsxFns.strFree(targetPtr);
          if (displayPtr != nullptr) _xlsxFns.strFree(displayPtr);
        }
      });

  void setComment(
    int sheetIndex,
    int row,
    int col,
    String text, {
    String? author,
  }) =>
      using((arena) {
        checkCoffeeStatus(
          _xlsxFns.setComment(
            _ptr,
            sheetIndex,
            row,
            col,
            optUtf8(arena, author),
            text.toNativeUtf8(allocator: arena),
          ),
          'xlsx.setComment',
        );
      });

  int commentCount(int sheetIndex) => _xlsxFns.commentCount(_ptr, sheetIndex);

  CoffeeXlsxComment? getComment(int sheetIndex, int row, int col) =>
      using((arena) {
        final outAuthor = arena<Pointer<Utf8>>();
        final outText = arena<Pointer<Utf8>>();
        final st = _xlsxFns.getComment(
            _ptr, sheetIndex, row, col, outAuthor, outText);
        if (st != 0) return null;
        final authorPtr = outAuthor.value;
        final textPtr = outText.value;
        try {
          return CoffeeXlsxComment(
            author: authorPtr == nullptr ? '' : decodeNativeUtf8(authorPtr),
            text: textPtr == nullptr ? '' : decodeNativeUtf8(textPtr),
          );
        } finally {
          if (authorPtr != nullptr) _xlsxFns.strFree(authorPtr);
          if (textPtr != nullptr) _xlsxFns.strFree(textPtr);
        }
      });

  CoffeeXlsxCommentAt commentAt(int sheet, int index) => using((arena) {
        final outRow = arena<Size>();
        final outCol = arena<Size>();
        final outAuthor = arena<Pointer<Utf8>>();
        final outText = arena<Pointer<Utf8>>();
        checkCoffeeStatus(
          _xlsxFns.commentAt(
            _ptr,
            sheet,
            index,
            outRow,
            outCol,
            outAuthor,
            outText,
          ),
          'xlsx.commentAt',
        );
        final authorPtr = outAuthor.value;
        final textPtr = outText.value;
        try {
          return CoffeeXlsxCommentAt(
            row: outRow.value,
            col: outCol.value,
            author: authorPtr == nullptr ? '' : decodeNativeUtf8(authorPtr),
            text: textPtr == nullptr ? '' : decodeNativeUtf8(textPtr),
          );
        } finally {
          if (authorPtr != nullptr) _xlsxFns.strFree(authorPtr);
          if (textPtr != nullptr) _xlsxFns.strFree(textPtr);
        }
      });

  void close() {
    if (_handle != nullptr) {
      _finalizer.detach(this);
      _xlsxFns.close(_handle);
      _handle = nullptr;
    }
  }
}
