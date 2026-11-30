import 'dart:convert';
import 'dart:typed_data';

import 'package:file/file.dart';
import 'package:http/http.dart' as http;
import 'package:logging/logging.dart';
import 'package:open_xml/src/coffee/coffee_bridge.dart';
import 'package:open_xml/src/package/package.dart';
import 'package:open_xml/src/util/media_utils.dart';
import 'package:open_xml/src/validate/validate.dart';

import 'slide.dart';

enum PresentationAspectRatio {
  standard_4_3(9144000, 6858000),
  widescreen_16_9(12192000, 6858000),
  widescreen_16_10(10972800, 6858000),
  custom(0, 0);

  final int width;
  final int height;

  const PresentationAspectRatio(this.width, this.height);
}

class SlideRect {
  final int x;
  final int y;
  final int width;
  final int height;
  SlideRect(this.x, this.y, this.width, this.height);
}

/// High-level PresentationML (`.pptx`) deck backed by `coffee`.
class Presentation {
  final FileSystem _fs;
  final List<Slide> _slides = [];
  final _log = Logger('Presentation');
  Uint8List? _packageBytes;

  int _slideWidth = 9144000;
  int _slideHeight = 6858000;

  /// The document title written to `docProps/core.xml` (`<dc:title>`).
  String title = 'Presentation';

  List<Slide> get slides => _slides;
  int get slideWidth => _slideWidth;
  int get slideHeight => _slideHeight;

  Presentation._(this._fs);

  /// Creates a new empty Presentation.
  static Future<Presentation> create(FileSystem fs) async {
    await ensureCoffeeInitialized();
    return Presentation._(fs);
  }

  /// Opens an existing Presentation.
  static Future<Presentation> open(File file) async {
    await ensureCoffeeInitialized();
    final bytes = Uint8List.fromList(await file.readAsBytes());
    final pres = Presentation._(file.fileSystem);
    pres._packageBytes = bytes;
    pres._hydrateFromBytes(bytes);
    return pres;
  }

  void _hydrateFromBytes(Uint8List bytes) {
    final deck = CoffeePptx.openMem(bytes);
    final pkg = CoffeePackage.openMem(bytes);
    try {
      final sz = deck.slideSize;
      if (sz.cxEmu > 0) _slideWidth = sz.cxEmu;
      if (sz.cyEmu > 0) _slideHeight = sz.cyEmu;
      final coreTitle = deck.getCoreProp('title');
      if (coreTitle != null && coreTitle.isNotEmpty) {
        title = coreTitle;
      }

      final count = deck.slideCount;
      for (var i = 0; i < count; i++) {
        final slide = _hydrateSlide(deck, pkg, i);
        _slides.add(slide);
      }
    } finally {
      pkg.close();
      deck.close();
    }
  }

  Slide _hydrateSlide(CoffeePptx deck, CoffeePackage pkg, int slideIdx) {
    final slide = Slide(slideIdx + 1);
    final slideNotes = deck.notes(slideIdx);
    if (slideNotes != null && slideNotes.isNotEmpty) {
      slide.addNote(slideNotes);
    }

    final cCount = deck.commentCount(slideIdx);
    for (var c = 0; c < cCount; c++) {
      final commentText = deck.getComment(slideIdx, c);
      if (commentText != null) {
        slide.addComment(commentText);
      }
    }

    final mediaTargets = _extractSlideMediaTargets(pkg, slideIdx);
    var picCursor = 0;

    final slideXmlPath = '/ppt/slides/slide${slideIdx + 1}.xml';
    final slideXml = pkg.hasPart(slideXmlPath)
        ? utf8.decode(pkg.readPart(slideXmlPath), allowMalformed: true)
        : '';
    final phByShapeId = _extractPlaceholderTypes(slideXml);

    final sCount = deck.shapeCount(slideIdx);
    for (var s = 0; s < sCount; s++) {
      final bounds = deck.shapeBounds(slideIdx, s);
      final kind = deck.shapeType(slideIdx, s);
      final sid = deck.shapeId(slideIdx, s);
      var phType = phByShapeId[sid];
      if (kind == 2) {
        final mediaPath = picCursor < mediaTargets.length
            ? mediaTargets[picCursor++]
            : 'ppt/media/image${picCursor++ + 1}.png';
        slide.elements.add(
          SlideImage(
            path: mediaPath,
            x: bounds.xEmu,
            y: bounds.yEmu,
            width: bounds.cxEmu,
            height: bounds.cyEmu,
            placeholderType: phType,
          ),
        );
      } else {
        final txt = deck.shapeText(slideIdx, s);
        if (txt.isNotEmpty) {
          phType ??= _inferPlaceholderType(bounds);
          slide.elements.add(
            SlideTextBox(
              text: txt,
              x: bounds.xEmu,
              y: bounds.yEmu,
              width: bounds.cxEmu,
              height: bounds.cyEmu,
              placeholderType: phType,
            ),
          );
        }
      }
    }

    // Parse solid background color if present in the slide XML.
    if (slideXml.isNotEmpty) {
      final bgMatch = RegExp(
        r'<p:bg>.*?<a:solidFill>\s*<a:srgbClr\s+val="([0-9A-Fa-f]{6})"',
        dotAll: true,
      ).firstMatch(slideXml);
      if (bgMatch != null) {
        slide.setBackground(SolidColorBackground(OpenXmlColor(bgMatch.group(1)!)));
      }
    }

    return slide;
  }

