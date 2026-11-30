// SPDX-License-Identifier: Apache-2.0
// Native FFI wrapper for CoffeePptx (`coffee_pptx_ffi_*`).

import 'dart:ffi';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import 'coffee_native_lib.dart';
import 'coffee_types.dart';

final class _PptxFns {
  final FreeMemDart memFree = coffeeLib
      .lookupFunction<FreeMemC, FreeMemDart>('coffee_pptx_ffi_mem_free');
  final FreeStrDart strFree = coffeeLib
      .lookupFunction<FreeStrC, FreeStrDart>('coffee_pptx_ffi_str_free');
  final int Function(Pointer<Pointer<Void>>) createBlank = coffeeLib
      .lookupFunction<Int Function(Pointer<Pointer<Void>>),
          int Function(Pointer<Pointer<Void>>)>('coffee_pptx_ffi_create_blank');
  final int Function(Pointer<Uint8>, int, Pointer<Pointer<Void>>) openMem =
      coffeeLib.lookupFunction<
          Int Function(Pointer<Uint8>, Size, Pointer<Pointer<Void>>),
          int Function(Pointer<Uint8>, int, Pointer<Pointer<Void>>)>(
          'coffee_pptx_ffi_open_mem');
  final int Function(Pointer<Void>, Pointer<Pointer<Uint8>>, Pointer<Size>)
      saveMem = coffeeLib.lookupFunction<
          Int Function(Pointer<Void>, Pointer<Pointer<Uint8>>, Pointer<Size>),
          int Function(Pointer<Void>, Pointer<Pointer<Uint8>>, Pointer<Size>)>(
          'coffee_pptx_ffi_save_mem');
  final void Function(Pointer<Void>) close = coffeeLib.lookupFunction<
      Void Function(Pointer<Void>),
      void Function(Pointer<Void>)>('coffee_pptx_ffi_close');
  final int Function(Pointer<Void>) slideCount = coffeeLib.lookupFunction<
      Size Function(Pointer<Void>),
      int Function(Pointer<Void>)>('coffee_pptx_ffi_slide_count');
  final int Function(Pointer<Void>, Pointer<Int64>, Pointer<Int64>)
      getSlideSize = coffeeLib.lookupFunction<
          Int Function(Pointer<Void>, Pointer<Int64>, Pointer<Int64>),
          int Function(Pointer<Void>, Pointer<Int64>, Pointer<Int64>)>(
          'coffee_pptx_ffi_get_slide_size');
  final int Function(Pointer<Void>, int, int) setSlideSize =
      coffeeLib.lookupFunction<Int Function(Pointer<Void>, Int64, Int64),
          int Function(Pointer<Void>, int, int)>(
          'coffee_pptx_ffi_set_slide_size');
  final int Function(Pointer<Void>, int, Pointer<Size>) addSlide = coffeeLib
      .lookupFunction<Int Function(Pointer<Void>, Int, Pointer<Size>),
          int Function(Pointer<Void>, int, Pointer<Size>)>(
          'coffee_pptx_ffi_add_slide');
  final int Function(Pointer<Void>, Pointer<Void>, int, Pointer<Size>)
      copySlideFrom = coffeeLib.lookupFunction<
          Int Function(Pointer<Void>, Pointer<Void>, Size, Pointer<Size>),
          int Function(Pointer<Void>, Pointer<Void>, int, Pointer<Size>)>(
          'coffee_pptx_ffi_copy_slide_from');
  final int Function(Pointer<Void>, int) shapeCount = coffeeLib.lookupFunction<
      Size Function(Pointer<Void>, Size),
      int Function(Pointer<Void>, int)>('coffee_pptx_ffi_slide_shape_count');
  final int Function(Pointer<Void>, int, int) shapeId = coffeeLib
      .lookupFunction<Uint32 Function(Pointer<Void>, Size, Size),
          int Function(Pointer<Void>, int, int)>('coffee_pptx_ffi_shape_id');
  final Pointer<Utf8> Function(Pointer<Void>, int, int) shapeName =
      coffeeLib.lookupFunction<Pointer<Utf8> Function(Pointer<Void>, Size, Size),
          Pointer<Utf8> Function(Pointer<Void>, int, int)>(
          'coffee_pptx_ffi_shape_name');
  final Pointer<Utf8> Function(Pointer<Void>, int, int) shapeText =
      coffeeLib.lookupFunction<Pointer<Utf8> Function(Pointer<Void>, Size, Size),
          Pointer<Utf8> Function(Pointer<Void>, int, int)>(
          'coffee_pptx_ffi_shape_text');
  final int Function(Pointer<Void>, int, int, Pointer<Int64>, Pointer<Int64>,
      Pointer<Int64>, Pointer<Int64>) shapeBounds = coffeeLib.lookupFunction<
      Int Function(Pointer<Void>, Size, Size, Pointer<Int64>, Pointer<Int64>,
          Pointer<Int64>, Pointer<Int64>),
      int Function(Pointer<Void>, int, int, Pointer<Int64>, Pointer<Int64>,
          Pointer<Int64>, Pointer<Int64>)>('coffee_pptx_ffi_shape_bounds');
  final int Function(Pointer<Void>, int, int) shapeType = coffeeLib
      .lookupFunction<Int Function(Pointer<Void>, Size, Size),
          int Function(Pointer<Void>, int, int)>('coffee_pptx_ffi_shape_type');
  final Pointer<Utf8> Function(Pointer<Void>, int) slideExtractText =
      coffeeLib.lookupFunction<Pointer<Utf8> Function(Pointer<Void>, Size),
          Pointer<Utf8> Function(Pointer<Void>, int)>(
          'coffee_pptx_ffi_slide_extract_text');
  final int Function(Pointer<Void>, int, int, int, int, int, Pointer<Utf8>,
      Pointer<Uint32>) addTextBox = coffeeLib.lookupFunction<
      Int Function(Pointer<Void>, Size, Int64, Int64, Int64, Int64,
          Pointer<Utf8>, Pointer<Uint32>),
      int Function(Pointer<Void>, int, int, int, int, int, Pointer<Utf8>,
          Pointer<Uint32>)>('coffee_pptx_ffi_add_textbox');
  final int Function(Pointer<Void>, int, int, Pointer<Utf8>, Pointer<Utf8>,
      double, int, int, int, Pointer<Utf8>) shapeAddRun =
      coffeeLib.lookupFunction<
          Int Function(Pointer<Void>, Size, Uint32, Pointer<Utf8>,
              Pointer<Utf8>, Double, Uint32, Int, Int, Pointer<Utf8>),
          int Function(Pointer<Void>, int, int, Pointer<Utf8>, Pointer<Utf8>,
              double, int, int, int, Pointer<Utf8>)>(
          'coffee_pptx_ffi_shape_add_run');
  final int Function(Pointer<Void>, int, Pointer<Void>, int, int, int, int, int,
      Pointer<Uint32>) addImageMem = coffeeLib.lookupFunction<
      Int Function(Pointer<Void>, Size, Pointer<Void>, Size, Int64, Int64,
          Int64, Int64, Pointer<Uint32>),
      int Function(Pointer<Void>, int, Pointer<Void>, int, int, int, int, int,
          Pointer<Uint32>)>('coffee_pptx_ffi_add_image_mem');
  final int Function(Pointer<Void>, int, Pointer<Void>, int, Pointer<Void>, int,
      int, int, int, int, Pointer<Uint32>) addVideo = coffeeLib.lookupFunction<
      Int Function(Pointer<Void>, Size, Pointer<Void>, Size, Pointer<Void>,
          Size, Int64, Int64, Int64, Int64, Pointer<Uint32>),
      int Function(Pointer<Void>, int, Pointer<Void>, int, Pointer<Void>, int,
          int, int, int, int, Pointer<Uint32>)>('coffee_pptx_ffi_add_video');
  final int Function(Pointer<Void>, int, int) setBgSolid = coffeeLib
      .lookupFunction<Int Function(Pointer<Void>, Size, Uint32),
          int Function(Pointer<Void>, int, int)>(
          'coffee_pptx_ffi_set_slide_bg_solid');
  final int Function(Pointer<Void>, int, int, int, int, Pointer<Int32>,
      Pointer<Uint32>, int) setBgGradientEx = coffeeLib.lookupFunction<
      Int Function(Pointer<Void>, Size, Int, Int, Int32, Pointer<Int32>,
          Pointer<Uint32>, Size),
      int Function(Pointer<Void>, int, int, int, int, Pointer<Int32>,
          Pointer<Uint32>, int)>('coffee_pptx_ffi_set_slide_bg_gradient_ex');
  final int Function(Pointer<Void>, int, Pointer<Void>, int, int, int, int, int,
      int, int, int, int) setBgImage = coffeeLib.lookupFunction<
      Int Function(Pointer<Void>, Size, Pointer<Void>, Size, Int, Int32, Int32,
          Int32, Int32, Int32, Int, Uint32),
      int Function(Pointer<Void>, int, Pointer<Void>, int, int, int, int, int,
          int, int, int, int)>('coffee_pptx_ffi_set_slide_bg_image');
  final int Function(Pointer<Void>, int, int, int, Pointer<Utf8>, int, int)
      setTransitionEx = coffeeLib.lookupFunction<
          Int Function(
              Pointer<Void>, Size, Int, Int, Pointer<Utf8>, Int, Uint32),
          int Function(Pointer<Void>, int, int, int, Pointer<Utf8>, int, int)>(
          'coffee_pptx_ffi_set_transition_ex');
  final int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Utf8>) setCoreProp =
      coffeeLib.lookupFunction<
          Int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Utf8>),
          int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Utf8>)>(
          'coffee_pptx_ffi_set_core_prop');
  final Pointer<Utf8> Function(Pointer<Void>, Pointer<Utf8>) getCoreProp =
      coffeeLib.lookupFunction<
          Pointer<Utf8> Function(Pointer<Void>, Pointer<Utf8>),
          Pointer<Utf8> Function(Pointer<Void>, Pointer<Utf8>)>(
          'coffee_pptx_ffi_get_core_prop');
  final int Function(Pointer<Void>, int, int, Pointer<Utf8>, Pointer<Utf8>)
      shapeSetTextAlign = coffeeLib.lookupFunction<
          Int Function(
              Pointer<Void>, Size, Size, Pointer<Utf8>, Pointer<Utf8>),
          int Function(Pointer<Void>, int, int, Pointer<Utf8>, Pointer<Utf8>)>(
          'coffee_pptx_ffi_shape_set_text_align');
  final int Function(Pointer<Void>, int, Pointer<Utf8>) setNotes = coffeeLib
      .lookupFunction<Int Function(Pointer<Void>, Size, Pointer<Utf8>),
          int Function(Pointer<Void>, int, Pointer<Utf8>)>(
          'coffee_pptx_ffi_set_notes');
  final Pointer<Utf8> Function(Pointer<Void>, int) getNotes =
      coffeeLib.lookupFunction<Pointer<Utf8> Function(Pointer<Void>, Size),
          Pointer<Utf8> Function(Pointer<Void>, int)>(
          'coffee_pptx_ffi_get_notes');
  final int Function(Pointer<Void>, int, Pointer<Utf8>, Pointer<Utf8>, int, int,
      Pointer<Utf8>, Pointer<Utf8>, Pointer<Uint32>) addComment =
      coffeeLib.lookupFunction<
          Int Function(Pointer<Void>, Size, Pointer<Utf8>, Pointer<Utf8>, Int32,
              Int32, Pointer<Utf8>, Pointer<Utf8>, Pointer<Uint32>),
          int Function(Pointer<Void>, int, Pointer<Utf8>, Pointer<Utf8>, int,
              int, Pointer<Utf8>, Pointer<Utf8>, Pointer<Uint32>)>(
          'coffee_pptx_ffi_add_comment');
  final int Function(Pointer<Void>, int) commentCount = coffeeLib
      .lookupFunction<Size Function(Pointer<Void>, Size),
          int Function(Pointer<Void>, int)>('coffee_pptx_ffi_comment_count');
  final Pointer<Utf8> Function(Pointer<Void>, int, int) getComment =
      coffeeLib.lookupFunction<Pointer<Utf8> Function(Pointer<Void>, Size, Size),
          Pointer<Utf8> Function(Pointer<Void>, int, int)>(
          'coffee_pptx_ffi_get_comment');
}

