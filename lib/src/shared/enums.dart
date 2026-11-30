// SPDX-License-Identifier: Apache-2.0
// Handwritten ECMA-376 enums replacing the XSD-generated P_ST_* / D_ST_* types.
// ignore_for_file: camel_case_types

/// Speed of a slide transition.
enum SlideTransitionSpeed {
  slow('slow'),
  med('med'),
  fast('fast');

  const SlideTransitionSpeed(this.value);
  final String value;

  static SlideTransitionSpeed? fromValue(String s) {
    for (final val in values) {
      if (val.value == s) return val;
    }
    return null;
  }
}

/// Side direction for directional slide transitions (push, wipe).
enum TransitionSideDirection {
  l('l'),
  u('u'),
  r('r'),
  d('d');

  const TransitionSideDirection(this.value);
  final String value;

  static TransitionSideDirection? fromValue(String s) {
    for (final val in values) {
      if (val.value == s) return val;
    }
    return null;
  }
}

/// Corner direction for corner slide transitions.
enum TransitionCornerDirection {
  lu('lu'),
  ru('ru'),
  ld('ld'),
  rd('rd');

  const TransitionCornerDirection(this.value);
  final String value;

  static TransitionCornerDirection? fromValue(String s) {
    for (final val in values) {
      if (val.value == s) return val;
    }
    return null;
  }
}

/// In/out direction for split and zoom slide transitions.
enum TransitionInOutDirection {
  out('out'),
  in_('in');

  const TransitionInOutDirection(this.value);
  final String value;

  static TransitionInOutDirection? fromValue(String s) {
    for (final val in values) {
      if (val.value == s) return val;
    }
    return null;
  }
}

/// Orientation (horizontal or vertical) for orientation-based transitions.
enum TransitionDirection {
  horz('horz'),
  vert('vert');

  const TransitionDirection(this.value);
  final String value;

  static TransitionDirection? fromValue(String s) {
    for (final val in values) {
      if (val.value == s) return val;
    }
    return null;
  }
}

/// Timeline trigger event for PresentationML animations.
enum TlTriggerEvent {
  onBegin('onBegin'),
  onEnd('onEnd'),
  begin('begin'),
  end('end'),
  onClick('onClick'),
  onDblClick('onDblClick'),
  onMouseOver('onMouseOver'),
  onMouseOut('onMouseOut'),
  onNext('onNext'),
  onPrev('onPrev'),
  onStopAudio('onStopAudio');

  const TlTriggerEvent(this.value);
  final String value;

  static TlTriggerEvent? fromValue(String s) {
    for (final val in values) {
      if (val.value == s) return val;
    }
    return null;
  }
}

/// Tile flip mode for DrawingML image and gradient fills.
enum TileFlipMode {
  none('none'),
  x('x'),
  y('y'),
  xy('xy');

  const TileFlipMode(this.value);
  final String value;

  static TileFlipMode? fromValue(String s) {
    for (final val in values) {
      if (val.value == s) return val;
    }
    return null;
  }
}

/// Path shade type for radial/path gradient fills.
enum PathShadeType {
  shape('shape'),
  circle('circle'),
  rect('rect');

  const PathShadeType(this.value);
  final String value;

  static PathShadeType? fromValue(String s) {
    for (final val in values) {
      if (val.value == s) return val;
    }
    return null;
  }
}

/// Rectangle alignment for DrawingML tiled image fills.
enum RectAlignment {
  tl('tl'),
  t('t'),
  tr('tr'),
  l('l'),
  ctr('ctr'),
  r('r'),
  bl('bl'),
  b('b'),
  br('br');

  const RectAlignment(this.value);
  final String value;

  static RectAlignment? fromValue(String s) {
    for (final val in values) {
      if (val.value == s) return val;
    }
    return null;
  }
}

// ---------------------------------------------------------------------------
// Backwards-compatible deprecated aliases for the old XSD-generated enum names
// ---------------------------------------------------------------------------

@Deprecated('Use SlideTransitionSpeed instead.')
typedef P_ST_TransitionSpeed = SlideTransitionSpeed;

@Deprecated('Use TransitionSideDirection instead')
typedef P_ST_TransitionSideDirectionType = TransitionSideDirection;

@Deprecated('Use TransitionCornerDirection instead')
typedef P_ST_TransitionCornerDirectionType = TransitionCornerDirection;

@Deprecated('Use TransitionInOutDirection instead')
typedef P_ST_TransitionInOutDirectionType = TransitionInOutDirection;

@Deprecated('Use TransitionDirection instead')
typedef P_ST_Direction = TransitionDirection;

@Deprecated('Use TlTriggerEvent instead')
typedef P_ST_TLTriggerEvent = TlTriggerEvent;

@Deprecated('Use TileFlipMode instead')
typedef D_ST_TileFlipMode = TileFlipMode;

@Deprecated('Use PathShadeType instead')
typedef D_ST_PathShadeType = PathShadeType;

@Deprecated('Use RectAlignment instead')
typedef D_ST_RectAlignment = RectAlignment;
