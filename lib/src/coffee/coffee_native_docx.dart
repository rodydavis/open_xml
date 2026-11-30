// SPDX-License-Identifier: Apache-2.0
// Native FFI wrapper for CoffeeDocx (`coffee_docx_ffi_*`).

import 'dart:ffi';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import 'coffee_native_lib.dart';
import 'coffee_types.dart';

final class _DocxFns {
  final FreeMemDart memFree = coffeeLib
      .lookupFunction<FreeMemC, FreeMemDart>('coffee_docx_ffi_mem_free');
  final FreeStrDart strFree = coffeeLib
      .lookupFunction<FreeStrC, FreeStrDart>('coffee_docx_ffi_str_free');
  final int Function(Pointer<Pointer<Void>>) createBlank = coffeeLib
      .lookupFunction<Int Function(Pointer<Pointer<Void>>),
          int Function(Pointer<Pointer<Void>>)>('coffee_docx_ffi_create_blank');
  final int Function(Pointer<Void>, int, Pointer<Pointer<Void>>) openMem =
      coffeeLib.lookupFunction<
          Int Function(Pointer<Void>, Size, Pointer<Pointer<Void>>),
          int Function(Pointer<Void>, int, Pointer<Pointer<Void>>)>(
          'coffee_docx_ffi_open_mem');
  final int Function(Pointer<Void>, Pointer<Pointer<Uint8>>, Pointer<Size>)
      saveMem = coffeeLib.lookupFunction<
          Int Function(Pointer<Void>, Pointer<Pointer<Uint8>>, Pointer<Size>),
          int Function(Pointer<Void>, Pointer<Pointer<Uint8>>, Pointer<Size>)>(
          'coffee_docx_ffi_save_mem');
  final void Function(Pointer<Void>) close = coffeeLib.lookupFunction<
      Void Function(Pointer<Void>),
      void Function(Pointer<Void>)>('coffee_docx_ffi_close');
  final int Function(Pointer<Void>) paraCount = coffeeLib.lookupFunction<
      Size Function(Pointer<Void>),
      int Function(Pointer<Void>)>('coffee_docx_ffi_paragraph_count');
  final int Function(Pointer<Void>, int, Pointer<Uint32>) paraId = coffeeLib
      .lookupFunction<Int Function(Pointer<Void>, Size, Pointer<Uint32>),
          int Function(Pointer<Void>, int, Pointer<Uint32>)>(
          'coffee_docx_ffi_paragraph_id');
  final int Function(Pointer<Void>, int, Pointer<Pointer<Utf8>>) paraTextById =
      coffeeLib.lookupFunction<
          Int Function(Pointer<Void>, Uint32, Pointer<Pointer<Utf8>>),
          int Function(Pointer<Void>, int, Pointer<Pointer<Utf8>>)>(
          'coffee_docx_ffi_paragraph_text_by_id');
  final int Function(Pointer<Void>, int, Pointer<Pointer<Utf8>>) paraStyleById =
      coffeeLib.lookupFunction<
          Int Function(Pointer<Void>, Uint32, Pointer<Pointer<Utf8>>),
          int Function(Pointer<Void>, int, Pointer<Pointer<Utf8>>)>(
          'coffee_docx_ffi_paragraph_style_by_id');
  final int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Utf8>) addParagraph =
      coffeeLib.lookupFunction<
          Int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Utf8>),
          int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Utf8>)>(
          'coffee_docx_ffi_add_paragraph');
  final int Function(Pointer<Void>, int, Pointer<Utf8>, Pointer<Utf8>, int, int,
      int, int, Pointer<Utf8>) paraAddRun = coffeeLib.lookupFunction<
      Int Function(Pointer<Void>, Uint32, Pointer<Utf8>, Pointer<Utf8>, Uint32,
          Int, Int, Int, Pointer<Utf8>),
      int Function(Pointer<Void>, int, Pointer<Utf8>, Pointer<Utf8>, int, int,
          int, int, Pointer<Utf8>)>('coffee_docx_ffi_paragraph_add_run');
  final int Function(Pointer<Void>, int) paraRunCount =
      coffeeLib.lookupFunction<Int Function(Pointer<Void>, Uint32),
          int Function(Pointer<Void>, int)>('coffee_docx_ffi_paragraph_run_count');
  final int Function(Pointer<Void>, int, int, Pointer<Pointer<Utf8>>)
      paraRunText = coffeeLib.lookupFunction<
          Int Function(Pointer<Void>, Uint32, Size, Pointer<Pointer<Utf8>>),
          int Function(Pointer<Void>, int, int, Pointer<Pointer<Utf8>>)>(
          'coffee_docx_ffi_paragraph_run_text');
  final int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>)
      addHyperlink = coffeeLib.lookupFunction<
          Int Function(
              Pointer<Void>, Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>),
          int Function(
              Pointer<Void>, Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>)>(
          'coffee_docx_ffi_add_hyperlink');
  final int Function(
      Pointer<Void>,
      Pointer<Void>,
      int,
      int,
      int,
      Pointer<Utf8>) addImageMem = coffeeLib.lookupFunction<
      Int Function(
          Pointer<Void>, Pointer<Void>, Size, Int64, Int64, Pointer<Utf8>),
      int Function(Pointer<Void>, Pointer<Void>, int, int, int, Pointer<Utf8>)>(
      'coffee_docx_ffi_add_image_mem');
  final int Function(
      Pointer<Void>,
      Pointer<Utf8>,
      Pointer<Utf8>,
      Pointer<Utf8>,
      Pointer<Utf8>,
      Pointer<Int32>) addComment = coffeeLib.lookupFunction<
      Int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>,
          Pointer<Utf8>, Pointer<Int32>),
      int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>,
          Pointer<Utf8>, Pointer<Int32>)>('coffee_docx_ffi_add_comment');
  final int Function(Pointer<Void>) commentCount = coffeeLib.lookupFunction<
      Size Function(Pointer<Void>),
      int Function(Pointer<Void>)>('coffee_docx_ffi_comment_count');
  final int Function(
      Pointer<Void>,
      int,
      Pointer<Int32>,
      Pointer<Pointer<Utf8>>,
      Pointer<Pointer<Utf8>>,
      Pointer<Pointer<Utf8>>) getComment = coffeeLib.lookupFunction<
      Int Function(Pointer<Void>, Size, Pointer<Int32>, Pointer<Pointer<Utf8>>,
          Pointer<Pointer<Utf8>>, Pointer<Pointer<Utf8>>),
      int Function(Pointer<Void>, int, Pointer<Int32>, Pointer<Pointer<Utf8>>,
          Pointer<Pointer<Utf8>>, Pointer<Pointer<Utf8>>)>(
      'coffee_docx_ffi_get_comment');
  final int Function(Pointer<Void>, Pointer<Size>) mergeRuns =
      coffeeLib.lookupFunction<Int Function(Pointer<Void>, Pointer<Size>),
          int Function(Pointer<Void>, Pointer<Size>)>(
          'coffee_docx_ffi_merge_runs');
  final int Function(Pointer<Void>, Pointer<Size>) simplifyRedlines =
      coffeeLib.lookupFunction<Int Function(Pointer<Void>, Pointer<Size>),
          int Function(Pointer<Void>, Pointer<Size>)>(
          'coffee_docx_ffi_simplify_redlines');
  final int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Size>)
      addEmptyParagraph = coffeeLib.lookupFunction<
          Int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Size>),
          int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Size>)>(
          'coffee_docx_ffi_add_empty_paragraph');
  final int Function(Pointer<Void>, int, Pointer<Utf8>, Pointer<Utf8>,
      Pointer<Utf8>, Pointer<Utf8>) paragraphAddComment = coffeeLib
      .lookupFunction<
          Int Function(Pointer<Void>, Size, Pointer<Utf8>, Pointer<Utf8>,
              Pointer<Utf8>, Pointer<Utf8>),
          int Function(Pointer<Void>, int, Pointer<Utf8>, Pointer<Utf8>,
              Pointer<Utf8>, Pointer<Utf8>)>(
          'coffee_docx_ffi_paragraph_add_comment');
}