final _pptxFns = _PptxFns();

/// Native PresentationML (.pptx) wrapper backed by `coffee_pptx_ffi_*`.
class CoffeePptx {
  static final Finalizer<Pointer<Void>> _finalizer = Finalizer((handle) {
    if (handle != nullptr) {
      _pptxFns.close(handle);
    }
  });

  Pointer<Void> _handle;
  CoffeePptx._(this._handle) {
    _finalizer.attach(this, _handle, detach: this);
  }

  Pointer<Void> get _ptr {
    if (_handle == nullptr) {
      throw const CoffeeException(-1, 'CoffeePptx is closed');
    }
    return _handle;
  }

  static CoffeePptx createBlank() => using((arena) {
        final out = arena<Pointer<Void>>();
        checkCoffeeStatus(_pptxFns.createBlank(out), 'pptx.createBlank');
        return CoffeePptx._(out.value);
      });

  static CoffeePptx openMem(Uint8List bytes) => using((arena) {
        final buf = copyBytesToArena(arena, bytes);
        final out = arena<Pointer<Void>>();
        checkCoffeeStatus(
          _pptxFns.openMem(buf, bytes.length, out),
          'pptx.openMem',
        );
        return CoffeePptx._(out.value);
      });

  Uint8List saveMem() => using((arena) {
        final outData = arena<Pointer<Uint8>>();
        final outSize = arena<Size>();
        checkCoffeeStatus(
            _pptxFns.saveMem(_ptr, outData, outSize), 'pptx.saveMem');
        return takeNativeBytes(outData.value, outSize.value, _pptxFns.memFree);
      });

