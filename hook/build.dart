// SPDX-License-Identifier: Apache-2.0
// Dart Native Assets build hook compiling vendored third_party/coffee/coffee.h.

import 'dart:io';

import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';
import 'package:native_toolchain_c/native_toolchain_c.dart';

Future<void> _buildLibrary(
  BuildInput input,
  BuildOutputBuilder output,
  Uri header,
) async {
  final builder = CBuilder.library(
    name: 'coffee',
    assetName: 'src/coffee/coffee_native_asset.dart',
    sources: const <String>['third_party/coffee/coffee_impl.c'],
    includes: const <String>['third_party/coffee'],
    std: input.config.code.targetOS == OS.windows ? 'c11' : 'c99',
    frameworks: const <String>[],
  );
  await builder.run(input: input, output: output);
  output.dependencies.add(header);
}

Future<void> main(List<String> args) async {
  await build(args, (input, output) async {
    if (!input.config.buildCodeAssets) return;
    final header = input.packageRoot.resolve('third_party/coffee/coffee.h');
    if (!File.fromUri(header).existsSync()) {
      throw StateError('Missing vendored coffee.h: ${header.path}');
    }
    await _buildLibrary(input, output, header);
  });
}