final _docxFns = _DocxFns();

/// Native WordprocessingML (.docx) wrapper backed by `coffee_docx_ffi_*`.
class CoffeeDocx {
  static final Finalizer<Pointer<Void>> _finalizer = Finalizer((handle) {
    if (handle != nullptr) {
      _docxFns.close(handle);
    }
  });

  Pointer<Void> _handle;
  CoffeeDocx._(this._handle) {
    _finalizer.attach(this, _handle, detach: this);
  }

  Pointer<Void> get _ptr {
    if (_handle == nullptr) {
      throw const CoffeeException(-1, 'CoffeeDocx is closed');
    }
    return _handle;
  }

  static CoffeeDocx createBlank() => using((arena) {
        final out = arena<Pointer<Void>>();
        checkCoffeeStatus(_docxFns.createBlank(out), 'docx.createBlank');
        return CoffeeDocx._(out.value);
      });

  static CoffeeDocx openMem(Uint8List bytes) => using((arena) {
        final buf = copyBytesToArena(arena, bytes);
        final out = arena<Pointer<Void>>();
        checkCoffeeStatus(
          _docxFns.openMem(buf.cast<Void>(), bytes.length, out),
          'docx.openMem',
        );
        return CoffeeDocx._(out.value);
      });

  Uint8List saveMem() => using((arena) {
        final outData = arena<Pointer<Uint8>>();
        final outSize = arena<Size>();
        checkCoffeeStatus(
            _docxFns.saveMem(_ptr, outData, outSize), 'docx.saveMem');
        return takeNativeBytes(outData.value, outSize.value, _docxFns.memFree);
      });