  int get slideCount => _pptxFns.slideCount(_ptr);

  CoffeePptxSlideSize get slideSize => using((arena) {
        final cx = arena<Int64>();
        final cy = arena<Int64>();
        checkCoffeeStatus(
            _pptxFns.getSlideSize(_ptr, cx, cy), 'pptx.slideSize');
        return CoffeePptxSlideSize(cxEmu: cx.value, cyEmu: cy.value);
      });

  void setSlideSize(int cxEmu, int cyEmu) => checkCoffeeStatus(
        _pptxFns.setSlideSize(_ptr, cxEmu, cyEmu),
        'pptx.setSlideSize',
      );

  int addSlide({int layout = 5}) => using((arena) {
        final outIdx = arena<Size>();
        checkCoffeeStatus(
            _pptxFns.addSlide(_ptr, layout, outIdx), 'pptx.addSlide');
        return outIdx.value;
      });

  int copySlideFrom(CoffeePptx source, int srcSlideIndex) => using((arena) {
        final outIdx = arena<Size>();
        checkCoffeeStatus(
          _pptxFns.copySlideFrom(_ptr, source._ptr, srcSlideIndex, outIdx),
          'pptx.copySlideFrom',
        );
        return outIdx.value;
      });

  int shapeCount(int slideIndex) => _pptxFns.shapeCount(_ptr, slideIndex);

