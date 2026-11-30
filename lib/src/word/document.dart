import 'dart:typed_data';

import 'package:file/file.dart';
import 'package:logging/logging.dart';
import 'package:open_xml/src/coffee/coffee_bridge.dart';
import 'package:open_xml/src/shared/comment.dart';
import 'package:open_xml/src/validate/validate.dart';
import 'package:open_xml/src/word/paragraph.dart';
import 'package:open_xml/src/word/run.dart';

/// High-level WordprocessingML (`.docx`) document backed by `coffee`.
class WordDocument {
  CoffeeDocx _doc;
  final FileSystem _fs;
  final List<Paragraph> _paragraphs = [];
  final List<Comment> _comments = [];
  final _log = Logger('WordDocument');
  final List<String> _syncedParaSnapshots = [];
  final Set<Comment> _syncedComments = {};
  int _syncedCommentCount = 0;

  WordDocument._(this._doc, this._fs);

  /// Creates a new, blank Word Document.
  static Future<WordDocument> create(FileSystem fs) async {
    await ensureCoffeeInitialized();
    return WordDocument._(CoffeeDocx.createBlank(), fs);
  }

  /// Opens an existing Word Document.
  static Future<WordDocument> open(File file, {FileSystem? fs}) async {
    await ensureCoffeeInitialized();
    final fileSystem = fs ?? file.fileSystem;
    final bytes = Uint8List.fromList(await file.readAsBytes());
    final coffeeDoc = CoffeeDocx.openMem(bytes);
    final doc = WordDocument._(coffeeDoc, fileSystem);
    doc._hydrateFromCoffee();
    return doc;
  }

  void _hydrateFromCoffee() {
    final pCount = _doc.paragraphCount;
    for (var i = 0; i < pCount; i++) {
      final styleId = _doc.paragraphStyleId(i);
      final p = Paragraph(styleId: styleId);
      final rCount = _doc.paragraphRunCount(i);
      if (rCount > 0) {
        for (var r = 0; r < rCount; r++) {
          final runText = _doc.paragraphRunText(i, r);
          if (runText.isNotEmpty) {
            p.addRun(Run(text: runText));
          }
        }
      } else {
        final fullText = _doc.paragraphText(i);
        if (fullText.isNotEmpty) {
          p.addRun(Run(text: fullText));
        }
      }
      // CoffeeDocx.createBlank() seeds a leading empty unstyled paragraph;
      // omit it when subsequent content paragraphs are present.
      if (i == 0 && pCount > 1 && styleId == null && p.text.isEmpty) {
        continue;
      }
      _paragraphs.add(p);
      _syncedParaSnapshots.add(_paragraphSnapshot(p));
    }

    final cCount = _doc.commentCount;
    for (var i = 0; i < cCount; i++) {
      final c = _doc.getComment(i);
      final comment = Comment(
        id: c.id,
        text: c.text,
        author: c.author,
        date: DateTime.tryParse(c.date),
      );
      _comments.add(comment);
      _syncedComments.add(comment);
    }
    _syncedCommentCount = _comments.length;
  }

  /// Paragraphs in the document.
  List<Paragraph> get paragraphs => _paragraphs;

  /// Returns the plain text content of the document.
  ///
  /// Paragraphs are separated by newlines.
  String get text => _paragraphs.map((p) => p.text).join('\n');

  /// Adds a paragraph to the document.
  void addParagraph(Paragraph paragraph) {
    _paragraphs.add(paragraph);
  }

  /// Comments in the document.
  List<Comment> get comments => _comments;

  /// Adds a comment to the document.
  ///
  /// Returns the created [Comment] object, which can be attached to a [Paragraph].
  Comment addComment(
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
    return comment;
  }