  Map<int, String> _extractPlaceholderTypes(String slideXml) {
    final map = <int, String>{};
    if (slideXml.isEmpty) return map;
    final idRe = RegExp(r'<p:cNvPr[^>]*\bid="(\d+)"');
    final phRe = RegExp(r'<p:ph[^>]*\btype="([^"]+)"');
    for (final block in RegExp(
      r'<p:(sp|pic)\b[^>]*>(.*?)</p:\1>',
      dotAll: true,
    ).allMatches(slideXml)) {
      final body = block.group(2)!;
      final idMatch = idRe.firstMatch(body);
      final phMatch = phRe.firstMatch(body);
      final id = idMatch != null ? int.tryParse(idMatch.group(1)!) : null;
      final type = phMatch?.group(1);
      if (id != null && type != null) {
        map[id] = type;
      }
    }
    return map;
  }

  String? _inferPlaceholderType(CoffeePptxBounds bounds) {
    if (bounds.xEmu == 0 && bounds.yEmu == 0 && bounds.cyEmu == 1500002) {
      return 'ctrTitle';
    }
    if (bounds.xEmu == 0 && bounds.yEmu == 1500000 && bounds.cyEmu == 5358000) {
      return 'body';
    }
    return null;
  }

  List<String> _extractSlideMediaTargets(CoffeePackage pkg, int slideIdx) {
    final relsPath = '/ppt/slides/_rels/slide${slideIdx + 1}.xml.rels';
    if (!pkg.hasPart(relsPath)) return const [];
    final xml = utf8.decode(pkg.readPart(relsPath), allowMalformed: true);
    final targets = <String>[];
    for (final m in RegExp(r'Target="([^"]*media/[^"]+)"').allMatches(xml)) {
      var target = m.group(1)!;
      if (target.startsWith('../')) {
        target = 'ppt/${target.substring(3)}';
      } else if (target.startsWith('/')) {
        target = target.substring(1);
      }
      targets.add(target);
    }
    return targets;
  }

  /// Sets the dimensions of the presentation slides in EMUs.
  /// 1 inch = 914400 EMUs. 1 cm = 360000 EMUs.
  void setDimensions(int width, int height) {
    _slideWidth = width;
    _slideHeight = height;
  }

  /// Sets the aspect ratio of the presentation.
  void setAspectRatio(PresentationAspectRatio ratio) {
    if (ratio == PresentationAspectRatio.custom) return;
    _slideWidth = ratio.width;
    _slideHeight = ratio.height;
  }

  /// Resolves the bounding box of a slide element in EMUs.
  SlideRect resolveElementBounds(Slide slide, SlideElement element) {
    return SlideRect(
      element.x ?? 0,
      element.y ?? 0,
      element.width ?? 1000000,
      element.height ?? 1000000,
    );
  }

  /// Adds a slide to the presentation.
  Slide addSlide({String? layout}) {
    final slide = Slide(_slides.length + 1);
    _slides.add(slide);
    return slide;
  }

