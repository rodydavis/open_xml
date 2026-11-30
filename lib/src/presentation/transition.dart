import 'package:open_xml/src/shared/enums.dart';

export 'package:open_xml/src/shared/enums.dart'
    show
        SlideTransitionSpeed,
        TransitionSideDirection,
        TransitionCornerDirection,
        TransitionInOutDirection,
        TransitionDirection,
        TlTriggerEvent,
        // ignore: deprecated_member_use_from_same_package
        P_ST_TransitionSpeed,
        // ignore: deprecated_member_use_from_same_package
        P_ST_TransitionSideDirectionType,
        // ignore: deprecated_member_use_from_same_package
        P_ST_TransitionCornerDirectionType,
        // ignore: deprecated_member_use_from_same_package
        P_ST_TransitionInOutDirectionType,
        // ignore: deprecated_member_use_from_same_package
        P_ST_Direction,
        // ignore: deprecated_member_use_from_same_package
        P_ST_TLTriggerEvent;

/// Base class for all slide transitions.
abstract class SlideTransition {
  final SlideTransitionSpeed? speed;
  final bool? advanceOnClick;

  /// Time in milliseconds that the slide is shown before automatically advancing.
  final int? advanceAfterTime;

  SlideTransition({this.speed, this.advanceOnClick, this.advanceAfterTime});

  /// Maps this transition to a `coffee_pptx_transition_kind` ordinal.
  int get coffeeTransitionKind;

  /// Optional direction / orientation / thruBlack string passed to
  /// `coffee_pptx_ffi_set_transition_ex`.
  String? get coffeeDirection => null;

  /// Maps [speed] to a `coffee_pptx_transition_speed` ordinal
  /// (`0` = fast, `1` = med, `2` = slow).
  int get coffeeSpeed {
    switch (speed) {
      case SlideTransitionSpeed.fast:
        return 0;
      case SlideTransitionSpeed.slow:
        return 2;
      case SlideTransitionSpeed.med:
      case null:
        return 1;
    }
  }
}

// --- Directional Transitions (Left, Up, Right, Down) ---

class PushTransition extends SlideTransition {
  final TransitionSideDirection direction;
  PushTransition({
    this.direction = TransitionSideDirection.l,
    super.speed,
    super.advanceOnClick,
    super.advanceAfterTime,
  });

  @override
  int get coffeeTransitionKind => 2; // COFFEE_PPTX_TRANS_PUSH

  @override
  String? get coffeeDirection => direction.value;
}

class WipeTransition extends SlideTransition {
  final TransitionSideDirection direction;
  WipeTransition({
    this.direction = TransitionSideDirection.l,
    super.speed,
    super.advanceOnClick,
    super.advanceAfterTime,
  });

  @override
  int get coffeeTransitionKind => 3; // COFFEE_PPTX_TRANS_WIPE

  @override
  String? get coffeeDirection => direction.value;
}

// --- Corner / 8-Direction Transitions ---

class CoverTransition extends SlideTransition {
  CoverTransition({super.speed, super.advanceOnClick, super.advanceAfterTime});

  @override
  int get coffeeTransitionKind => 6; // COFFEE_PPTX_TRANS_COVER
}

class PullTransition extends SlideTransition {
  PullTransition({super.speed, super.advanceOnClick, super.advanceAfterTime});

  @override
  int get coffeeTransitionKind => 6; // COFFEE_PPTX_TRANS_COVER
}

// --- Orientation Transitions (Horizontal/Vertical) ---

class SplitTransition extends SlideTransition {
  final TransitionDirection orientation;
  final TransitionInOutDirection direction;

  SplitTransition({
    this.orientation = TransitionDirection.vert,
    this.direction = TransitionInOutDirection.out,
    super.speed,
    super.advanceOnClick,
    super.advanceAfterTime,
  });

  @override
  int get coffeeTransitionKind => 4; // COFFEE_PPTX_TRANS_SPLIT

  @override
  String? get coffeeDirection => '${orientation.value}:${direction.value}';
}