  static String? _normalizeRunColor(String? raw) {
    if (raw == null) return null;
    var s = raw.trim();
    if (s.isEmpty) return null;
    if (s.toLowerCase() == 'auto') return 'auto';
    if (s.startsWith('#')) s = s.substring(1);
    if (!RegExp(r'^[0-9A-Fa-f]+$').hasMatch(s)) return null;
    if (s.length == 3) {
      return '${s[0]}${s[0]}${s[1]}${s[1]}${s[2]}${s[2]}'.toUpperCase();
    }
    if (s.length == 6) return s.toUpperCase();
    if (s.length == 8) return s.substring(2).toUpperCase();
    return null;
  }

  static int _normalizeFontSizeHalfPt(double? fontSize) {
    if (fontSize == null || fontSize.isNaN || fontSize.isInfinite) return 0;
    if (fontSize <= 0) return 0;
    return (fontSize * 2).round();
  }

  static String _paragraphSnapshot(Paragraph p) {
    final buf = StringBuffer()
      ..write(p.styleId ?? '')
      ..write('|')
      ..write(p.comment?.id ?? '')
      ..write(':')
      ..write(p.comment?.text ?? '')
      ..write(':')
      ..write(p.comment?.author ?? '');
    for (final el in p.elements) {
      buf.write('|');
      if (el is Run) {
        buf.write('R:${el.text}:${el.bold}:${el.italic}:${el.color}:${el.fontSize}');
      } else if (el is ParagraphHyperlink) {
        buf.write('H:${el.url}:${el.text}');
      } else if (el is ParagraphImage) {
        buf.write('I:${el.path}:${el.width}:${el.height}');
      }
    }
    return buf.toString();
  }

  bool _hasExistingMutations() {
    if (_paragraphs.length < _syncedParaSnapshots.length) return true;
    if (_comments.length < _syncedCommentCount) return true;
    for (var i = 0; i < _syncedParaSnapshots.length; i++) {
      if (_paragraphSnapshot(_paragraphs[i]) != _syncedParaSnapshots[i]) {
        return true;
      }
    }
    return false;
  }

  void _resetCoffeeDoc() {
    _doc.close();
    _doc = CoffeeDocx.createBlank();
    _syncedParaSnapshots.clear();
    _syncedComments.clear();
    _syncedCommentCount = 0;
  }

  Future<void> _syncNewParagraphs(FileSystem fs) async {
    if (_hasExistingMutations()) {
      _resetCoffeeDoc();
    }
    while (_syncedParaSnapshots.length < _paragraphs.length) {
      final p = _paragraphs[_syncedParaSnapshots.length];
      await _appendParagraphToCoffee(p, fs);
      _syncedParaSnapshots.add(_paragraphSnapshot(p));
    }
    _syncUnattachedComments();
    _syncedCommentCount = _comments.length;
  }

  void _syncUnattachedComments() {
    for (final c in _comments) {
      if (_syncedComments.contains(c)) continue;
      final isAttached = _paragraphs.any((p) => identical(p.comment, c));
      if (isAttached) continue;
      if (_doc.paragraphCount > 0) {
        _doc.paragraphAddComment(
          0,
          author: c.author,
          initials: c.initials,
          dateIso: c.isoDate,
          text: c.text,
        );
      }
      _syncedComments.add(c);
    }
  }

