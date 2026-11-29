import 'package:open_xml/src/shared/comment.dart';

import 'paragraph_element.dart';
import 'run.dart';

export 'paragraph_element.dart';

/// A paragraph in a [WordDocument].
class Paragraph {
  final List<ParagraphElement> _elements = [];
  String? styleId;
  Comment? _comment;

  Paragraph({this.styleId});

  List<ParagraphElement> get elements => List.unmodifiable(_elements);

  /// Comment attached to this paragraph, if any.
  Comment? get comment => _comment;

  String get text {
    final buffer = StringBuffer();
    for (final element in _elements) {
      if (element is Run) {
        buffer.write(element.text);
      } else if (element is ParagraphHyperlink) {
        for (final run in element.runs) {
          buffer.write(run.text);
        }
      }
    }
    return buffer.toString();
  }

  void addRun(Run run) {
    _elements.add(run);
  }

  void addText(String text, {bool bold = false, bool italic = false}) {
    _elements.add(Run(text: text, bold: bold, italic: italic));
  }

  /// Adds a hyperlink to the paragraph.
  void addHyperlink(
    String text,
    String url, {
    bool bold = false,
    bool italic = false,
  }) {
    final link = ParagraphHyperlink(url);
    link.addRun(
      Run(
        text: text,
        bold: bold,
        italic: italic,
        color: '0563C1',
      ),
    );
    _elements.add(link);
  }

  /// Adds an inline image to the paragraph.
  void addImage(String path, {int width = 1000000, int height = 1000000}) {
    _elements.add(ParagraphImage(path, width: width, height: height));
  }

  /// Attaches a comment to this paragraph.
  void addComment(Comment comment) {
    _comment = comment;
  }
}