  int shapeId(int slideIndex, int shapeIndex) =>
      _pptxFns.shapeId(_ptr, slideIndex, shapeIndex);

  String shapeName(int slideIndex, int shapeIndex) => takeNativeString(
      _pptxFns.shapeName(_ptr, slideIndex, shapeIndex), _pptxFns.strFree);

  String shapeText(int slideIndex, int shapeIndex) => takeNativeString(
      _pptxFns.shapeText(_ptr, slideIndex, shapeIndex), _pptxFns.strFree);

  int shapeType(int slideIndex, int shapeIndex) =>
      _pptxFns.shapeType(_ptr, slideIndex, shapeIndex);

  CoffeePptxBounds shapeBounds(int slideIndex, int shapeIndex) =>
      using((arena) {
        final x = arena<Int64>();
        final y = arena<Int64>();
        final cx = arena<Int64>();
        final cy = arena<Int64>();
        checkCoffeeStatus(
          _pptxFns.shapeBounds(_ptr, slideIndex, shapeIndex, x, y, cx, cy),
          'pptx.shapeBounds',
        );
        return CoffeePptxBounds(
          xEmu: x.value,
          yEmu: y.value,
          cxEmu: cx.value,
          cyEmu: cy.value,
        );
      });

  String slideExtractText(int slideIndex) => takeNativeString(
      _pptxFns.slideExtractText(_ptr, slideIndex), _pptxFns.strFree);

