import 'package:file/memory.dart';
import 'package:open_xml/open_xml.dart';
import 'package:open_xml/src/package/package.dart';
import 'package:test/test.dart';

Future<String> _renderTransitionXml(SlideTransition transition) async {
  final fs = MemoryFileSystem();
  final pres = await Presentation.create(fs);
  pres.addSlide().setTransition(transition);
  final outFile = fs.file('/transition_test.pptx');
  await pres.save(outFile);
  await pres.close();

  final pkg = await OoxmlPackage.open(outFile);
  final xml = await pkg.readPartAsString('ppt/slides/slide1.xml');
  await pkg.close();
  return xml;
}

void main() {
  group('SlideTransition', () {
    test('PushTransition generates valid transition XML', () async {
      final xml = await _renderTransitionXml(
        PushTransition(
          direction: TransitionSideDirection.r,
          speed: TransitionSpeed.fast,
        ),
      );
      expect(xml, contains('<p:transition'));
      expect(xml, contains('spd="fast"'));
      expect(xml, contains('<p:push'));
    });

    test('WipeTransition generates valid transition XML', () async {
      final xml = await _renderTransitionXml(
        WipeTransition(
          direction: TransitionSideDirection.d,
          speed: TransitionSpeed.slow,
        ),
      );
      expect(xml, contains('<p:transition'));
      expect(xml, contains('spd="slow"'));
      expect(xml, contains('<p:wipe'));
    });

    test('FadeTransition generates valid transition XML', () async {
      final xml = await _renderTransitionXml(FadeTransition());
      expect(xml, contains('<p:transition'));
      expect(xml, contains('<p:fade'));
    });

    test('CoverTransition generates valid transition XML', () async {
      final xml = await _renderTransitionXml(CoverTransition());
      expect(xml, contains('<p:transition'));
      expect(xml, contains('<p:cover'));
    });

    test('Deprecated P_ST_* aliases remain source-compatible', () {
      // ignore: deprecated_member_use_from_same_package
      final transition = PushTransition(
        // ignore: deprecated_member_use_from_same_package
        direction: P_ST_TransitionSideDirectionType.r,
        // ignore: deprecated_member_use_from_same_package
        speed: P_ST_TransitionSpeed.fast,
      );
      expect(transition.speed, equals(TransitionSpeed.fast));
      expect(transition.direction, equals(TransitionSideDirection.r));
    });
  });
}
