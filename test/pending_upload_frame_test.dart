import 'package:daidai/features/chat/chat_screen.dart';
import 'package:daidai/features/chat/pending_uploads.dart';
import 'package:daidai/l10n/app_locale.dart';
import 'package:daidai/models/app_ui_style.dart';
import 'package:daidai/models/chat_layout_style.dart';
import 'package:daidai/models/message.dart';
import 'package:daidai/models/message_time_format.dart';
import 'package:daidai/models/send_key_mode.dart';
import 'package:daidai/models/sticker.dart';
import 'package:daidai/models/sticker_role.dart';
import 'package:daidai/providers/accent_color_provider.dart';
import 'package:daidai/providers/app_locale_provider.dart';
import 'package:daidai/providers/app_ui_style_provider.dart';
import 'package:daidai/providers/chat_layout_style_provider.dart';
import 'package:daidai/providers/group_providers.dart';
import 'package:daidai/providers/message_time_format_provider.dart';
import 'package:daidai/providers/repository_providers.dart';
import 'package:daidai/providers/send_key_mode_provider.dart';
import 'package:daidai/providers/user_providers.dart';
import 'package:daidai/repositories/sticker_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Stickers implements StickerRepository {
  @override
  Stream<List<StickerRole>> watchRoles() => const Stream.empty();

  @override
  Stream<List<StickerPack>> watchOwnedPacks(String userId) =>
      const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Message _message(String id, String content, int minute) => Message(
  messageId: id,
  conversationId: 'r',
  conversationType: 'room',
  senderId: 'u1',
  content: content,
  contentType: 'text',
  sentAt: Timestamp.fromDate(DateTime(2026, 12, 8, 10, minute)),
);

PendingUpload _upload() => PendingUpload(
  senderId: 'u1',
  fileNames: ['photo.jpg'],
  caption: null,
  afterMessageId: 'before',
  knownIds: {'before'},
);

// 回帰テスト（2026-12-08）: アップロード中の枠は、送信ボタンを押した位置に出し、後から送った
// テキストはその下に並ぶ。
void main() {
  test('届いた添付だけを、この枠のものとみなす', () {
    Message file(String id, String name, {String sender = 'u1'}) => Message(
      messageId: id,
      conversationId: 'r',
      conversationType: 'room',
      senderId: sender,
      content: name,
      contentType: 'image',
      fileMetadata: const MessageFileMetadata(
        url: 'u',
        fileName: 'photo.jpg',
        extension: 'jpg',
        sizeBytes: 1,
        mimeType: 'image/webp',
      ),
    );
    final upload = _upload();
    expect(upload.matches(file('new', 'photo.jpg')), isTrue);
    expect(upload.matches(file('before', 'photo.jpg')), isFalse);
    expect(upload.matches(file('new', 'other.jpg')), isFalse);
    expect(upload.matches(file('new', 'photo.jpg', sender: 'u2')), isFalse);
    expect(upload.matches(_message('new', 'photo.jpg', 1)), isFalse);
  });

  for (final style in AppUiStyle.values) {
    testWidgets('枠は、押した時の一番新しいメッセージの直後に出る（${style.name}）', (tester) async {
      const key = ValueKey('room-pending');
      final scope = pendingUploadsFor('u1/$key');
      scope.value = [_upload()];
      addTearDown(() => scope.value = const []);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialSendKeyModeProvider.overrideWithValue(
              SendKeyMode.enterToSend,
            ),
            initialMessageTimeFormatProvider.overrideWithValue(
              MessageTimeFormat.h24,
            ),
            initialAppLocaleProvider.overrideWithValue(AppLocale.japanese),
            initialChatLayoutStyleProvider.overrideWithValue(
              ChatLayoutStyle.sideBySide,
            ),
            initialAppUiStyleProvider.overrideWithValue(style),
            initialAccentColorProvider.overrideWithValue(Colors.orange),
            stickerRepositoryProvider.overrideWithValue(_Stickers()),
            watchedUserProvider.overrideWith((ref, id) => Stream.value(null)),
            watchedGroupProvider.overrideWith((ref, id) => Stream.value(null)),
          ],
          child: MaterialApp(
            home: ChatScreen(
              key: key,
              title: 'a',
              currentUserId: 'u1',
              isDm: false,
              messagesStream: Stream.value([
                _message('after', 'あとで送った', 2),
                _message('before', 'さきに有った', 1),
              ]),
              onSend:
                  (
                    content, {
                    silent = false,
                    replyTo,
                    mentions = MessageMentions.none,
                    sendAt,
                  }) async {},
            ),
          ),
        ),
      );
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      final before = tester.getTopLeft(find.text('さきに有った')).dy;
      final frame = tester.getTopLeft(find.text('photo.jpg')).dy;
      final after = tester.getTopLeft(find.text('あとで送った')).dy;
      expect(frame, greaterThan(before));
      expect(after, greaterThan(frame));

      // 送信が終われば、枠は消える。
      scope.value = const [];
      await tester.pump();
      expect(find.text('photo.jpg'), findsNothing);
    });
  }
}