  int get paragraphCount => _docxFns.paraCount(_ptr);

  int paragraphIdAt(int index) => using((arena) {
        final outId = arena<Uint32>();
        checkCoffeeStatus(
            _docxFns.paraId(_ptr, index, outId), 'docx.paragraphIdAt');
        return outId.value;
      });

  String paragraphText(int index) => using((arena) {
        final id = paragraphIdAt(index);
        final out = arena<Pointer<Utf8>>();
        checkCoffeeStatus(
            _docxFns.paraTextById(_ptr, id, out), 'docx.paragraphText');
        return takeNativeString(out.value, _docxFns.strFree);
      });

  String? paragraphStyleId(int index) => using((arena) {
        final id = paragraphIdAt(index);
        final out = arena<Pointer<Utf8>>();
        checkCoffeeStatus(
            _docxFns.paraStyleById(_ptr, id, out), 'docx.paragraphStyleId');
        final style = takeNullableNativeString(out.value, _docxFns.strFree);
        return (style == null || style.isEmpty) ? null : style;
      });

  int paragraphRunCount(int index) {
    final id = paragraphIdAt(index);
    final count = _docxFns.paraRunCount(_ptr, id);
    if (count < 0) {
      throw CoffeeException(count, 'docx.paragraphRunCount failed');
    }
    return count;
  }

  String paragraphRunText(int paraIndex, int runIndex) => using((arena) {
        final id = paragraphIdAt(paraIndex);
        final out = arena<Pointer<Utf8>>();
        checkCoffeeStatus(
          _docxFns.paraRunText(_ptr, id, runIndex, out),
          'docx.paragraphRunText',
        );
        return takeNativeString(out.value, _docxFns.strFree);
      });

  void addParagraph(String text, {String? styleId}) => using((arena) {
        checkCoffeeStatus(
          _docxFns.addParagraph(
            _ptr,
            text.toNativeUtf8(allocator: arena),
            optUtf8(arena, styleId),
          ),
          'docx.addParagraph',
        );
      });