  Future<void> _appendParagraphToCoffee(Paragraph p, FileSystem fs) async {
    int? firstParaIdx;
    final elements = p.elements;
    if (elements.isEmpty) {
      firstParaIdx = _doc.addEmptyParagraph(styleId: p.styleId);
    } else {
      int? currentParaIdx;
      for (final el in elements) {
        if (el is Run) {
          currentParaIdx ??= _doc.addEmptyParagraph(styleId: p.styleId);
          firstParaIdx ??= currentParaIdx;
          _doc.addRun(
            currentParaIdx,
            el.text,
            sizeHalfPt: _normalizeFontSizeHalfPt(el.fontSize),
            bold: el.bold,
            italic: el.italic,
            colorHex: _normalizeRunColor(el.color),
          );
        } else if (el is ParagraphHyperlink) {
          final display = el.text.isNotEmpty ? el.text : el.url;
          _doc.addHyperlink(el.url, display);
          firstParaIdx ??= _doc.paragraphCount - 1;
          currentParaIdx = null;
        } else if (el is ParagraphImage) {
          await _appendImageElement(el, fs);
          if (_doc.paragraphCount > 0) {
            firstParaIdx ??= _doc.paragraphCount - 1;
          }
          currentParaIdx = null;
        }
      }
    }

    final comment = p.comment;
    if (comment != null) {
      final targetIdx = firstParaIdx ?? _doc.addEmptyParagraph(styleId: p.styleId);
      _doc.paragraphAddComment(
        targetIdx,
        author: comment.author,
        initials: comment.initials,
        dateIso: comment.isoDate,
        text: comment.text,
      );
      _syncedComments.add(comment);
    }
  }

  Future<void> _appendImageElement(ParagraphImage el, FileSystem fs) async {
    if (el.path.startsWith('http://') || el.path.startsWith('https://')) return;
    final imgFile = fs.file(el.path);
    if (!await imgFile.exists()) return;
    final imgBytes = Uint8List.fromList(await imgFile.readAsBytes());
    _doc.addImageMem(
      imgBytes,
      el.width > 0 ? el.width : 0,
      el.height > 0 ? el.height : 0,
    );
  }

  /// Releases native/WASM resources.
  Future<void> close() async {
    _doc.close();
    _log.info('Document closed successfully');
  }

  /// Validates the document via `CoffeeValidator`.
  Future<(bool, List<String>)> validate() async {
    await _syncNewParagraphs(_fs);
    final bytes = _doc.saveMem();
    return await validateBytes(bytes);
  }

  /// Simplifies tracked changes in the document by merging adjacent redlines.
  Future<(int, String)> simplifyRedlines() async {
    await _syncNewParagraphs(_fs);
    try {
      final count = _doc.simplifyRedlines();
      return (count, 'Simplified $count tracked changes');
    } catch (e) {
      return (0, 'Error: $e');
    }
  }

  /// Merges adjacent runs in the document with identical formatting.
  Future<(int, String)> mergeRuns() async {
    await _syncNewParagraphs(_fs);
    try {
      final count = _doc.mergeRuns();
      return (count, 'Merged $count runs');
    } catch (e) {
      return (0, 'Error: $e');
    }
  }

  /// Injects a new comment into the document.
  Future<(String, String)> injectComment({
    required int commentId,
    required String text,
    String author = 'OpenXML',
    String initials = 'C',
    int? parentId,
  }) async {
    await _syncNewParagraphs(_fs);
    try {
      final anchor = _paragraphs.isNotEmpty && _paragraphs.first.text.isNotEmpty
          ? _paragraphs.first.text
          : text;
      final id = _doc.addComment(anchor, author, text, initials: initials);
      final comment = Comment(
        id: id,
        text: text,
        author: author,
        initials: initials,
      );
      _comments.add(comment);
      _syncedComments.add(comment);
      _syncedCommentCount = _comments.length;
      return ('$id', 'Added comment $id');
    } catch (e) {
      return ('', 'Error: $e');
    }
  }

  /// Saves the document to the specified [outputFile].
  Future<void> save(File outputFile) async {
    _log.info('Saving Word document to ${outputFile.path}');
    await _syncNewParagraphs(outputFile.fileSystem);
    final bytes = _doc.saveMem();
    await outputFile.parent.create(recursive: true);
    await outputFile.writeAsBytes(bytes);

    final (isValid, messages) = await validateBytes(bytes);
    if (!isValid) {
      _log.warning('Validation failed:');
      for (final msg in messages) {
        _log.warning(msg);
      }
    }
    _log.info('Word document saved successfully');
  }
}
