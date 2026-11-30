// SPDX-License-Identifier: Apache-2.0
// Web (WASM) wrapper for CoffeeXlsx (`coffee_xlsx_ffi_*`).

import 'dart:js_interop';
import 'dart:typed_data';

import 'coffee_types.dart';
import 'coffee_web_runtime.dart';

/// Web SpreadsheetML (.xlsx) wrapper backed by `coffee_xlsx_ffi_*`.
class CoffeeXlsx {
  static final Finalizer<int> _finalizer = Finalizer((handle) {
    if (handle != 0) {
      webAbi.callVoid('coffee_xlsx_ffi_close', [handle.toJS]);
    }
  });

  int _handle;
  CoffeeXlsx._(this._handle) {
    _finalizer.attach(this, _handle, detach: this);
  }

  int get _ptr {
    if (_handle == 0) {
      throw const CoffeeException(-1, 'CoffeeXlsx is closed');
    }
    return _handle;
  }

  static CoffeeXlsx createBlank({String? sheetName}) => webAbi.withScope((s) {
        final out = s.zeroU32();
        if (sheetName == null) {
          checkCoffeeStatus(
            webAbi.callInt('coffee_xlsx_ffi_create_blank', [out.toJS]),
            'xlsx.createBlank',
          );
        } else {
          checkCoffeeStatus(
            webAbi.callInt('coffee_xlsx_ffi_create_blank_ex', [
              s.str(sheetName),
              1.toJS,
              0.toJS,
              0.toJS,
              0.toJS,
              0.toJS,
              out.toJS,
            ]),
            'xlsx.createBlankEx',
          );
        }
        return CoffeeXlsx._(webAbi.rt.readU32(out));
      });

