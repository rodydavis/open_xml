// SPDX-License-Identifier: Apache-2.0
// Web (WASM) wrapper for CoffeeDocx (`coffee_docx_ffi_*`).

import 'dart:js_interop';
import 'dart:typed_data';

import 'coffee_types.dart';
import 'coffee_web_runtime.dart';

/// Web WordprocessingML (.docx) wrapper backed by `coffee_docx_ffi_*`.
class CoffeeDocx {
  static final Finalizer<int> _finalizer = Finalizer((handle) {
    if (handle != 0) {
      webAbi.callVoid('coffee_docx_ffi_close', [handle.toJS]);
    }
  });

  int _handle;
  CoffeeDocx._(this._handle) {
    _finalizer.attach(this, _handle, detach: this);
  }

  int get _ptr {
    if (_handle == 0) {
      throw const CoffeeException(-1, 'CoffeeDocx is closed');
    }
    return _handle;
  }

  static CoffeeDocx createBlank() => webAbi.withScope((s) {
        final out = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt('coffee_docx_ffi_create_blank', [out.toJS]),
          'docx.createBlank',
        );
        return CoffeeDocx._(webAbi.rt.readU32(out));
      });

  static CoffeeDocx openMem(Uint8List bytes) => webAbi.withScope((s) {
        final out = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_docx_ffi_open_mem',
            [s.bytesPtr(bytes), bytes.length.toJS, out.toJS],
          ),
          'docx.openMem',
        );
        return CoffeeDocx._(webAbi.rt.readU32(out));
      });

  Uint8List saveMem() => webAbi.withScope((s) {
        final outData = s.zeroU32();
        final outSize = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt('coffee_docx_ffi_save_mem',
              [_ptr.toJS, outData.toJS, outSize.toJS]),
          'docx.saveMem',
        );
        return webAbi.takeBytes(
          webAbi.rt.readU32(outData),
          webAbi.rt.readU32(outSize),
          'coffee_docx_ffi_mem_free',
        );
      });

  int get paragraphCount =>
      webAbi.callU32('coffee_docx_ffi_paragraph_count', [_ptr.toJS]);

  int paragraphIdAt(int index) => webAbi.withScope((s) {
        final out = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt(
              'coffee_docx_ffi_paragraph_id', [_ptr.toJS, index.toJS, out.toJS]),
          'docx.paragraphIdAt',
        );
        return webAbi.rt.readU32(out);
      });

  String paragraphText(int index) => webAbi.withScope((s) {
        final id = paragraphIdAt(index);
        final out = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt('coffee_docx_ffi_paragraph_text_by_id',
              [_ptr.toJS, id.toJS, out.toJS]),
          'docx.paragraphText',
        );
        return webAbi.takeString(
            webAbi.rt.readU32(out), 'coffee_docx_ffi_str_free');
      });

  String? paragraphStyleId(int index) => webAbi.withScope((s) {
        final id = paragraphIdAt(index);
        final out = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt('coffee_docx_ffi_paragraph_style_by_id',
              [_ptr.toJS, id.toJS, out.toJS]),
          'docx.paragraphStyleId',
        );
        final style = webAbi.takeNullableString(
            webAbi.rt.readU32(out), 'coffee_docx_ffi_str_free');
        return (style == null || style.isEmpty) ? null : style;
      });

  int paragraphRunCount(int index) {
    final id = paragraphIdAt(index);
    final count = webAbi
        .callInt('coffee_docx_ffi_paragraph_run_count', [_ptr.toJS, id.toJS]);
    if (count < 0) {
      throw CoffeeException(count, 'docx.paragraphRunCount failed');
    }
    return count;
  }

  String paragraphRunText(int paraIndex, int runIndex) => webAbi.withScope((s) {
        final id = paragraphIdAt(paraIndex);
        final out = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt('coffee_docx_ffi_paragraph_run_text',
              [_ptr.toJS, id.toJS, runIndex.toJS, out.toJS]),
          'docx.paragraphRunText',
        );
        return webAbi.takeString(
            webAbi.rt.readU32(out), 'coffee_docx_ffi_str_free');
      });

  void addParagraph(String text, {String? styleId}) => webAbi.withScope((s) {
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_docx_ffi_add_paragraph',
            [_ptr.toJS, s.str(text), s.optStr(styleId)],
          ),
          'docx.addParagraph',
        );
      });

  int addEmptyParagraph({String? styleId}) => webAbi.withScope((s) {
        final outIdx = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_docx_ffi_add_empty_paragraph',
            [_ptr.toJS, s.optStr(styleId), outIdx.toJS],
          ),
          'docx.addEmptyParagraph',
        );
        return webAbi.rt.readU32(outIdx);
      });

  void paragraphAddComment(
    int paraIndex, {
    required String author,
    String? initials,
    String? dateIso,
    required String text,
  }) =>
      webAbi.withScope((s) {
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_docx_ffi_paragraph_add_comment',
            [
              _ptr.toJS,
              paraIndex.toJS,
              s.str(author),
              s.optStr(initials),
              s.optStr(dateIso),
              s.str(text),
            ],
          ),
          'docx.paragraphAddComment',
        );
      });

  void addRun(
    int paraIndex,
    String text, {
    String? font,
    int sizeHalfPt = 0,
    bool bold = false,
    bool italic = false,
    bool underline = false,
    String? colorHex,
  }) =>
      webAbi.withScope((s) {
        final id = paragraphIdAt(paraIndex);
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_docx_ffi_paragraph_add_run',
            [
              _ptr.toJS,
              id.toJS,
              s.str(text),
              s.optStr(font),
              sizeHalfPt.toJS,
              (bold ? 1 : 0).toJS,
              (italic ? 1 : 0).toJS,
              (underline ? 1 : 0).toJS,
              s.optStr(colorHex),
            ],
          ),
          'docx.addRun',
        );
      });

  void addHyperlink(String uri, String displayText, {String? tooltip}) =>
      webAbi.withScope((s) {
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_docx_ffi_add_hyperlink',
            [_ptr.toJS, s.str(uri), s.str(displayText), s.optStr(tooltip)],
          ),
          'docx.addHyperlink',
        );
      });

  void addImageMem(
    Uint8List imageBytes,
    int cxEmu,
    int cyEmu, {
    String? altDescription,
  }) =>
      webAbi.withScope((s) {
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_docx_ffi_add_image_mem',
            [
              _ptr.toJS,
              s.bytesPtr(imageBytes),
              imageBytes.length.toJS,
              jsI64(cxEmu),
              jsI64(cyEmu),
              s.optStr(altDescription),
            ],
          ),
          'docx.addImageMem',
        );
      });

  int addComment(
    String spannedText,
    String author,
    String commentText, {
    String? initials,
  }) =>
      webAbi.withScope((s) {
        final outId = s.zeroI32();
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_docx_ffi_add_comment',
            [
              _ptr.toJS,
              s.str(spannedText),
              s.str(author),
              s.optStr(initials),
              s.str(commentText),
              outId.toJS,
            ],
          ),
          'docx.addComment',
        );
        return webAbi.rt.readI32(outId);
      });

  int get commentCount =>
      webAbi.callU32('coffee_docx_ffi_comment_count', [_ptr.toJS]);

  CoffeeDocxComment getComment(int index) => webAbi.withScope((s) {
        final outId = s.zeroI32();
        final outAuthor = s.zeroU32();
        final outDate = s.zeroU32();
        final outText = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_docx_ffi_get_comment',
            [
              _ptr.toJS,
              index.toJS,
              outId.toJS,
              outAuthor.toJS,
              outDate.toJS,
              outText.toJS,
            ],
          ),
          'docx.getComment',
        );
        final authorPtr = webAbi.rt.readU32(outAuthor);
        final datePtr = webAbi.rt.readU32(outDate);
        final textPtr = webAbi.rt.readU32(outText);
        try {
          return CoffeeDocxComment(
            id: webAbi.rt.readI32(outId),
            author: authorPtr == 0 ? '' : webAbi.rt.readCString(authorPtr),
            date: datePtr == 0 ? '' : webAbi.rt.readCString(datePtr),
            text: textPtr == 0 ? '' : webAbi.rt.readCString(textPtr),
          );
        } finally {
          if (authorPtr != 0) {
            webAbi.callVoid('coffee_docx_ffi_str_free', [authorPtr.toJS]);
          }
          if (datePtr != 0) {
            webAbi.callVoid('coffee_docx_ffi_str_free', [datePtr.toJS]);
          }
          if (textPtr != 0) {
            webAbi.callVoid('coffee_docx_ffi_str_free', [textPtr.toJS]);
          }
        }
      });

  int mergeRuns() => webAbi.withScope((s) {
        final out = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt('coffee_docx_ffi_merge_runs', [_ptr.toJS, out.toJS]),
          'docx.mergeRuns',
        );
        return webAbi.rt.readU32(out);
      });

  int simplifyRedlines() => webAbi.withScope((s) {
        final out = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt(
              'coffee_docx_ffi_simplify_redlines', [_ptr.toJS, out.toJS]),
          'docx.simplifyRedlines',
        );
        return webAbi.rt.readU32(out);
      });

  void close() {
    if (_handle != 0) {
      _finalizer.detach(this);
      webAbi.callVoid('coffee_docx_ffi_close', [_handle.toJS]);
      _handle = 0;
    }
  }
}
