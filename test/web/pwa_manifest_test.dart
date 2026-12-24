import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _readManifest() =>
    jsonDecode(File('web/manifest.json').readAsStringSync())
        as Map<String, dynamic>;

String _pngSize(String path) {
  final bytes = File(path).readAsBytesSync();
  final header = ByteData.sublistView(bytes, 16, 24);
  return '${header.getUint32(0)}x${header.getUint32(4)}';
}

Map<String, String> _tagAttributes(String html, String marker) {
  final tag = RegExp('<[^>]*$marker[^>]*>').firstMatch(html)!.group(0)!;
  return {
    for (final match in RegExp('([a-z-]+)="([^"]*)"').allMatches(tag))
      match.group(1)!: match.group(2)!,
  };
}

void main() {
  test('TC1: manifest describes a standalone app with the dark theme', () {
    final manifest = _readManifest();

    expect(manifest['name'], isNotEmpty);
    expect(manifest['short_name'], isNotEmpty);
    expect(manifest['start_url'], isNotEmpty);
    expect(manifest['display'], 'standalone');
    expect(manifest['theme_color'], '#121214');
    expect(manifest['background_color'], '#121214');
    expect(manifest.containsKey('orientation'), isFalse);
  });

  test('TC2: manifest icons exist with their declared sizes', () {
    final icons = (_readManifest()['icons'] as List<dynamic>)
        .cast<Map<String, dynamic>>();

    for (final icon in icons) {
      expect(_pngSize('web/${icon['src']}'), icon['sizes']);
    }
    expect(
      icons.map((icon) => '${icon['sizes']} ${icon['purpose'] ?? 'any'}'),
      containsAll([
        '192x192 any',
        '512x512 any',
        '192x192 maskable',
        '512x512 maskable',
      ]),
    );
  });

  test('TC3: index.html links the manifest, touch icon and theme color', () {
    final html = File('web/index.html').readAsStringSync();
    final manifestLink = _tagAttributes(html, 'rel="manifest"');
    final touchIcon = _tagAttributes(html, 'rel="apple-touch-icon"');
    final themeColor = _tagAttributes(html, 'name="theme-color"');

    expect(manifestLink['href'], 'manifest.json');
    expect(touchIcon['sizes'], '180x180');
    expect(_pngSize('web/${touchIcon['href']}'), '180x180');
    expect(themeColor['content'], _readManifest()['theme_color']);
  });
}
