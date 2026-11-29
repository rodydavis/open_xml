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
  final CoffeeDocx _doc;
  final FileSystem _fs;
  final List<Paragraph> _paragraphs = [];
  final List<Comment> _comments = [];
  final _log = Logger('WordDocument');
  int _syncedParagraphCount = 0;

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
    }
    _syncedParagraphCount = _paragraphs.length;

    final cCount = _doc.commentCount;
    for (var i = 0; i < cCount; i++) {
      final c = _doc.getComment(i);
      _comments.add(
        Comment(
          id: c.id,
          text: c.text,
          author: c.author,
          date: DateTime.tryParse(c.date),
        ),
      );
    }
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

  Future<void> _syncNewParagraphs(FileSystem fs) async {
    while (_syncedParagraphCount < _paragraphs.length) {
      final p = _paragraphs[_syncedParagraphCount++];
      await _appendParagraphToCoffee(p, fs);
    }
  }

  Future<void> _appendParagraphToCoffee(Paragraph p, FileSystem fs) async {
    final elements = p.elements;
    if (elements.isEmpty) {
      _doc.addParagraph('', styleId: p.styleId);
    } else {
      int? currentParaIdx;
      for (final el in elements) {
        if (el is Run) {
          if (currentParaIdx == null) {
            _doc.addParagraph('', styleId: p.styleId);
            currentParaIdx = _doc.paragraphCount - 1;
          }
          _doc.addRun(
            currentParaIdx,
            el.text,
            sizeHalfPt: el.fontSize != null ? (el.fontSize! * 2).round() : 0,
            bold: el.bold,
            italic: el.italic,
            colorHex: el.color,
          );
        } else if (el is ParagraphHyperlink) {
          final display = el.text.isNotEmpty ? el.text : el.url;
          _doc.addHyperlink(el.url, display);
          currentParaIdx = null;
        } else if (el is ParagraphImage) {
          if (!el.path.startsWith('http://') &&
              !el.path.startsWith('https://')) {
            final imgFile = fs.file(el.path);
            if (await imgFile.exists()) {
              final imgBytes = Uint8List.fromList(await imgFile.readAsBytes());
              _doc.addImageMem(
                imgBytes,
                el.width > 0 ? el.width : 1000000,
                el.height > 0 ? el.height : 1000000,
              );
            }
          }
          currentParaIdx = null;
        }
      }
    }

    final comment = p.comment;
    if (comment != null) {
      final spanned = p.text.isNotEmpty ? p.text : ' ';
      _doc.addComment(
        spanned,
        comment.author,
        comment.text,
        initials: comment.initials,
      );
    }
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
      _comments.add(
        Comment(id: id, text: text, author: author, initials: initials),
      );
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
