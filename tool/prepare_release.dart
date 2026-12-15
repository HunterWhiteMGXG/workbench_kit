import 'dart:io';
import 'dart:isolate';

/// Creates a clean candidate outside the source tree and checks its pub file
/// list. Never performs an upload or changes the workspace publishing guard.
Future<void> main(List<String> args) async {
  if (args.length > 1 ||
      args.any((arg) {
        final uri = Uri.tryParse(arg);
        return uri == null ||
            uri.scheme != 'https' ||
            uri.host.isEmpty ||
            uri.userInfo.isNotEmpty ||
            uri.hasQuery ||
            uri.hasFragment;
      })) {
    throw ArgumentError('Expected an optional public HTTPS repository URL.');
  }
  final source = File('pubspec.yaml').readAsStringSync();
  if (!source.contains('name: workbench_kit') ||
      !source.contains('publish_to: none') ||
      !File('LICENSE').existsSync()) {
    throw StateError('Run from the protected Workbench Kit package root.');
  }
  final version = RegExp(
    r'^version: (\S+)',
    multiLine: true,
  ).firstMatch(source)!.group(1)!;
  // A directory under build/ inherits the repo's Git exclusions. Pub would
  // see an empty archive even if a nested .pubignore were present.
  final stage = Directory.systemTemp.createTempSync('workbench_kit-$version-');
  stdout.writeln('Candidate ${stage.absolute.path}');
  void copy(String path) {
    final from = File(path);
    final out = File('${stage.path}/$path'.replaceFirst('/docs/', '/doc/'));
    out.parent.createSync(recursive: true);
    if (path.endsWith('.md')) {
      out.writeAsStringSync(
        from
            .readAsStringSync()
            .replaceAll('](docs/', '](doc/')
            .replaceAll('](../docs/', '](../doc/'),
      );
    } else {
      from.copySync(out.path);
    }
  }

  for (final path in [
    'LICENSE',
    'README.md',
    'CHANGELOG.md',
    'analysis_options.yaml',
    'example/pubspec.yaml',
    'example/README.md',
    'example/analysis_options.yaml',
    'tool/check_examples.dart',
    'tool/check_web.cjs',
    'tool/check_presentation.cjs',
  ]) {
    copy(path);
  }
  for (final root in [
    'lib',
    'test',
    'docs',
    'example/lib',
    'example/test',
    'example/integration_test',
    'example/test_driver',
    'example/assets/fonts',
    'example/assets/samples',
    'example/web',
    'example/windows',
  ]) {
    for (final entity in Directory(
      root,
    ).listSync(recursive: true, followLinks: false)) {
      if (entity is! File) continue;
      final path = entity.path.replaceAll('\\', '/');
      if (path
          .split('/')
          .any(
            (part) =>
                part.startsWith('.') || part == 'ephemeral' || part == 'build',
          )) {
        continue;
      }
      if (root == 'docs' &&
          !RegExp(
            r'^docs/([^/]+\.md|images/[^/]+\.png|benchmarks/(?:[\w-]+/)*[\w-]+\.json)$',
          ).hasMatch(path)) {
        continue;
      }
      if (root == 'example/assets/fonts' &&
          !RegExp(
            r'/(?:WorkbenchSC\.ttf|roboto-regular\.ttf|RobotoMono-Regular\.ttf|TablerLab\.ttf|OFL\.txt|roboto_license\.txt|tabler_license\.txt)$',
          ).hasMatch(path)) {
        continue;
      }
      if (root == 'example/assets/samples' &&
          !RegExp(
            r'^example/assets/samples/(?:cover|splash|poster|banner|avatar|share|icon)\.jpg$',
          ).hasMatch(path)) {
        continue;
      }
      if (root == 'example/web' &&
          !RegExp(
            r'^example/web/(?:index\.html|manifest\.json|favicon\.png|icons/[^/]+\.png)$',
          ).hasMatch(path)) {
        continue;
      }
      if (root == 'example/windows' &&
          !RegExp(
            r'(CMakeLists\.txt|\.(cc|cpp|ico|rc|h|manifest|cmake))$',
            caseSensitive: false,
          ).hasMatch(path)) {
        continue;
      }
      if ((root == 'lib' ||
              root == 'test' ||
              root == 'example/lib' ||
              root == 'example/test' ||
              root == 'example/test_driver' ||
              root == 'example/integration_test') &&
          !path.endsWith('.dart')) {
        continue;
      }
      copy(path);
    }
  }

  // Keep the canonical repository by default. A fork may supply its own
  // URL without introducing a second repository field in the candidate.
  final repository = RegExp(r'^repository: [^\r\n]+', multiLine: true);
  final metadata = args.isEmpty
      ? source
      : source.replaceFirst(repository, 'repository: ${args.single}');
  final pubspec = metadata
      .replaceFirst(RegExp(r'^publish_to: none\r?\n', multiLine: true), '')
      .replaceAll('path: docs/', 'path: doc/');
  File('${stage.path}/pubspec.yaml').writeAsStringSync(pubspec);
  File(
    '${stage.path}/.pubignore',
  ).writeAsStringSync('.dart_tool/\nbuild/\n.flutter-plugins*\npubspec.lock\n');
  final sdk = File.fromUri(
    (await Isolate.resolvePackageUri(
      Uri.parse('package:flutter/widgets.dart'),
    ))!,
  ).parent.parent.parent.parent;
  final command = '${sdk.path}/bin/flutter${Platform.isWindows ? '.bat' : ''}';
  final process = await Process.start(
    command,
    ['pub', 'publish', '--dry-run'],
    workingDirectory: stage.absolute.path,
    runInShell: Platform.isWindows,
    mode: ProcessStartMode.inheritStdio,
  );
  exitCode = await process.exitCode;
}