  int addEmptyParagraph({String? styleId}) => using((arena) {
        final outIdx = arena<Size>();
        checkCoffeeStatus(
          _docxFns.addEmptyParagraph(_ptr, optUtf8(arena, styleId), outIdx),
          'docx.addEmptyParagraph',
        );
        return outIdx.value;
      });

  void paragraphAddComment(
    int paraIndex, {
    required String author,
    String? initials,
    String? dateIso,
    required String text,
  }) =>
      using((arena) {
        checkCoffeeStatus(
          _docxFns.paragraphAddComment(
            _ptr,
            paraIndex,
            author.toNativeUtf8(allocator: arena),
            optUtf8(arena, initials),
            optUtf8(arena, dateIso),
            text.toNativeUtf8(allocator: arena),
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
      using((arena) {
        final id = paragraphIdAt(paraIndex);
        checkCoffeeStatus(
          _docxFns.paraAddRun(
            _ptr,
            id,
            text.toNativeUtf8(allocator: arena),
            optUtf8(arena, font),
            sizeHalfPt,
            bold ? 1 : 0,
            italic ? 1 : 0,
            underline ? 1 : 0,
            optUtf8(arena, colorHex),
          ),
          'docx.addRun',
        );
      });

  void addHyperlink(String uri, String displayText, {String? tooltip}) =>
      using((arena) {
        checkCoffeeStatus(
          _docxFns.addHyperlink(
            _ptr,
            uri.toNativeUtf8(allocator: arena),
            displayText.toNativeUtf8(allocator: arena),
            optUtf8(arena, tooltip),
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
      using((arena) {
        final buf = copyBytesToArena(arena, imageBytes);
        checkCoffeeStatus(
          _docxFns.addImageMem(
            _ptr,
            buf.cast<Void>(),
            imageBytes.length,
            cxEmu,
            cyEmu,
            optUtf8(arena, altDescription),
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
      using((arena) {
        final outId = arena<Int32>();
        checkCoffeeStatus(
          _docxFns.addComment(
            _ptr,
            spannedText.toNativeUtf8(allocator: arena),
            author.toNativeUtf8(allocator: arena),
            optUtf8(arena, initials),
            commentText.toNativeUtf8(allocator: arena),
            outId,
          ),
          'docx.addComment',
        );
        return outId.value;
      });

  int get commentCount => _docxFns.commentCount(_ptr);

  CoffeeDocxComment getComment(int index) => using((arena) {
        final outId = arena<Int32>();
        final outAuthor = arena<Pointer<Utf8>>();
        final outDate = arena<Pointer<Utf8>>();
        final outText = arena<Pointer<Utf8>>();
        checkCoffeeStatus(
          _docxFns.getComment(_ptr, index, outId, outAuthor, outDate, outText),
          'docx.getComment',
        );
        final authorPtr = outAuthor.value;
        final datePtr = outDate.value;
        final textPtr = outText.value;
        try {
          return CoffeeDocxComment(
            id: outId.value,
            author: authorPtr == nullptr ? '' : decodeNativeUtf8(authorPtr),
            date: datePtr == nullptr ? '' : decodeNativeUtf8(datePtr),
            text: textPtr == nullptr ? '' : decodeNativeUtf8(textPtr),
          );
        } finally {
          if (authorPtr != nullptr) _docxFns.strFree(authorPtr);
          if (datePtr != nullptr) _docxFns.strFree(datePtr);
          if (textPtr != nullptr) _docxFns.strFree(textPtr);
        }
      });

  int mergeRuns() => using((arena) {
        final out = arena<Size>();
        checkCoffeeStatus(_docxFns.mergeRuns(_ptr, out), 'docx.mergeRuns');
        return out.value;
      });

  int simplifyRedlines() => using((arena) {
        final out = arena<Size>();
        checkCoffeeStatus(
            _docxFns.simplifyRedlines(_ptr, out), 'docx.simplifyRedlines');
        return out.value;
      });

  void close() {
    if (_handle != nullptr) {
      _finalizer.detach(this);
      _docxFns.close(_handle);
      _handle = nullptr;
    }
  }
}