  /// Duplicates a slide from the presentation (e.g. `slide2.xml`) or appends a
  /// new slide when given a layout name (e.g. `slideLayout2.xml`).
  Future<void> addSlideFromSource(String source) async {
    final slideMatch = RegExp(r'slide(\d+)\.xml').firstMatch(source);
    if (_packageBytes != null && slideMatch != null) {
      final srcIdx = (int.tryParse(slideMatch.group(1)!) ?? 1) - 1;
      final deck = CoffeePptx.openMem(_packageBytes!);
      try {
        if (srcIdx >= 0 && srcIdx < deck.slideCount) {
          deck.copySlideFrom(deck, srcIdx);
          _packageBytes = deck.saveMem();
          _slides.clear();
          _hydrateFromBytes(_packageBytes!);
          return;
        }
      } finally {
        deck.close();
      }
    }
    addSlide(layout: source);
  }

  /// Returns a list of paths to all media files in the presentation
  /// (e.g. `ppt/media/image1.png`).
  Future<List<String>> getMediaFiles() async {
    final bytes = _packageBytes;
    if (bytes == null) return [];
    final pkg = CoffeePackage.openMem(bytes);
    try {
      final result = <String>[];
      for (final raw in pkg.partPaths) {
        final rel = raw.startsWith('/') ? raw.substring(1) : raw;
        if (rel.startsWith('ppt/media/')) {
          result.add(rel);
        }
      }
      return result;
    } finally {
      pkg.close();
    }
  }

  /// Reads media bytes from the package.
  Future<List<int>> readMediaBytes(String path) async {
    final bytes = _packageBytes;
    if (bytes == null) {
      throw FileSystemException('Part not found', path);
    }
    final pkg = CoffeePackage.openMem(bytes);
    try {
      final norm = normalizeOpcPartPath(path);
      if (!pkg.hasPart(norm)) {
        throw FileSystemException('Part not found', path);
      }
      return pkg.readPart(norm);
    } finally {
      pkg.close();
    }
  }

  /// Removes unused parts from the underlying presentation package and returns
  /// the relative paths of all removed parts.
  Future<List<String>> cleanUnusedFiles() async {
    final bytes = _packageBytes;
    if (bytes == null) return [];
    final pkg = CoffeePackage.openMem(bytes);
    try {
      final before = pkg.partPaths.toSet();
      pkg.cleanUnusedParts();
      final after = pkg.partPaths.toSet();
      _packageBytes = pkg.saveMem();
      return before
          .difference(after)
          .map((p) => p.startsWith('/') ? p.substring(1) : p)
          .toList();
    } finally {
      pkg.close();
    }
  }

  /// Validates the presentation via `CoffeeValidator`.
  Future<(bool, List<String>)> validate() async {
    final bytes = await _buildBytes();
    return await validateBytes(bytes);
  }

  /// Releases resources associated with this presentation.
  Future<void> close() async {
    _packageBytes = null;
    _log.info('Presentation closed successfully');
  }

  /// Saves the presentation to [outputFile].
  ///
  /// Remote `http://` / `https://` image/video paths are fetched using
  /// [httpClient] (or a temporary `http.Client`) before embedding into the deck.
  /// Set [validate] to `false` to skip the post-save full-archive validation
  /// pass (useful for high-throughput batch exports).
  Future<void> save(
    File outputFile, {
    http.Client? httpClient,
    bool validate = true,
  }) async {
    _log.info('Saving presentation to ${outputFile.path}');
    final bytes = await _buildBytes(
      targetFs: outputFile.fileSystem,
      httpClient: httpClient,
    );
    _packageBytes = bytes;
    await outputFile.parent.create(recursive: true);
    await outputFile.writeAsBytes(bytes);

    if (validate) {
      final (isValid, messages) = await validateBytes(bytes);
      if (!isValid) {
        _log.warning('Validation failed:');
        for (final msg in messages) {
          _log.warning(msg);
        }
      }
    }
    _log.info('Presentation saved successfully');
  }

  Future<Uint8List> _buildBytes({
    FileSystem? targetFs,
    http.Client? httpClient,
  }) async {
    final mediaData = await _resolveMedia(
      targetFs ?? _fs,
      httpClient: httpClient,
    );

    final deck = CoffeePptx.createBlank();
    try {
      deck.setSlideSize(_slideWidth, _slideHeight);
      if (title.isNotEmpty) {
        deck.setCoreProp('title', title);
      }

      for (var i = 0; i < _slides.length; i++) {
        final slide = _slides[i];
        final slideIdx = i == 0 ? 0 : deck.addSlide();
        _applySlide(deck, slideIdx, slide, mediaData);
      }

      return deck.saveMem();
    } finally {
      deck.close();
    }
  }