class BlindsTransition extends SlideTransition {
  final TransitionDirection orientation;
  BlindsTransition({
    this.orientation = TransitionDirection.vert,
    super.speed,
    super.advanceOnClick,
    super.advanceAfterTime,
  });

  @override
  int get coffeeTransitionKind => 3; // COFFEE_PPTX_TRANS_WIPE

  @override
  String? get coffeeDirection => orientation.value;
}

class CheckerTransition extends SlideTransition {
  final TransitionDirection orientation;
  CheckerTransition({
    this.orientation = TransitionDirection.vert,
    super.speed,
    super.advanceOnClick,
    super.advanceAfterTime,
  });

  @override
  int get coffeeTransitionKind => 1; // COFFEE_PPTX_TRANS_FADE

  @override
  String? get coffeeDirection => orientation.value;
}

// --- In/Out Transitions ---

class ZoomTransition extends SlideTransition {
  final TransitionInOutDirection direction;
  ZoomTransition({
    this.direction = TransitionInOutDirection.out,
    super.speed,
    super.advanceOnClick,
    super.advanceAfterTime,
  });

  @override
  int get coffeeTransitionKind => 8; // COFFEE_PPTX_TRANS_ZOOM

  @override
  String? get coffeeDirection => direction.value;
}

// --- Optional Black Transitions ---

class FadeTransition extends SlideTransition {
  final bool throughBlack;
  FadeTransition({
    this.throughBlack = false,
    super.speed,
    super.advanceOnClick,
    super.advanceAfterTime,
  });

  @override
  int get coffeeTransitionKind => 1; // COFFEE_PPTX_TRANS_FADE

  @override
  String? get coffeeDirection => throughBlack ? '1' : null;
}

class CutTransition extends SlideTransition {
  final bool throughBlack;
  CutTransition({
    this.throughBlack = false,
    super.speed,
    super.advanceOnClick,
    super.advanceAfterTime,
  });

  @override
  int get coffeeTransitionKind => 5; // COFFEE_PPTX_TRANS_CUT

  @override
  String? get coffeeDirection => throughBlack ? '1' : null;
}

// --- Simple Empty Transitions ---

class CircleTransition extends SlideTransition {
  CircleTransition({super.speed, super.advanceOnClick, super.advanceAfterTime});

  @override
  int get coffeeTransitionKind => 7; // COFFEE_PPTX_TRANS_WHEEL
}

class DissolveTransition extends SlideTransition {
  DissolveTransition({
    super.speed,
    super.advanceOnClick,
    super.advanceAfterTime,
  });

  @override
  int get coffeeTransitionKind => 1; // COFFEE_PPTX_TRANS_FADE
}

class NewsflashTransition extends SlideTransition {
  NewsflashTransition({
    super.speed,
    super.advanceOnClick,
    super.advanceAfterTime,
  });

  @override
  int get coffeeTransitionKind => 8; // COFFEE_PPTX_TRANS_ZOOM
}

class PlusTransition extends SlideTransition {
  PlusTransition({super.speed, super.advanceOnClick, super.advanceAfterTime});

  @override
  int get coffeeTransitionKind => 4; // COFFEE_PPTX_TRANS_SPLIT
}

class RandomTransition extends SlideTransition {
  RandomTransition({super.speed, super.advanceOnClick, super.advanceAfterTime});

  @override
  int get coffeeTransitionKind => 1; // COFFEE_PPTX_TRANS_FADE
}

class WedgeTransition extends SlideTransition {
  WedgeTransition({super.speed, super.advanceOnClick, super.advanceAfterTime});

  @override
  int get coffeeTransitionKind => 7; // COFFEE_PPTX_TRANS_WHEEL
}

class DiamondTransition extends SlideTransition {
  DiamondTransition({
    super.speed,
    super.advanceOnClick,
    super.advanceAfterTime,
  });

  @override
  int get coffeeTransitionKind => 8; // COFFEE_PPTX_TRANS_ZOOM
}
