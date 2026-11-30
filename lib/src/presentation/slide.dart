import 'dart:typed_data';

import 'package:open_xml/src/shared/colors.dart';
import 'package:open_xml/src/shared/comment.dart';
import 'package:open_xml/src/shared/enums.dart';

import 'elements.dart';
import 'transition.dart';

export 'elements.dart';
export 'transition.dart';
export 'package:open_xml/src/shared/colors.dart';
export 'package:open_xml/src/shared/enums.dart';

/// Abstract base class for Slide Backgrounds.
sealed class SlideBackground {}

class SolidColorBackground extends SlideBackground {
  final OpenXmlColor color;
  SolidColorBackground(this.color);
}

class GradientStop {
  final OpenXmlColor color;
  final int position; // 0-100000 (0-100%)
  GradientStop(this.color, this.position);
}

abstract class GradientBackground extends SlideBackground {
  final List<GradientStop> stops;
  final bool? rotateWithShape;
  final TileFlipMode? flip;

  GradientBackground({required this.stops, this.rotateWithShape, this.flip});
}

class LinearGradientBackground extends GradientBackground {
  final int angle; // degrees (0-360)
  final bool scaled;

  LinearGradientBackground({
    required super.stops,
    this.angle = 0,
    this.scaled = false,
    super.rotateWithShape,
    super.flip,
  });
}

class RadialGradientBackground extends GradientBackground {
  final PathShadeType pathType;

  RadialGradientBackground({
    required super.stops,
    this.pathType = PathShadeType.circle,
    super.rotateWithShape,
    super.flip,
  });
}

// Image Background Classes

class ImageCrop {
  final int l, t, r, b; // Percentages * 1000 (0-100000)
  const ImageCrop({this.l = 0, this.t = 0, this.r = 0, this.b = 0});
}

sealed class ImageMode {}

class ImageStretchMode extends ImageMode {
  ImageStretchMode();
}

class ImageTileMode extends ImageMode {
  final int tx, ty; // EMUs
  final int sx, sy; // Percentage * 1000 (100000 = 100%)
  final RectAlignment align;
  final TileFlipMode flip;

  ImageTileMode({
    this.tx = 0,
    this.ty = 0,
    this.sx = 100000,
    this.sy = 100000,
    this.align = RectAlignment.tl,
    this.flip = TileFlipMode.none,
  });
}

class ImageBackground extends SlideBackground {
  final String imagePath;
  final Uint8List? bytes;
  final ImageMode mode;
  final ImageCrop? crop;
  final double? alpha; // 0.0 - 1.0 (multiplied by 100000)
  final OpenXmlColor? duotoneColor;

  ImageBackground(
    this.imagePath, {
    this.bytes,
    ImageMode? mode,
    this.crop,
    this.alpha,
    this.duotoneColor,
  }) : mode = mode ?? ImageStretchMode();

  ImageBackground.fromBytes(
    Uint8List this.bytes, {
    this.imagePath = '',
    ImageMode? mode,
    this.crop,
    this.alpha,
    this.duotoneColor,
  }) : mode = mode ?? ImageStretchMode();
}

/// A single slide inside a [Presentation].
class Slide {
  final int index;
  final List<String> _titles = [];
  final List<String> _texts = [];
  SlideBackground? _background;
  SlideTransition? _transition;
  String? _notes;
  final List<SlideElement> _elements = [];
  final List<Comment> _comments = [];

  List<String> get titles => _titles;
  List<String> get texts => _texts;
  List<SlideElement> get elements => _elements;
  List<Comment> get comments => List.unmodifiable(_comments);
  SlideBackground? get background => _background;
  SlideTransition? get transition => _transition;
  String? get notes => _notes;

  Slide(this.index);

  void addNote(String text) {
    _notes = text;
  }

  void addComment(
    String text, {
    String author = 'Author',
    String? initials,
    DateTime? date,
  }) {
    final comment = Comment(
      id: _comments.length + 1,
      text: text,
      author: author,
      initials: initials,
      date: date,
    );
    _comments.add(comment);
  }

  void addTitle(String text) {
    _elements.add(
      SlideTextBox(
        text: text,
        x: 0,
        y: 0,
        width: 9144000,
        height: 1500002,
        placeholderType: 'ctrTitle',
        placeholderIdx: 4294967295,
      ),
    );
  }

  void addText(String text) {
    _elements.add(
      SlideTextBox(
        text: text,
        x: 0,
        y: 1500000,
        width: 9144000,
        height: 5358000,
        placeholderType: 'body',
        placeholderIdx: 1,
      ),
    );
  }

  /// Adds a text box to the slide.
  void addTextBox({
    required String text,
    int? x,
    int? y,
    int? width,
    int? height,
    int? fontSize,
    bool isBold = false,
    bool isItalic = false,
    String? color,
    String? align,
    String? verticalAlign,
    String? fontFamily,
  }) {
    _elements.add(
      SlideTextBox(
        text: text,
        x: x,
        y: y,
        width: width,
        height: height,
        fontSize: fontSize,
        isBold: isBold,
        isItalic: isItalic,
        color: color,
        align: align,
        verticalAlign: verticalAlign,
        fontFamily: fontFamily,
      ),
    );
  }

  /// Adds an image to the slide at the specified position and size (in EMUs).
  void addImage({
    String path = '',
    Uint8List? bytes,
    int? x,
    int? y,
    int? width,
    int? height,
  }) {
    _elements.add(
      SlideImage(
        path: path,
        bytes: bytes,
        x: x,
        y: y,
        width: width,
        height: height,
      ),
    );
  }

  /// Adds a video to the slide at the specified position and size (in EMUs).
  void addVideo({
    required String path,
    int? x,
    int? y,
    int? width,
    int? height,
  }) {
    _elements.add(
      SlideVideo(path: path, x: x, y: y, width: width, height: height),
    );
  }

  /// Sets the background of the slide.
  void setBackground(SlideBackground bg) {
    _background = bg;
  }

  /// Sets the transition of the slide.
  void setTransition(SlideTransition transition) {
    _transition = transition;
  }

  /// Collects all media paths used in this slide (background + images + videos).
  Set<String> getAllReferencedMediaPaths() {
    final paths = <String>{};
    final bg = _background;
    if (bg is ImageBackground && bg.bytes == null && bg.imagePath.isNotEmpty) {
      paths.add(bg.imagePath);
    }
    for (final element in _elements) {
      if (element is SlideImage) {
        if (element.bytes == null && element.path.isNotEmpty) {
          paths.add(element.path);
        }
      } else if (element is SlideVideo) {
        paths.add(element.path);
      }
    }
    return paths;
  }

  /// Collects all hyperlink URLs referenced in text runs on this slide.
  Set<String> getAllReferencedHyperlinks() {
    final links = <String>{};
    for (final element in _elements) {
      if (element is SlideTextBox) {
        for (final run in element.runs) {
          if (run.url != null) {
            links.add(run.url!);
          }
        }
      }
    }
    return links;
  }
}
