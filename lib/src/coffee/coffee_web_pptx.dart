// SPDX-License-Identifier: Apache-2.0
// Web (WASM) wrapper for CoffeePptx (`coffee_pptx_ffi_*`).

import 'dart:js_interop';
import 'dart:typed_data';

import 'coffee_types.dart';
import 'coffee_web_runtime.dart';

/// Web PresentationML (.pptx) wrapper backed by `coffee_pptx_ffi_*`.
class CoffeePptx {
  static final Finalizer<int> _finalizer = Finalizer((handle) {
    if (handle != 0) {
      webAbi.callVoid('coffee_pptx_ffi_close', [handle.toJS]);
    }
  });

  int _handle;
  CoffeePptx._(this._handle) {
    _finalizer.attach(this, _handle, detach: this);
  }

  int get _ptr {
    if (_handle == 0) {
      throw const CoffeeException(-1, 'CoffeePptx is closed');
    }
    return _handle;
  }

  static CoffeePptx createBlank() => webAbi.withScope((s) {
        final out = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt('coffee_pptx_ffi_create_blank', [out.toJS]),
          'pptx.createBlank',
        );
        return CoffeePptx._(webAbi.rt.readU32(out));
      });

  static CoffeePptx openMem(Uint8List bytes) => webAbi.withScope((s) {
        final out = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_pptx_ffi_open_mem',
            [s.bytesPtr(bytes), bytes.length.toJS, out.toJS],
          ),
          'pptx.openMem',
        );
        return CoffeePptx._(webAbi.rt.readU32(out));
      });

  Uint8List saveMem() => webAbi.withScope((s) {
        final outData = s.zeroU32();
        final outSize = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt('coffee_pptx_ffi_save_mem',
              [_ptr.toJS, outData.toJS, outSize.toJS]),
          'pptx.saveMem',
        );
        return webAbi.takeBytes(
          webAbi.rt.readU32(outData),
          webAbi.rt.readU32(outSize),
          'coffee_pptx_ffi_mem_free',
        );
      });

  int get slideCount =>
      webAbi.callU32('coffee_pptx_ffi_slide_count', [_ptr.toJS]);

  CoffeePptxSlideSize get slideSize => webAbi.withScope((s) {
        final cx = s.zeroI64();
        final cy = s.zeroI64();
        checkCoffeeStatus(
          webAbi.callInt(
              'coffee_pptx_ffi_get_slide_size', [_ptr.toJS, cx.toJS, cy.toJS]),
          'pptx.slideSize',
        );
        return CoffeePptxSlideSize(
          cxEmu: webAbi.rt.readI64(cx),
          cyEmu: webAbi.rt.readI64(cy),
        );
      });

  void setSlideSize(int cxEmu, int cyEmu) => checkCoffeeStatus(
        webAbi.callInt('coffee_pptx_ffi_set_slide_size',
            [_ptr.toJS, jsI64(cxEmu), jsI64(cyEmu)]),
        'pptx.setSlideSize',
      );

  int addSlide({int layout = 5}) => webAbi.withScope((s) {
        final outIdx = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt(
              'coffee_pptx_ffi_add_slide', [_ptr.toJS, layout.toJS, outIdx.toJS]),
          'pptx.addSlide',
        );
        return webAbi.rt.readU32(outIdx);
      });

  int copySlideFrom(CoffeePptx source, int srcSlideIndex) =>
      webAbi.withScope((s) {
        final outIdx = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_pptx_ffi_copy_slide_from',
            [_ptr.toJS, source._ptr.toJS, srcSlideIndex.toJS, outIdx.toJS],
          ),
          'pptx.copySlideFrom',
        );
        return webAbi.rt.readU32(outIdx);
      });

  int shapeCount(int slideIndex) => webAbi
      .callU32('coffee_pptx_ffi_slide_shape_count', [_ptr.toJS, slideIndex.toJS]);

  int shapeId(int slideIndex, int shapeIndex) => webAbi.callU32(
      'coffee_pptx_ffi_shape_id', [_ptr.toJS, slideIndex.toJS, shapeIndex.toJS]);

  String shapeName(int slideIndex, int shapeIndex) => webAbi.takeString(
        webAbi.callU32('coffee_pptx_ffi_shape_name',
            [_ptr.toJS, slideIndex.toJS, shapeIndex.toJS]),
        'coffee_pptx_ffi_str_free',
      );

  String shapeText(int slideIndex, int shapeIndex) => webAbi.takeString(
        webAbi.callU32('coffee_pptx_ffi_shape_text',
            [_ptr.toJS, slideIndex.toJS, shapeIndex.toJS]),
        'coffee_pptx_ffi_str_free',
      );

  int shapeType(int slideIndex, int shapeIndex) => webAbi.callInt(
      'coffee_pptx_ffi_shape_type',
      [_ptr.toJS, slideIndex.toJS, shapeIndex.toJS]);

  CoffeePptxBounds shapeBounds(int slideIndex, int shapeIndex) =>
      webAbi.withScope((s) {
        final x = s.zeroI64();
        final y = s.zeroI64();
        final cx = s.zeroI64();
        final cy = s.zeroI64();
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_pptx_ffi_shape_bounds',
            [
              _ptr.toJS,
              slideIndex.toJS,
              shapeIndex.toJS,
              x.toJS,
              y.toJS,
              cx.toJS,
              cy.toJS,
            ],
          ),
          'pptx.shapeBounds',
        );
        return CoffeePptxBounds(
          xEmu: webAbi.rt.readI64(x),
          yEmu: webAbi.rt.readI64(y),
          cxEmu: webAbi.rt.readI64(cx),
          cyEmu: webAbi.rt.readI64(cy),
        );
      });

  String slideExtractText(int slideIndex) => webAbi.takeString(
        webAbi.callU32(
            'coffee_pptx_ffi_slide_extract_text', [_ptr.toJS, slideIndex.toJS]),
        'coffee_pptx_ffi_str_free',
      );

  int addTextBox(
    int slideIndex,
    int xEmu,
    int yEmu,
    int cxEmu,
    int cyEmu,
    String text,
  ) =>
      webAbi.withScope((s) {
        final outId = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_pptx_ffi_add_textbox',
            [
              _ptr.toJS,
              slideIndex.toJS,
              jsI64(xEmu),
              jsI64(yEmu),
              jsI64(cxEmu),
              jsI64(cyEmu),
              s.str(text),
              outId.toJS,
            ],
          ),
          'pptx.addTextBox',
        );
        return webAbi.rt.readU32(outId);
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
      webAbi.withScope((s) {
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_pptx_ffi_shape_add_run',
            [
              _ptr.toJS,
              slideIndex.toJS,
              shapeId.toJS,
              s.str(text),
              s.optStr(fontFamily),
              fontPt.toJS,
              rgb24.toJS,
              (bold == null ? -1 : (bold ? 1 : 0)).toJS,
              (italic == null ? -1 : (italic ? 1 : 0)).toJS,
              s.optStr(url),
            ],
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
      webAbi.withScope((s) {
        final outId = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_pptx_ffi_add_image_mem',
            [
              _ptr.toJS,
              slideIndex.toJS,
              s.bytesPtr(imageBytes),
              imageBytes.length.toJS,
              jsI64(xEmu),
              jsI64(yEmu),
              jsI64(cxEmu),
              jsI64(cyEmu),
              outId.toJS,
            ],
          ),
          'pptx.addImageMem',
        );
        return webAbi.rt.readU32(outId);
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
      webAbi.withScope((s) {
        final outId = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_pptx_ffi_add_video',
            [
              _ptr.toJS,
              slideIndex.toJS,
              s.bytesPtr(videoBytes),
              videoBytes.length.toJS,
              posterImage == null ? 0.toJS : s.bytesPtr(posterImage),
              (posterImage?.length ?? 0).toJS,
              jsI64(xEmu),
              jsI64(yEmu),
              jsI64(cxEmu),
              jsI64(cyEmu),
              outId.toJS,
            ],
          ),
          'pptx.addVideo',
        );
        return webAbi.rt.readU32(outId);
      });

  void setBgSolid(int slideIndex, int rgb24) => checkCoffeeStatus(
        webAbi.callInt('coffee_pptx_ffi_set_slide_bg_solid',
            [_ptr.toJS, slideIndex.toJS, rgb24.toJS]),
        'pptx.setBgSolid',
      );

  void setBgGradientEx(
    int slideIndex, {
    bool isRadial = false,
    int pathType = 0,
    int angleDeg = 0,
    required List<CoffeePptxGradStop> stops,
  }) =>
      webAbi.withScope((s) {
        final posArr = s.i32Arr(stops.map((e) => e.posPct).toList());
        final rgbArr = s.u32Arr(stops.map((e) => e.rgb24).toList());
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_pptx_ffi_set_slide_bg_gradient_ex',
            [
              _ptr.toJS,
              slideIndex.toJS,
              (isRadial ? 1 : 0).toJS,
              pathType.toJS,
              angleDeg.toJS,
              posArr,
              rgbArr,
              stops.length.toJS,
            ],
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
      webAbi.withScope((s) {
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_pptx_ffi_set_slide_bg_image',
            [
              _ptr.toJS,
              slideIndex.toJS,
              s.bytesPtr(imageBytes),
              imageBytes.length.toJS,
              (tileMode ? 1 : 0).toJS,
              cropL.toJS,
              cropT.toJS,
              cropR.toJS,
              cropB.toJS,
              alphaPct.toJS,
              (duotoneRgb != null ? 1 : 0).toJS,
              (duotoneRgb ?? 0).toJS,
            ],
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
      webAbi.withScope((s) {
        final dirArg = direction == null || direction.isEmpty
            ? 0.toJS
            : s.str(direction);
        final advClick =
            advanceOnClick == null ? -1 : (advanceOnClick ? 1 : 0);
        final advTm = (advanceAfterTimeMs != null && advanceAfterTimeMs > 0)
            ? advanceAfterTimeMs
            : 0;
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_pptx_ffi_set_transition_ex',
            [
              _ptr.toJS,
              slideIndex.toJS,
              transitionKind.toJS,
              speed.toJS,
              dirArg,
              advClick.toJS,
              advTm.toJS,
            ],
          ),
          'pptx.setTransition',
        );
      });

  void setCoreProp(String name, String value) => webAbi.withScope((s) {
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_pptx_ffi_set_core_prop',
            [_ptr.toJS, s.str(name), s.str(value)],
          ),
          'pptx.setCoreProp',
        );
      });

  String? getCoreProp(String key) => webAbi.withScope((s) {
        final ptr = webAbi.callU32(
          'coffee_pptx_ffi_get_core_prop',
          [_ptr.toJS, s.str(key)],
        );
        return webAbi.takeNullableString(ptr, 'coffee_pptx_ffi_str_free');
      });

  void setShapeTextAlign(
    int slideIndex,
    int shapeIndex, {
    String? hAlign,
    String? vAnchor,
  }) =>
      webAbi.withScope((s) {
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_pptx_ffi_shape_set_text_align',
            [
              _ptr.toJS,
              slideIndex.toJS,
              shapeIndex.toJS,
              s.optStr(hAlign),
              s.optStr(vAnchor),
            ],
          ),
          'pptx.setShapeTextAlign',
        );
      });

  void setNotes(int slideIndex, String notesUtf8) => webAbi.withScope((s) {
        checkCoffeeStatus(
          webAbi.callInt('coffee_pptx_ffi_set_notes',
              [_ptr.toJS, slideIndex.toJS, s.str(notesUtf8)]),
          'pptx.setNotes',
        );
      });

  String? notes(int slideIndex) => webAbi.takeNullableString(
        webAbi.callU32('coffee_pptx_ffi_get_notes', [_ptr.toJS, slideIndex.toJS]),
        'coffee_pptx_ffi_str_free',
      );

  int addComment(
    int slideIndex,
    String authorName,
    String authorInitials,
    String text, {
    int posX = 0,
    int posY = 0,
    String? datetimeW3c,
  }) =>
      webAbi.withScope((s) {
        final outIdx = s.zeroU32();
        checkCoffeeStatus(
          webAbi.callInt(
            'coffee_pptx_ffi_add_comment',
            [
              _ptr.toJS,
              slideIndex.toJS,
              s.str(authorName),
              s.str(authorInitials),
              posX.toJS,
              posY.toJS,
              s.optStr(datetimeW3c),
              s.str(text),
              outIdx.toJS,
            ],
          ),
          'pptx.addComment',
        );
        return webAbi.rt.readU32(outIdx);
      });

  int commentCount(int slideIndex) => webAbi
      .callU32('coffee_pptx_ffi_comment_count', [_ptr.toJS, slideIndex.toJS]);

  String? getComment(int slideIndex, int commentPos) =>
      webAbi.takeNullableString(
        webAbi.callU32('coffee_pptx_ffi_get_comment',
            [_ptr.toJS, slideIndex.toJS, commentPos.toJS]),
        'coffee_pptx_ffi_str_free',
      );

  void close() {
    if (_handle != 0) {
      _finalizer.detach(this);
      webAbi.callVoid('coffee_pptx_ffi_close', [_handle.toJS]);
      _handle = 0;
    }
  }
}
