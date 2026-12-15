import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards for the GitHub Pages deploy workflow. These pin the
/// properties that keep https://enonymous1.github.io/
/// flutter-barcode-wizard/ working: the project-subpath base
/// href, self-hosted CanvasKit (no Google CDN), and a split
/// deploy job that only deploys the uploaded artifact.
void main() {
  final workflow = File('.github/workflows/pages.yml').readAsStringSync();

  group('Pages workflow', () {
    test('builds web for the project Pages subpath', () {
      expect(
        workflow,
        contains(
          'flutter build web --release '
          '--base-href /flutter-barcode-wizard/ '
          '--no-web-resources-cdn',
        ),
      );
    });

    test('splits validate, build, and deploy jobs', () {
      expect(workflow, contains('  validate:'));
      expect(workflow, contains('  build:'));
      expect(workflow, contains('  deploy:'));
      expect(workflow, contains('needs: validate'));
      expect(workflow, contains('needs: build'));
    });

    test('deploy job only deploys, with Pages permissions', () {
      final deploy = workflow.split('  deploy:').last;
      expect(deploy, contains('actions/deploy-pages@'));
      expect(deploy, contains('pages: write'));
      expect(deploy, contains('id-token: write'));
      expect(deploy, contains('name: github-pages'));
      expect(deploy, isNot(contains('actions/checkout@')));
    });

    test('top-level permissions stay read-only', () {
      final topLevel = workflow.split('jobs:').first;
      expect(topLevel, contains('permissions:\n  contents: read'));
      expect(topLevel, isNot(contains('pages: write')));
    });
  });
}