  int addTextBox(
    int slideIndex,
    int xEmu,
    int yEmu,
    int cxEmu,
    int cyEmu,
    String text,
  ) =>
      using((arena) {
        final outId = arena<Uint32>();
        checkCoffeeStatus(
          _pptxFns.addTextBox(
            _ptr,
            slideIndex,
            xEmu,
            yEmu,
            cxEmu,
            cyEmu,
            text.toNativeUtf8(allocator: arena),
            outId,
          ),
          'pptx.addTextBox',
        );
        return outId.value;
      });

  void shapeAddRun(
    int slideIndex,
    int shapeId,
    String text, {
    String? fontFamily,
    double fontPt = 0.0,
    int rgb24 = 0xFFFFFFFF,
    bool? bold,
    bool? italic,
    String? url,
  }) =>
      using((arena) {
        checkCoffeeStatus(
          _pptxFns.shapeAddRun(
            _ptr,
            slideIndex,
            shapeId,
            text.toNativeUtf8(allocator: arena),
            optUtf8(arena, fontFamily),
            fontPt,
            rgb24,
            bold == null ? -1 : (bold ? 1 : 0),
            italic == null ? -1 : (italic ? 1 : 0),
            optUtf8(arena, url),
          ),
          'pptx.shapeAddRun',
        );
      });

  int addImageMem(
    int slideIndex,
    Uint8List imageBytes,
    int xEmu,
    int yEmu,
    int cxEmu,
    int cyEmu,
  ) =>
      using((arena) {
        final buf = copyBytesToArena(arena, imageBytes);
        final outId = arena<Uint32>();
        checkCoffeeStatus(
          _pptxFns.addImageMem(
            _ptr,
            slideIndex,
            buf.cast<Void>(),
            imageBytes.length,
            xEmu,
            yEmu,
            cxEmu,
            cyEmu,
            outId,
          ),
          'pptx.addImageMem',
        );
        return outId.value;
      });

  int addVideo(
    int slideIndex,
    Uint8List videoBytes,
    int xEmu,
    int yEmu,
    int cxEmu,
    int cyEmu, {
    Uint8List? posterImage,
  }) =>
      using((arena) {
        final vBuf = copyBytesToArena(arena, videoBytes);
        final pBuf = posterImage == null
            ? nullptr
            : copyBytesToArena(arena, posterImage).cast<Void>();
        final outId = arena<Uint32>();
        checkCoffeeStatus(
          _pptxFns.addVideo(
            _ptr,
            slideIndex,
            vBuf.cast<Void>(),
            videoBytes.length,
            pBuf,
            posterImage?.length ?? 0,
            xEmu,
            yEmu,
            cxEmu,
            cyEmu,
            outId,
          ),
          'pptx.addVideo',
        );
        return outId.value;
      });

  void setBgSolid(int slideIndex, int rgb24) => checkCoffeeStatus(
        _pptxFns.setBgSolid(_ptr, slideIndex, rgb24),
        'pptx.setBgSolid',
      );

  void setBgGradientEx(
    int slideIndex, {
    bool isRadial = false,
    int pathType = 0,
    int angleDeg = 0,
    required List<CoffeePptxGradStop> stops,
  }) =>
      using((arena) {
        final posArr = arena<Int32>(stops.isEmpty ? 1 : stops.length);
        final rgbArr = arena<Uint32>(stops.isEmpty ? 1 : stops.length);
        for (var i = 0; i < stops.length; i++) {
          posArr[i] = stops[i].posPct;
          rgbArr[i] = stops[i].rgb24;
        }
        checkCoffeeStatus(
          _pptxFns.setBgGradientEx(
            _ptr,
            slideIndex,
            isRadial ? 1 : 0,
            pathType,
            angleDeg,
            posArr,
            rgbArr,
            stops.length,
          ),
          'pptx.setBgGradientEx',
        );
      });