  void _applySlide(
    CoffeePptx deck,
    int slideIdx,
    Slide slide,
    Map<String, Uint8List> mediaData,
  ) {
    final bg = slide.background;
    if (bg != null) {
      _applyBackground(deck, slideIdx, bg, mediaData);
    }

    for (final el in slide.elements) {
      if (el is SlideTextBox) {
        _applyTextBox(deck, slideIdx, slide, el);
      } else if (el is SlideImage) {
        final bytes = el.bytes ?? mediaData[el.path];
        if (bytes != null) {
          final x = el.x ?? 0;
          final y = el.y ?? 0;
          final w = el.width ?? 1828800;
          final h = el.height ?? 1828800;
          deck.addImageMem(slideIdx, bytes, x, y, w, h);
        }
      } else if (el is SlideVideo) {
        final bytes = mediaData[el.path];
        if (bytes != null) {
          final x = el.x ?? 0;
          final y = el.y ?? 0;
          final w = el.width ?? 3657600;
          final h = el.height ?? 2743200;
          deck.addVideo(slideIdx, bytes, x, y, w, h);
        }
      } else if (el is SlideShape) {
        final rect = resolveElementBounds(slide, el);
        deck.addTextBox(slideIdx, rect.x, rect.y, rect.width, rect.height, '');
      }
    }

    for (final t in slide.titles) {
      final id = deck.addTextBox(slideIdx, 0, 0, _slideWidth, 1500000, '');
      deck.shapeAddRun(slideIdx, id, t, fontPt: 40.0, bold: true);
    }
    for (var i = 0; i < slide.texts.length; i++) {
      final yOffset = 2000000 + (i * 1000000);
      deck.addTextBox(
        slideIdx,
        1000000,
        yOffset,
        _slideWidth - 2000000,
        1000000,
        slide.texts[i],
      );
    }

    if (slide.notes != null) {
      deck.setNotes(slideIdx, slide.notes!);
    }

    for (final c in slide.comments) {
      deck.addComment(
        slideIdx,
        c.author,
        c.initials,
        c.text,
        datetimeW3c: c.isoDate,
      );
    }

    final tr = slide.transition;
    if (tr != null) {
      deck.setTransition(
        slideIdx,
        tr.coffeeTransitionKind,
        speed: tr.coffeeSpeed,
        direction: tr.coffeeDirection,
        advanceOnClick: tr.advanceOnClick,
        advanceAfterTimeMs: tr.advanceAfterTime,
      );
    }
  }

  void _applyTextBox(
    CoffeePptx deck,
    int slideIdx,
    Slide slide,
    SlideTextBox el,
  ) {
    if (el.runs.isEmpty) return;
    final rect = resolveElementBounds(slide, el);
    final shapeId = deck.addTextBox(
      slideIdx,
      rect.x,
      rect.y,
      rect.width,
      rect.height,
      '',
    );
    final shapeIdx = deck.shapeCount(slideIdx) - 1;
    for (final run in el.runs) {
      final fontPt = run.fontSize == null
          ? 0.0
          : (run.fontSize! >= 1000
              ? run.fontSize! / 100.0
              : run.fontSize!.toDouble());
      final rgb24 = run.color != null ? _parseRgb24(run.color!) : 0xFFFFFFFF;
      deck.shapeAddRun(
        slideIdx,
        shapeId,
        run.text,
        fontFamily: run.fontFamily ?? el.fontFamily,
        fontPt: fontPt,
        rgb24: rgb24,
        bold: run.isBold,
        italic: run.isItalic,
        url: run.url,
      );
    }
    if (el.align != null || el.verticalAlign != null) {
      deck.setShapeTextAlign(
        slideIdx,
        shapeIdx,
        hAlign: el.align,
        vAnchor: el.verticalAlign,
      );
    }
  }

