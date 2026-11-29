import 'run.dart';

/// Base type for elements inside a Word [Paragraph].
abstract class ParagraphElement {}

/// A hyperlink inside a Word [Paragraph].
class ParagraphHyperlink implements ParagraphElement {
  final String url;
  final List<Run> runs = [];

  ParagraphHyperlink(this.url);

  void addRun(Run run) {
    runs.add(run);
  }

  /// Concatenated display text of all runs inside this hyperlink.
  String get text => runs.map((r) => r.text).join();
}

/// An inline image inside a Word [Paragraph].
class ParagraphImage implements ParagraphElement {
  final String path;
  final int width; // EMUs
  final int height; // EMUs

  ParagraphImage(this.path, {this.width = 0, this.height = 0});
}
