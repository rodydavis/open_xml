import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:file/file.dart';
import 'package:logging/logging.dart';
import 'package:open_xml/src/coffee/coffee_bridge.dart';

/// Infers an OOXML/MIME content type for a package part path.
String inferPartContentType(String path) {
  final lower = path.toLowerCase();
  if (lower.endsWith('.rels')) {
    return 'application/vnd.openxmlformats-package.relationships+xml';
  }
  if (lower == '/word/document.xml' || lower == 'word/document.xml') {
    return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml';
  }
  if (lower == '/xl/workbook.xml' || lower == 'xl/workbook.xml') {
    return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml';
  }
  if (lower == '/ppt/presentation.xml' || lower == 'ppt/presentation.xml') {
    return 'application/vnd.openxmlformats-officedocument.presentationml.presentation.main+xml';
  }
  if (lower.endsWith('.xml')) return 'application/xml';
  if (lower.endsWith('.png')) return 'image/png';
  if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
  if (lower.endsWith('.gif')) return 'image/gif';
  if (lower.endsWith('.bmp')) return 'image/bmp';
  if (lower.endsWith('.webp')) return 'image/webp';
  if (lower.endsWith('.svg')) return 'image/svg+xml';
  if (lower.endsWith('.mp4')) return 'video/mp4';
  if (lower.endsWith('.mov')) return 'video/quicktime';
  if (lower.endsWith('.vml')) {
    return 'application/vnd.openxmlformats-officedocument.vmlDrawing';
  }
  return 'application/octet-stream';
}