  static CoffeeXlsx openMem(Uint8List bytes) => webAbi.withScope((s) {
        final out = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_xlsx_ffi_open_mem',
            [s.bytesPtr(bytes), bytes.length.toJS, out.toJS],
          ),
          'xlsx.openMem',
        );
        return CoffeeXlsx._(webAbi.rt.readU32(out));
      });

  Uint8List saveMem() => webAbi.withScope((s) {
        final outData = s.zeroU32();
        final outSize = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt('coffee_xlsx_ffi_save_mem',
              [_ptr.toJS, outData.toJS, outSize.toJS]),
          'xlsx.saveMem',
        );
        return webAbi.takeBytes(
          webAbi.rt.readU32(outData),
          webAbi.rt.readU32(outSize),
          'coffee_xlsx_ffi_mem_free',
        );
      });

  int get sheetCount =>
      webAbi.callU32('coffee_xlsx_ffi_sheet_count', [_ptr.toJS]);

  String sheetName(int sheetIndex) {
    final ptr = webAbi
        .callU32('coffee_xlsx_ffi_sheet_name', [_ptr.toJS, sheetIndex.toJS]);
    return webAbi.rt.readCString(ptr);
  }

  List<String> get sheetNames =>
      List<String>.generate(sheetCount, sheetName, growable: false);

  int addSheet(String name) => webAbi.withScope((s) {
        final outIdx = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt(
              'coffee_xlsx_ffi_add_sheet', [_ptr.toJS, s.str(name), outIdx.toJS]),
          'xlsx.addSheet',
        );
        return webAbi.rt.readU32(outIdx);
      });

  int? findSheet(String name) => webAbi.withScope((s) {
        final outIdx = s.zeroU32();
        final st = webAbi.callInt(
            'coffee_xlsx_ffi_find_sheet', [_ptr.toJS, s.str(name), outIdx.toJS]);
        return st == 0 ? webAbi.rt.readU32(outIdx) : null;
      });

  int maxRow(int sheetIndex) => webAbi.withScope((s) {
        final out = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt('coffee_xlsx_ffi_sheet_max_row',
              [_ptr.toJS, sheetIndex.toJS, out.toJS]),
          'xlsx.maxRow',
        );
        return webAbi.rt.readU32(out);
      });

  int maxCol(int sheetIndex) => webAbi.withScope((s) {
        final out = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt('coffee_xlsx_ffi_sheet_max_col',
              [_ptr.toJS, sheetIndex.toJS, out.toJS]),
          'xlsx.maxCol',
        );
        return webAbi.rt.readU32(out);
      });

  CoffeeXlsxUsedRange usedRange(int sheetIndex) => webAbi.withScope((s) {
        final r0 = s.zeroU32();
        final c0 = s.zeroU32();
        final r1 = s.zeroU32();
        final c1 = s.zeroU32();
        final empty = s.zeroI32();
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_xlsx_ffi_sheet_used_range',
            [
              _ptr.toJS,
              sheetIndex.toJS,
              r0.toJS,
              c0.toJS,
              r1.toJS,
              c1.toJS,
              empty.toJS,
            ],
          ),
          'xlsx.usedRange',
        );
        return CoffeeXlsxUsedRange(
          r0: webAbi.rt.readU32(r0),
          c0: webAbi.rt.readU32(c0),
          r1: webAbi.rt.readU32(r1),
          c1: webAbi.rt.readU32(c1),
          isEmpty: webAbi.rt.readI32(empty) != 0,
        );
      });

  void setNumber(int sheetIndex, int row, int col, double value) =>
      checkCoffeeStatus(
        webAbi.callInt('coffee_xlsx_ffi_set_number',
            [_ptr.toJS, sheetIndex.toJS, row.toJS, col.toJS, value.toJS]),
        'xlsx.setNumber',
      );

  void setString(int sheetIndex, int row, int col, String value) =>
      webAbi.withScope((s) {
        checkCoffeeStatus(
          webAbi.callInt('coffee_xlsx_ffi_set_string',
              [_ptr.toJS, sheetIndex.toJS, row.toJS, col.toJS, s.str(value)]),
          'xlsx.setString',
        );
      });

  void setBool(int sheetIndex, int row, int col, bool value) =>
      checkCoffeeStatus(
        webAbi.callInt('coffee_xlsx_ffi_set_bool', [
          _ptr.toJS,
          sheetIndex.toJS,
          row.toJS,
          col.toJS,
          (value ? 1 : 0).toJS,
        ]),
        'xlsx.setBool',
      );

  void setFormula(int sheetIndex, int row, int col, String formula) =>
      webAbi.withScope((s) {
        checkCoffeeStatus(
          webAbi.callInt('coffee_xlsx_ffi_set_formula',
              [_ptr.toJS, sheetIndex.toJS, row.toJS, col.toJS, s.str(formula)]),
          'xlsx.setFormula',
        );
      });

  int cellType(int sheetIndex, int row, int col) => webAbi.callInt(
      'coffee_xlsx_ffi_get_cell_type',
      [_ptr.toJS, sheetIndex.toJS, row.toJS, col.toJS]);

  int getCellCachedType(int sheet, int row, int col) => webAbi.callInt(
      'coffee_xlsx_ffi_get_cell_cached_type',
      [_ptr.toJS, sheet.toJS, row.toJS, col.toJS]);

  double getNumber(int sheetIndex, int row, int col) => webAbi.withScope((s) {
        final out = s.zeroF64();
        checkCoffeeStatus(
          webAbi.callInt('coffee_xlsx_ffi_get_number',
              [_ptr.toJS, sheetIndex.toJS, row.toJS, col.toJS, out.toJS]),
          'xlsx.getNumber',
        );
        return webAbi.rt.readF64(out);
      });

  bool getBool(int sheetIndex, int row, int col) => webAbi.withScope((s) {
        final out = s.zeroI32();
        checkCoffeeStatus(
          webAbi.callInt('coffee_xlsx_ffi_get_cell_bool',
              [_ptr.toJS, sheetIndex.toJS, row.toJS, col.toJS, out.toJS]),
          'xlsx.getBool',
        );
        return webAbi.rt.readI32(out) != 0;
      });

  String getString(int sheetIndex, int row, int col) => webAbi.withScope((s) {
        final out = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt('coffee_xlsx_ffi_get_cell_string',
              [_ptr.toJS, sheetIndex.toJS, row.toJS, col.toJS, out.toJS]),
          'xlsx.getString',
        );
        return webAbi.takeString(
            webAbi.rt.readU32(out), 'coffee_xlsx_ffi_str_free');
      });

  String getDisplayString(int sheetIndex, int row, int col) =>
      webAbi.withScope((s) {
        final out = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt('coffee_xlsx_ffi_get_display_str',
              [_ptr.toJS, sheetIndex.toJS, row.toJS, col.toJS, out.toJS]),
          'xlsx.getDisplayString',
        );
        return webAbi.takeString(
            webAbi.rt.readU32(out), 'coffee_xlsx_ffi_str_free');
      });

  String? getFormula(int sheetIndex, int row, int col) => webAbi.withScope((s) {
        final out = s.zeroU32();
        final st = webAbi.callInt('coffee_xlsx_ffi_get_formula',
            [_ptr.toJS, sheetIndex.toJS, row.toJS, col.toJS, out.toJS]);
        if (st != 0) return null;
        return webAbi.takeNullableString(
            webAbi.rt.readU32(out), 'coffee_xlsx_ffi_str_free');
      });

  void recalc() => checkCoffeeStatus(
        webAbi.callInt('coffee_xlsx_ffi_recalc', [_ptr.toJS]),
        'xlsx.recalc',
      );

  void addHyperlink(
    int sheetIndex,
    int row,
    int col,
    String targetUri, {
    String? display,
    String? tooltip,
  }) =>
      webAbi.withScope((s) {
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_xlsx_ffi_add_hyperlink',
            [
              _ptr.toJS,
              sheetIndex.toJS,
              row.toJS,
              col.toJS,
              s.str(targetUri),
              s.optStr(display),
              s.optStr(tooltip),
            ],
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
      webAbi.withScope((s) {
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_xlsx_ffi_add_hyperlink_ex',
            [
              _ptr.toJS,
              sheet.toJS,
              row.toJS,
              col.toJS,
              s.str(target),
              s.optStr(display),
              (isExternal ? 1 : 0).toJS,
            ],
          ),
          'xlsx.addHyperlinkEx',
        );
      });

  int hyperlinkCount(int sheet) => webAbi
      .callU32('coffee_xlsx_ffi_hyperlink_count', [_ptr.toJS, sheet.toJS]);

  CoffeeXlsxHyperlink getHyperlink(int sheet, int index) =>
      webAbi.withScope((s) {
        final outRow = s.zeroU32();
        final outCol = s.zeroU32();
        final outTarget = s.zeroU32();
        final outDisplay = s.zeroU32();
        final outIsExternal = s.zeroI32();
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_xlsx_ffi_get_hyperlink',
            [
              _ptr.toJS,
              sheet.toJS,
              index.toJS,
              outRow.toJS,
              outCol.toJS,
              outTarget.toJS,
              outDisplay.toJS,
              outIsExternal.toJS,
            ],
          ),
          'xlsx.getHyperlink',
        );
        final targetPtr = webAbi.rt.readU32(outTarget);
        final displayPtr = webAbi.rt.readU32(outDisplay);
        try {
          final disp =
              displayPtr == 0 ? null : webAbi.rt.readCString(displayPtr);
          return CoffeeXlsxHyperlink(
            row: webAbi.rt.readU32(outRow),
            col: webAbi.rt.readU32(outCol),
            target: targetPtr == 0 ? '' : webAbi.rt.readCString(targetPtr),
            display: (disp == null || disp.isEmpty) ? null : disp,
            isExternal: webAbi.rt.readI32(outIsExternal) != 0,
          );
        } finally {
          if (targetPtr != 0) {
            webAbi.callVoid('coffee_xlsx_ffi_str_free', [targetPtr.toJS]);
          }
          if (displayPtr != 0) {
            webAbi.callVoid('coffee_xlsx_ffi_str_free', [displayPtr.toJS]);
          }
        }
      });

  void setComment(
    int sheetIndex,
    int row,
    int col,
    String text, {
    String? author,
  }) =>
      webAbi.withScope((s) {
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_xlsx_ffi_set_comment',
            [
              _ptr.toJS,
              sheetIndex.toJS,
              row.toJS,
              col.toJS,
              s.optStr(author),
              s.str(text),
            ],
          ),
          'xlsx.setComment',
        );
      });

  int commentCount(int sheetIndex) => webAbi
      .callU32('coffee_xlsx_ffi_comment_count', [_ptr.toJS, sheetIndex.toJS]);

  CoffeeXlsxComment? getComment(int sheetIndex, int row, int col) =>
      webAbi.withScope((s) {
        final outAuthor = s.zeroU32();
        final outText = s.zeroU32();
        final st = webAbi.callInt(
          'coffee_xlsx_ffi_get_comment',
          [
            _ptr.toJS,
            sheetIndex.toJS,
            row.toJS,
            col.toJS,
            outAuthor.toJS,
            outText.toJS,
          ],
        );
        if (st != 0) return null;
        final authorPtr = webAbi.rt.readU32(outAuthor);
        final textPtr = webAbi.rt.readU32(outText);
        try {
          return CoffeeXlsxComment(
            author: authorPtr == 0 ? '' : webAbi.rt.readCString(authorPtr),
            text: textPtr == 0 ? '' : webAbi.rt.readCString(textPtr),
          );
        } finally {
          if (authorPtr != 0) {
            webAbi.callVoid('coffee_xlsx_ffi_str_free', [authorPtr.toJS]);
          }
          if (textPtr != 0) {
            webAbi.callVoid('coffee_xlsx_ffi_str_free', [textPtr.toJS]);
          }
        }
      });

  CoffeeXlsxCommentAt commentAt(int sheet, int index) => webAbi.withScope((s) {
        final outRow = s.zeroU32();
        final outCol = s.zeroU32();
        final outAuthor = s.zeroU32();
        final outText = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_xlsx_ffi_comment_at',
            [
              _ptr.toJS,
              sheet.toJS,
              index.toJS,
              outRow.toJS,
              outCol.toJS,
              outAuthor.toJS,
              outText.toJS,
            ],
          ),
          'xlsx.commentAt',
        );
        final authorPtr = webAbi.rt.readU32(outAuthor);
        final textPtr = webAbi.rt.readU32(outText);
        try {
          return CoffeeXlsxCommentAt(
            row: webAbi.rt.readU32(outRow),
            col: webAbi.rt.readU32(outCol),
            author: authorPtr == 0 ? '' : webAbi.rt.readCString(authorPtr),
            text: textPtr == 0 ? '' : webAbi.rt.readCString(textPtr),
          );
        } finally {
          if (authorPtr != 0) {
            webAbi.callVoid('coffee_xlsx_ffi_str_free', [authorPtr.toJS]);
          }
          if (textPtr != 0) {
            webAbi.callVoid('coffee_xlsx_ffi_str_free', [textPtr.toJS]);
          }
        }
      });

  void close() {
    if (_handle != 0) {
      _finalizer.detach(this);
      webAbi.callVoid('coffee_xlsx_ffi_close', [_handle.toJS]);
      _handle = 0;
    }
  }
}