  void _applyBackground(
    CoffeePptx deck,
    int slideIdx,
    SlideBackground bg,
    Map<String, Uint8List> mediaData,
  ) {
    switch (bg) {
      case SolidColorBackground(:final color):
        deck.setBgSolid(slideIdx, _parseRgb24(color.value));
      case LinearGradientBackground(:final stops, :final angle):
        deck.setBgGradientEx(
          slideIdx,
          isRadial: false,
          angleDeg: angle,
          stops: _mapStops(stops),
        );
      case RadialGradientBackground(:final stops, :final pathType):
        final pathOrd = switch (pathType) {
          PathShadeType.circle => 0,
          PathShadeType.rect => 1,
          PathShadeType.shape => 2,
        };
        deck.setBgGradientEx(
          slideIdx,
          isRadial: true,
          pathType: pathOrd,
          stops: _mapStops(stops),
        );
      case ImageBackground(
          :final imagePath,
          :final bytes,
          :final mode,
          :final crop,
          :final alpha,
          :final duotoneColor,
        ):
        final imgBytes = bytes ?? mediaData[imagePath];
        if (imgBytes == null) return;
        final alphaPct = alpha != null ? (alpha * 100000).round() : 100000;
        deck.setBgImage(
          slideIdx,
          imgBytes,
          tileMode: mode is ImageTileMode,
          cropL: crop?.l ?? 0,
          cropT: crop?.t ?? 0,
          cropR: crop?.r ?? 0,
          cropB: crop?.b ?? 0,
          alphaPct: alphaPct,
          duotoneRgb:
              duotoneColor != null ? _parseRgb24(duotoneColor.value) : null,
        );
      case GradientBackground(:final stops):
        deck.setBgGradientEx(
          slideIdx,
          isRadial: false,
          stops: _mapStops(stops),
        );
    }
  }

  List<CoffeePptxGradStop> _mapStops(List<GradientStop> stops) => stops
      .map(
        (s) => CoffeePptxGradStop(
          posPct: s.position,
          rgb24: _parseRgb24(s.color.value),
        ),
      )
      .toList(growable: false);

  static int _parseRgb24(String raw) {
    var hex = raw.trim().toUpperCase();
    if (hex.startsWith('#')) hex = hex.substring(1);
    if (hex.length == 8) hex = hex.substring(2);
    if (hex.length == 3) {
      hex = '${hex[0]}${hex[0]}${hex[1]}${hex[1]}${hex[2]}${hex[2]}';
    }
    return int.tryParse(hex, radix: 16) ?? 0x000000;
  }

  Future<Map<String, Uint8List>> _resolveMedia(
    FileSystem targetFs, {
    http.Client? httpClient,
  }) async {
    final mediaData = <String, Uint8List>{};
    final allPaths = <String>{};
    for (final slide in _slides) {
      allPaths.addAll(slide.getAllReferencedMediaPaths());
    }
    if (allPaths.isEmpty) return mediaData;

    final hasRemote = allPaths.any(
      (p) => p.startsWith('http://') || p.startsWith('https://'),
    );
    final client = hasRemote ? (httpClient ?? http.Client()) : null;
    final ownsClient = hasRemote && httpClient == null;

    try {
      for (final path in allPaths) {
        if (path.startsWith('http://') || path.startsWith('https://')) {
          try {
            final response = await client!.get(Uri.parse(path));
            if (response.statusCode == 200) {
              mediaData[path] = response.bodyBytes;
              MediaUtils.detectExtension(response.bodyBytes);
            } else {
              _log.warning(
                'Failed to fetch media: $path (${response.statusCode})',
              );
            }
          } catch (e) {
            _log.severe('Error fetching media: $path', e);
          }
        } else {
          final file = _fs.file(path);
          if (await file.exists()) {
            mediaData[path] = Uint8List.fromList(await file.readAsBytes());
          } else if (targetFs != _fs && await targetFs.file(path).exists()) {
            mediaData[path] =
                Uint8List.fromList(await targetFs.file(path).readAsBytes());
          } else if (_packageBytes != null) {
            final pkg = CoffeePackage.openMem(_packageBytes!);
            try {
              final norm = normalizeOpcPartPath(path);
              if (pkg.hasPart(norm)) {
                mediaData[path] = pkg.readPart(norm);
              }
            } finally {
              pkg.close();
            }
          } else {
            _log.warning('Media file not found: $path');
          }
        }
      }
    } finally {
      if (ownsClient) {
        client?.close();
      }
    }
    return mediaData;
  }
}