/// Normalizes an OPC part path so both `word/document.xml` and
/// `/word/document.xml` map to `/word/document.xml`.
String normalizeOpcPartPath(String path) {
  var p = path.replaceAll(r'\', '/');
  while (p.startsWith('/')) {
    p = p.substring(1);
  }
  return '/$p';
}

class _PartBufferSink implements IOSink {
  final BytesBuilder _buffer = BytesBuilder(copy: false);
  final void Function(Uint8List bytes) _onClose;
  final Completer<void> _doneCompleter = Completer<void>();
  bool _closed = false;
  bool _hasError = false;

  @override
  Encoding encoding = utf8;

  _PartBufferSink(this._onClose);

  @override
  void add(List<int> data) {
    if (_closed) throw StateError('Sink is already closed');
    _buffer.add(data);
  }

  @override
  void addError(Object error, [StackTrace? stackTrace]) {
    _hasError = true;
    if (!_doneCompleter.isCompleted) {
      _doneCompleter.completeError(error, stackTrace);
    }
  }

  @override
  Future<void> addStream(Stream<List<int>> stream) async {
    await for (final chunk in stream) {
      add(chunk);
    }
  }

  @override
  Future<void> close() async {
    if (!_closed) {
      _closed = true;
      final bytes = _buffer.takeBytes();
      if (!_hasError) {
        try {
          _onClose(bytes);
          if (!_doneCompleter.isCompleted) {
            _doneCompleter.complete();
          }
        } catch (e, st) {
          if (!_doneCompleter.isCompleted) {
            _doneCompleter.completeError(e, st);
          }
        }
      }
    }
    return _doneCompleter.future;
  }

  @override
  Future<void> get done => _doneCompleter.future;

  @override
  Future<void> flush() async {}

  @override
  void write(Object? object) {
    add(encoding.encode(object.toString()));
  }

  @override
  void writeAll(Iterable<dynamic> objects, [String separator = '']) {
    var first = true;
    for (final obj in objects) {
      if (!first && separator.isNotEmpty) write(separator);
      write(obj);
      first = false;
    }
  }

  @override
  void writeCharCode(int charCode) {
    add(encoding.encode(String.fromCharCode(charCode)));
  }

  @override
  void writeln([Object? object = '']) {
    write(object);
    write('\n');
  }
}

/// High-level in-memory OPC ZIP package backed by `coffee`.
class OoxmlPackage {
  final CoffeePackage _pkg;
  final FileSystem _fs;
  final _log = Logger('OoxmlPackage');

  FileSystem get fileSystem => _fs;

  OoxmlPackage._(this._pkg, this._fs);

  /// Creates a new empty OPC package in memory.
  static Future<OoxmlPackage> create(FileSystem fs) async {
    await ensureCoffeeInitialized();
    final pkg = CoffeePackage.createBlank();
    Logger('OoxmlPackage').fine('Created new in-memory coffee package');
    return OoxmlPackage._(pkg, fs);
  }

  /// Opens an existing OOXML file into an in-memory OPC package.
  static Future<OoxmlPackage> open(File file, {FileSystem? fs}) async {
    await ensureCoffeeInitialized();
    final fileSystem = fs ?? file.fileSystem;
    final bytes = await file.readAsBytes();
    final pkg = CoffeePackage.openMem(Uint8List.fromList(bytes));
    Logger('OoxmlPackage').fine('Opened existing package at ${file.path}');
    return OoxmlPackage._(pkg, fileSystem);
  }

  /// Opens an existing OOXML package from raw bytes.
  static Future<OoxmlPackage> openBytes(Uint8List bytes, FileSystem fs) async {
    await ensureCoffeeInitialized();
    return OoxmlPackage._(CoffeePackage.openMem(bytes), fs);
  }

  /// Creates a new part in the package at [path] (e.g., `word/document.xml`).
  /// Returns an [IOSink] that commits the part to the package when closed.
  Future<IOSink> createPart(String path, {String? contentType}) async {
    final norm = normalizeOpcPartPath(path);
    final ct = contentType ?? inferPartContentType(norm);
    _log.finer('Creating part: $norm');
    return _PartBufferSink((bytes) {
      _pkg.putPart(norm, ct, bytes);
    });
  }

  /// Writes raw bytes directly to a part at [path].
  Future<void> writePartBytes(
    String path,
    Uint8List bytes, {
    String? contentType,
  }) async {
    final norm = normalizeOpcPartPath(path);
    _pkg.putPart(norm, contentType ?? inferPartContentType(norm), bytes);
  }

  /// Writes a UTF-8 string directly to a part at [path].
  Future<void> writePartString(
    String path,
    String content, {
    String? contentType,
  }) async {
    await writePartBytes(
      path,
      Uint8List.fromList(utf8.encode(content)),
      contentType: contentType,
    );
  }

  /// Adds an existing file to the package at [path].
  Future<void> addFile(String path, File source) async {
    final bytes = await source.readAsBytes();
    await writePartBytes(path, Uint8List.fromList(bytes));
    _log.finer('Added file $path from ${source.path}');
  }

  /// Checks if a part exists in the package.
  Future<bool> hasPart(String path) async {
    return _pkg.hasPart(normalizeOpcPartPath(path));
  }

  /// Reads a part as bytes.
  Future<Uint8List> readPartAsBytes(String path) async {
    final norm = normalizeOpcPartPath(path);
    if (!_pkg.hasPart(norm)) {
      throw FileSystemException('Part not found', path);
    }
    return _pkg.readPart(norm);
  }

  /// Reads a part as a UTF-8 string.
  Future<String> readPartAsString(String path) async {
    return utf8.decode(await readPartAsBytes(path));
  }

  /// Removes a part from the package.
  Future<void> removePart(String path) async {
    _pkg.removePart(normalizeOpcPartPath(path));
  }

  /// Removes unreferenced parts and returns the number of removed parts.
  Future<int> cleanUnusedParts() async {
    return _pkg.cleanUnusedParts();
  }

  /// Serializes the package to ZIP bytes in memory.
  Future<Uint8List> saveToBytes() async {
    return _pkg.saveMem();
  }

  /// Saves the package to [outputFile].
  Future<void> save(File outputFile) async {
    _log.info('Saving package to ${outputFile.path}');
    final bytes = _pkg.saveMem();
    await outputFile.parent.create(recursive: true);
    await outputFile.writeAsBytes(bytes);
    _log.fine('Package saved successfully');
  }

  /// Lists all parts in the package under [pathPrefix] (e.g. `ppt/media`).
  /// Returns relative paths without a leading slash (e.g. `ppt/media/image1.png`).
  Future<List<String>> listParts([String pathPrefix = '']) async {
    var prefix = pathPrefix.replaceAll(r'\', '/');
    while (prefix.startsWith('/')) {
      prefix = prefix.substring(1);
    }
    while (prefix.endsWith('/')) {
      prefix = prefix.substring(0, prefix.length - 1);
    }

    final result = <String>[];
    for (final raw in _pkg.partPaths) {
      final rel = raw.startsWith('/') ? raw.substring(1) : raw;
      if (prefix.isEmpty || rel == prefix || rel.startsWith('$prefix/')) {
        result.add(rel);
      }
    }
    return result;
  }

  /// Releases native/WASM resources associated with this package.
  Future<void> close() async {
    _pkg.close();
    _log.fine('Closed in-memory coffee package');
  }
}