  void setBgImage(
    int slideIndex,
    Uint8List imageBytes, {
    bool tileMode = false,
    int cropL = 0,
    int cropT = 0,
    int cropR = 0,
    int cropB = 0,
    int alphaPct = 100000,
    int? duotoneRgb,
  }) =>
      using((arena) {
        final buf = copyBytesToArena(arena, imageBytes);
        checkCoffeeStatus(
          _pptxFns.setBgImage(
            _ptr,
            slideIndex,
            buf.cast<Void>(),
            imageBytes.length,
            tileMode ? 1 : 0,
            cropL,
            cropT,
            cropR,
            cropB,
            alphaPct,
            duotoneRgb != null ? 1 : 0,
            duotoneRgb ?? 0,
          ),
          'pptx.setBgImage',
        );
      });

  void setTransition(
    int slideIndex,
    int transitionKind, {
    int speed = 1,
    String? direction,
    bool? advanceOnClick,
    int? advanceAfterTimeMs,
  }) =>
      using((arena) {
        final dirPtr = direction == null || direction.isEmpty
            ? nullptr.cast<Utf8>()
            : direction.toNativeUtf8(allocator: arena);
        final advClick =
            advanceOnClick == null ? -1 : (advanceOnClick ? 1 : 0);
        final advTm = (advanceAfterTimeMs != null && advanceAfterTimeMs > 0)
            ? advanceAfterTimeMs
            : 0;
        checkCoffeeStatus(
          _pptxFns.setTransitionEx(
            _ptr,
            slideIndex,
            transitionKind,
            speed,
            dirPtr,
            advClick,
            advTm,
          ),
          'pptx.setTransition',
        );
      });

  void setCoreProp(String name, String value) => using((arena) {
        checkCoffeeStatus(
          _pptxFns.setCoreProp(
            _ptr,
            name.toNativeUtf8(allocator: arena),
            value.toNativeUtf8(allocator: arena),
          ),
          'pptx.setCoreProp',
        );
      });

  String? getCoreProp(String key) => using((arena) {
        final ptr = _pptxFns.getCoreProp(
          _ptr,
          key.toNativeUtf8(allocator: arena),
        );
        return takeNullableNativeString(ptr, _pptxFns.strFree);
      });

  void setShapeTextAlign(
    int slideIndex,
    int shapeIndex, {
    String? hAlign,
    String? vAnchor,
  }) =>
      using((arena) {
        checkCoffeeStatus(
          _pptxFns.shapeSetTextAlign(
            _ptr,
            slideIndex,
            shapeIndex,
            optUtf8(arena, hAlign),
            optUtf8(arena, vAnchor),
          ),
          'pptx.setShapeTextAlign',
        );
      });

  void setNotes(int slideIndex, String notesUtf8) => using((arena) {
        checkCoffeeStatus(
          _pptxFns.setNotes(
            _ptr,
            slideIndex,
            notesUtf8.toNativeUtf8(allocator: arena),
          ),
          'pptx.setNotes',
        );
      });

  String? notes(int slideIndex) => takeNullableNativeString(
      _pptxFns.getNotes(_ptr, slideIndex), _pptxFns.strFree);

  int addComment(
    int slideIndex,
    String authorName,
    String authorInitials,
    String text, {
    int posX = 0,
    int posY = 0,
    String? datetimeW3c,
  }) =>
      using((arena) {
        final outIdx = arena<Uint32>();
        checkCoffeeStatus(
          _pptxFns.addComment(
            _ptr,
            slideIndex,
            authorName.toNativeUtf8(allocator: arena),
            authorInitials.toNativeUtf8(allocator: arena),
            posX,
            posY,
            optUtf8(arena, datetimeW3c),
            text.toNativeUtf8(allocator: arena),
            outIdx,
          ),
          'pptx.addComment',
        );
        return outIdx.value;
      });

  int commentCount(int slideIndex) => _pptxFns.commentCount(_ptr, slideIndex);

  String? getComment(int slideIndex, int commentPos) =>
      takeNullableNativeString(
          _pptxFns.getComment(_ptr, slideIndex, commentPos), _pptxFns.strFree);

  void close() {
    if (_handle != nullptr) {
      _finalizer.detach(this);
      _pptxFns.close(_handle);
      _handle = nullptr;
    }
  }
}
