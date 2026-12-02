import 'package:daidai/models/group.dart';
import 'package:daidai/models/public_plaza.dart';
import 'package:flutter_test/flutter_test.dart';

PublicPlaza _plaza(String name, [String description = '']) =>
    PublicPlaza(groupId: name, name: name, description: description);

void main() {
  group('filterPublicPlazas', () {
    final plazas = [
      _plaza('猫の広場', '毎日ねこの写真を見せ合う'),
      _plaza('Flutter部', 'アプリ開発の話'),
      _plaza('カフェ'),
    ];

    test('空の検索は全件を返す', () {
      expect(filterPublicPlazas(plazas, '  '), plazas);
    });
    test('名前・説明の部分一致で絞る', () {
      expect(filterPublicPlazas(plazas, '猫').map((p) => p.name), ['猫の広場']);
      expect(filterPublicPlazas(plazas, '開発').map((p) => p.name), [
        'Flutter部',
      ]);
    });
    test('大文字小文字・ひらがなとカタカナを区別しない', () {
      expect(filterPublicPlazas(plazas, 'flutter').length, 1);
      expect(filterPublicPlazas(plazas, 'かふぇ').map((p) => p.name), ['カフェ']);
      expect(filterPublicPlazas(plazas, 'ネコ').map((p) => p.name), ['猫の広場']);
    });
  });

  group('PublicPlaza.fromJson', () {
    test('欠落は承認必須・日本語', () {
      final plaza = PublicPlaza.fromJson('g', {'name': 'x'});
      expect(plaza.requiresApproval, isTrue);
      expect(plaza.language, PublicPlazaLanguage.ja);
      expect(plaza.memberCount, 0);
    });
  });

  group('Group', () {
    Map<String, dynamic> base() => {
      'name': 'g',
      'ownerId': 'o',
      'memberIds': ['o'],
      'memberRoles': {'o': 'owner'},
    };

    test('isPublicの欠落は内広場', () {
      expect(Group.fromJson('g', base()).isPublic, isFalse);
    });
    test('公開の広場を読め、toJsonには公開の項目を書かない', () {
      final group = Group.fromJson('g', {
        ...base(),
        'isPublic': true,
        'publicLanguage': 'en',
      });
      expect(group.isPublic, isTrue);
      expect(group.publicLanguage, 'en');
      // クライアントからは書けない（firestore.rules）ため、作成時に送らない。
      expect(group.toJson().containsKey('isPublic'), isFalse);
      expect(group.toJson().containsKey('publicLanguage'), isFalse);
    });
  });
}
