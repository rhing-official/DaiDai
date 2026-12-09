import 'package:daidai/models/profile_material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final links = [
    for (var i = 0; i < 8; i++)
      SnsLink(id: 'l$i', url: 'https://example.com/$i'),
  ];

  test('編集しても件数と並びは変わらない', () {
    final result = replaceSnsLinkById(
      links,
      const SnsLink(id: 'l2', url: 'https://example.com/new'),
    );

    expect(result.length, links.length);
    expect(result.map((s) => s.id), links.map((s) => s.id));
    expect(result[2].url, 'https://example.com/new');
    expect(links[2].url, 'https://example.com/2');
  });

  test('同じidが無ければ末尾に足す', () {
    final result = replaceSnsLinkById(
      links,
      const SnsLink(id: 'x', url: 'https://example.com/x'),
    );

    expect(result.length, links.length + 1);
    expect(result.last.id, 'x');
  });
}
