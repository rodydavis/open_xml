import 'paragraph_element.dart';

/// A formatted text run inside a Word [Paragraph].
class Run implements ParagraphElement {
  String text;
  bool bold;
  bool italic;
  String? color;
  double? fontSize;

  Run({
    required this.text,
    this.bold = false,
    this.italic = false,
    this.color,
    this.fontSize,
  });
}
