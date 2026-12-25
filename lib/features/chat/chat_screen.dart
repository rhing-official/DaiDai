import '../../widgets/preserved_motion.dart';
import '../../utils/snap_into_range_scroll_physics.dart';
import '../../utils/attachment_kind.dart';
import '../../widgets/style_choice_chip.dart';
import '../../utils/forward_icon.dart';
import '../../utils/media_cache.dart';
import '../../providers/kiwami_providers.dart';
import '../../providers/image_send_quality_provider.dart';
import '../../theme/backdrop_base.dart';
import '../../widgets/flat_icon_badge.dart';
import '../../utils/user_activity.dart';
import '../../theme/kinari/kinari_theme.dart';
import '../../theme/slant/slant_theme.dart';
import '../../widgets/kinari_surface.dart';
import '../../widgets/ime_highlight_controller.dart';
import '../../theme/appearance_roles.dart';
import '../../utils/bubble_colors.dart';
import '../../utils/avatar_backdrop.dart';
import '../../utils/visible_readers.dart';
import '../../utils/contact_alias.dart';
import 'chat_name_line.dart';
import '../../providers/chat_name_line_enabled_provider.dart';
import '../../providers/contact_alias_providers.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io' show File, Platform, Process;
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart'
    show LongPressGestureRecognizer, kSecondaryButton, kTouchSlop;
import 'package:flutter/foundation.dart'
    show TargetPlatform, debugPrint, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gal/gal.dart';
import 'package:http/http.dart' as http;
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../call/camera_availability.dart';
import '../../l10n/app_locale.dart';
import '../../l10n/strings.dart';
import '../../models/scheduled_message.dart';
import 'scheduled_send_ui.dart';
import '../../theme/block/block_theme.dart';
import '../../theme/chalk/chalk_paint.dart';
import '../../theme/motion.dart';
import '../../l10n/vocabulary.dart';
import '../../models/app_ui_style.dart';
import '../poll/poll_message_card.dart';
import '../../models/chat_layout_style.dart';
import '../../models/conversation_prefs.dart';
import '../../models/draft_file.dart';
import '../../models/group_emoji.dart';
import '../../models/standard_emoji.dart'
    show isBuiltinEmojiPath, kStandardAliasNames;
import '../../models/message.dart';
import '../../repositories/summary_repository.dart';
import '../../models/message_time_format.dart';
import '../../models/note.dart';
import '../../models/send_key_mode.dart';
import '../../models/sticker.dart';
import '../../models/sticker_role.dart';
import '../../models/sticker_send_mode.dart';
import '../../utils/item_visibility.dart';
import '../../utils/ime_composing.dart';
import '../../utils/trim_message.dart';
import '../../providers/sticker_send_mode_provider.dart';
import '../../providers/app_locale_provider.dart';
import '../../router/back_stack.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../providers/camera_availability_provider.dart';
import '../../providers/chat_layout_style_provider.dart';
import '../../providers/chat_navigation_providers.dart';
import '../../providers/audio_playback_provider.dart';
import '../../providers/conversation_prefs_providers.dart';
import '../../providers/notice_target_provider.dart';
import '../../providers/draft_sync_enabled_provider.dart';
import '../../providers/message_time_format_provider.dart';
import '../../providers/last_sticker_tab_provider.dart';
import '../../providers/recent_stickers_provider.dart';
import '../../providers/repository_providers.dart';
import '../../providers/send_key_mode_provider.dart';
import '../../providers/user_providers.dart';
import '../../theme/app_theme_extras.dart';
import '../../theme/gekiga/gekiga_colors.dart';
import '../../theme/gekiga/gekiga_shapes.dart';
import '../../theme/popup_surface_colors.dart';
import '../../theme/text_prominence_colors.dart';
import '../../providers/chat_room_message_cache.dart';
import '../../widgets/always_animated_image.dart';
import '../../widgets/focal_circle_avatar.dart';
import '../../widgets/gekiga/monochrome_box.dart';
import '../../widgets/media_preview_frame.dart';
import '../album/album_picker_sheet.dart';
import '../report/report_dialog.dart';
import '../calendar/calendar_event_detail_dialog.dart';
import '../calendar/schedule_coordination_detail_dialog.dart';
import '../poll/poll_detail_dialog.dart';
import '../../widgets/pane_visibility.dart';
import 'attachment_popup_button.dart';
import 'pending_attachment_tray.dart';
import 'pending_uploads.dart';
import 'button_anchored_menu.dart';
import '../../utils/attachment_upload.dart';
import '../../utils/paste_event/paste_event.dart';
import '../../utils/yokocho.dart';
import '../../utils/multi_attachment_layout.dart';
import '../../utils/auto_dismiss_banner.dart';
import '../../utils/drag_menu_geometry.dart';
import '../../utils/link_detection.dart';
import '../../utils/note_title.dart';
import '../../utils/platform_info.dart';
import '../../utils/screenshot_save_directory.dart';
import '../../utils/forward_message.dart';
import '../../utils/share_attachment.dart';
import '../../widgets/share_progress.dart';
import 'forward_target_dialog.dart';
import '../../utils/sound_upload.dart' show kPlayableAudioExtensions;
import '../../widgets/swipe_gestures.dart' show WheelScrollAbsorber;
import '../../utils/sticker_suggestion.dart';
import 'sticker_picker_popup.dart';
import '../../utils/reaction_emoji.dart';
import '../../widgets/pdf_preview_card.dart';
import '../../widgets/pdf_viewer_screen.dart';
import 'keyboard_dismiss_tap_area.dart';
import 'message_entrance.dart';
import 'sticker_picker_dock.dart';
import 'sticker_suggestion_strip.dart';
import 'talks_tab.dart' show conversationPreviewLabel, kTalksSplitBreakpoint;
import 'new_message_peek.dart';
import '../call/call_avatar.dart';
import '../../utils/message_time.dart';
import '../../widgets/gekiga/gekiga_icon_badge.dart';
import '../../widgets/gekiga/gekiga_rect_box.dart';
import '../../widgets/gekiga/gekiga_photo_frame.dart';
import '../../widgets/glass/glass_app_bar.dart';
import '../../widgets/glass/glass_avatar.dart';
import '../../widgets/focal_image.dart';
import '../../widgets/glass/glass_dialog.dart';
import '../../widgets/glass/glass_icon_badge.dart';
import '../../widgets/glass/glass_surface.dart';
import '../../widgets/interactive_swipe_back.dart';
import '../../widgets/link_preview_card.dart';
import '../../widgets/linkified_editing_controller.dart';
import 'custom_emoji_popup.dart';
import '../../widgets/custom_emoji_image.dart';
import '../../widgets/linkified_text.dart';
import '../../widgets/media_viewer_screen.dart';
import '../../widgets/video_thumbnail.dart';
import '../../utils/download_url.dart';
import '../../widgets/confirm_download_dialog.dart';
import '../../widgets/dialog_keyboard_shortcuts.dart';
import '../../theme/glass/glass_theme_extras.dart';
import '../../utils/copied_mentions.dart';
import '../../utils/mention_suggestion.dart';
import 'mention_suggestion_list.dart';
import '../../l10n/tutorial_content.dart';
import '../../providers/avatar_palette_provider.dart';
import '../guide/tutorial/tutorial_target.dart';
import '../../widgets/app_dialog.dart';
import '../../widgets/sticker_image.dart';
import '../../widgets/toggles/app_checkbox.dart';
import '../../widgets/chat_edge_fade.dart';
import '../../widgets/vertical_edge_fade.dart';
import '../../widgets/keyboard_stable_body.dart';
import '../../widgets/transitioned_overlay.dart';
import '../../utils/system_overlay.dart';
import '../../widgets/app_text_context_menu.dart';
import '../../widgets/skeleton_shape.dart';
import '../../widgets/skeletonized.dart';
import '../../theme/gekiga/gekiga_theme.dart';

/// 劇画UIの吹き出し・入力欄の枠取りの太さ（[MonochromeBoxPainter]の
/// thicknessBase）。以前は`size.shortestSide`（箱の短辺）に比例させて
/// いたが、箱の形が極端になる（複数行の吹き出しが縦長になる／入力欄が
/// 複数行で縦に伸びる）と枠が際限なく太くなり、固定の内側余白を超えて
/// 文字と重なる不具合があった（2026-08-12発覚）。箱のサイズに関わらず
/// 固定値にすることで解消する。
const double _kGekigaBoxBorderThickness = 40.0;

/// スクリーンショット機能で、選択範囲を画像化する際に1枚あたりに含める
/// 最大メッセージ数（2026-09-15追加）。選択範囲全体を1枚の画像として
/// キャプチャすると、件数が増えるほど動作が重くなり、合成画像の物理
/// ピクセル数がGPU/Skiaの最大テクスチャサイズを超えた時点で`toImage()`
/// 自体が失敗する不具合があった（`_captureAndShareScreenshot`参照）。
/// 実測でおおむね11件までは動作したという報告を踏まえ、画像・動画添付を
/// 含むメッセージが混ざっても安全なよう余裕を持たせてこの値にした。
const int _kScreenshotChunkMessageCount = 8;

/// 一対・広場（お部屋）どちらの会話でも使える汎用チャット画面。
/// メッセージの取得・送信方法は呼び出し元がstream/callbackとして渡す。
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({
    required this.title,
    required this.currentUserId,
    required this.isDm,
    this.conversationId,
    required this.messagesStream,
    this.initialMessages,
    this.onSend,
    this.onSendAttachment,
    this.onSendMultiAttachment,
    this.onSendSticker,
    this.scheduledSendEnabled = false,
    this.onCallPressed,
    this.onVideoCallPressed,
    this.onUrgentCallPressed,
    this.onUrgentVideoCallPressed,
    this.callParticipantCount,
    this.extraActions,
    this.menuAnchorKey,
    this.readReceiptsEnabled = true,
    this.readReceiptsCountOnly = false,
    this.onMarkRead,
    this.onViewed,
    this.banner,
    this.onSenderTap,
    this.senderNameColorResolver,
    this.mentionCandidates = const [],
    this.customEmojis = const {},
    this.mentionRoleColors = const {},
    this.onHideMessages,
    this.onEditMessage,
    this.onUnsendMessage,
    this.onSetReaction,
    this.onDeclineAccountDeletionNotice,
    this.onDeleteAfterAccountDeletion,
    this.onFetchMessagesAround,
    this.pinnedMessageIds = const [],
    this.onFetchMessage,
    this.onPinMessage,
    this.onUnpinMessage,
    this.onLoadOlderMessages,
    this.isLoadingOlderMessages = false,
    this.hasMoreHistory = true,
    this.disabled = false,
    this.hideToolbar = false,
    this.nameLine,
    this.roomId,
    this.forceShowSenderInfo = false,
    this.onOpenNote,
    this.initialScrollAnchor,
    this.onDisposeScrollAnchor,
    super.key,
  });

  final String title;

  /// 狭い画面（幅600未満）で、上部の機能ボタンの上に出す名前の行（2026-12-07、ユーザー指示）。
  /// 寄合は寄合の名前だけ、単一モードの広場は広場の名前、お触れはお触れの名前。nullなら出さない。
  /// 広い画面は、寄合一覧のタブが名前を示すので出さない。
  final ChatNameLineData? nameLine;
  final String currentUserId;

  /// 一対（1対1）か広場（グループ）か。[ChatLayoutStyle.sideBySide]で、
  /// 相手のアイコン・呼び名を表示するかどうかの判定に使う。
  final bool isDm;

  /// [ChatLayoutStyle.sideBySide]でも一対のアイコン・呼び名を常に表示する
  /// （通常は`isDm`の一対では非表示、[isDm]のdocコメント参照）。便り
  /// （`AnnouncementScreen`）のように、相手が分かりきった1対1の会話ではなく
  /// 送信元を明示すべき通知チャンネル的な一対でのみ`true`にする
  /// （2026-08-29追加）。
  final bool forceShowSenderInfo;

  /// この会話（一対のdmId・広場のgroupId）。会話毎に使うプロフィールカード
  /// （2026-07-29追加、`AppUser.conversationProfileCardId`）を反映して
  /// 送信者名・アイコンを表示する為に使う。nullなら標準のカードで表示する。
  final String? conversationId;

  final Stream<List<Message>> messagesStream;

  /// [messagesStream]の最初の値が届くまで出すメッセージ。前に開いた時の分を渡し、
  /// 読み込み表示を出さない。
  final List<Message>? initialMessages;

  /// nullなら入力欄（コンポーザー）自体を表示しない（お知らせ等の
  /// 読み取り専用画面向け、2026-08-12追加）。
  final Future<void> Function(
    String content, {
    bool silent,
    Message? replyTo,
    MessageMentions mentions,
    DateTime? sendAt,
  })?
  onSend;

  /// `@`入力時に候補として出すメンバー（@everyoneを含む）・ロール
  /// （2026-10-11追加）。空なら`@`を打ってもサジェストは出ない。
  /// `@everyone`・ロールも広場なら誰でも含める（権限は不要）。
  final List<MentionCandidate> mentionCandidates;

  /// 入力欄の`:`で候補に出す、この広場のカスタム絵文字（名前→Storageのパス、2026-12-01）。
  /// 空なら`:`を打っても候補は出ない（一対など）。
  final Map<String, String> customEmojis;

  /// ロール宛メンションの表示用。キーは本文中の`@ロール名`（`@`込み）、値は
  /// そのロールの色（色が無いロールはnull）。ここに含まれる`@…`はハイライトを
  /// 入れず、ロールの色を文字色にするだけにする（2026-10-11）。
  final Map<String, Color?> mentionRoleColors;

  /// ファイル・画像・動画を添付したメッセージを送信する（技術仕様書5.6参照、
  /// 2026-08-10追加）。nullなら＋ボタン自体を表示しない（承認待ちの一対・
  /// 広場を開いた際の`disabled`なプレースホルダー画面など）。
  /// [onProgress]はアップロード進捗（0.0〜1.0）を通知するコールバック
  /// （2026-09-04追加、送信中の体感待ち時間を改善するため`_uploadProgress`
  /// に反映して進捗バーを表示する）。
  final Future<void> Function(
    PickedAttachment attachment, {
    ValueChanged<double>? onProgress,
    String? caption,
    Message? replyTo,
    DateTime? sendAt,
  })?
  onSendAttachment;

  /// 複数の添付を1つのメッセージにまとめて送る（2026-10-16追加、最大
  /// [kMaxMultiAttachments]件）。nullなら複数選択でも[onSendAttachment]で
  /// 1件ずつ送る。
  final Future<void> Function(
    List<PickedAttachment> attachments, {
    ValueChanged<double>? onProgress,
    String? caption,
    Message? replyTo,
    DateTime? sendAt,
  })?
  onSendMultiAttachment;

  /// ぺったん（スタンプ）を送信する（技術仕様書7.4参照、2026-08-11追加）。
  /// nullなら＋ボタンのメニューに「ぺったん」項目自体を出さない。
  final Future<void> Function(
    Sticker sticker, {
    DateTime? sendAt,
    Message? replyTo,
  })?
  onSendSticker;

  /// 送信予定（指定した日時にサーバーが送る、2026-11-10追加）を使えるか。trueの時だけ、送信ボタンの
  /// 長押しメニュー・＋メニューに予定の項目を出す（一対・広場の語らい用。お知らせ等では出さない）。
  final bool scheduledSendEnabled;

  /// 送信済みテキストメッセージの本文を編集する。nullなら編集機能自体を
  /// 提供しない（メニューに「編集」項目を出さない）。
  final Future<void> Function(String messageId, String newContent)?
  onEditMessage;

  /// 送信済みメッセージの送信取り消し（相手側にも痕跡を残さず完全に削除）。
  /// nullなら送信取り消し機能自体を提供しない。
  final Future<void> Function(String messageId)? onUnsendMessage;

  /// メッセージへの自分のリアクションを、呼び出し側が計算済みの完全な
  /// 絵文字リストで上書きする（空リストなら解除）。nullならリアクション
  /// 機能自体を提供しない。
  final Future<void> Function(String messageId, List<String> emojis)?
  onSetReaction;

  /// この会話で既読機能を使うかどうか（ハンバーガーメニューの設定を反映）。
  /// falseの場合、自分の既読は記録されず、チェックマークも表示しない。
  final bool readReceiptsEnabled;

  /// 既読を「人数のみ」表示にする（誰が読んだかの一覧は出さない、広場の設定、
  /// 2026-11-14）。
  final bool readReceiptsCountOnly;

  /// 表示中の未読メッセージ（自分が送信者ではないもの）を既読にする処理。
  /// [readReceiptsEnabled]がtrueの時のみ呼ばれる。
  final Future<void> Function(List<String> messageIds)? onMarkRead;

  /// この語らい（寄合）を開いて、他の人のメッセージを見た時に呼ばれる（開いた時と、開いている
  /// 間に新しいメッセージが届いた時、2026-10-31追加）。語らい・寄合の未読数を0に戻すために使う。
  /// 既読機能（[readReceiptsEnabled]）がオフでも呼ばれる（以前は未読数のリセットが
  /// [onMarkRead]の中にあり、既読がオフの語らいでは未読数が消えなかった）。
  final Future<void> Function()? onViewed;

  /// 音声通話の発信ボタン。一対（1対1）のみで渡す（グループ通話は未対応）。
  final VoidCallback? onCallPressed;

  /// ビデオ通話の発信ボタン。一対（1対1）のみで渡す（グループ通話は未対応）。
  final VoidCallback? onVideoCallPressed;

  /// 通話・ビデオ通話ボタンの長押しで、緊急で発信する（2026-11-25）。受け手の端末のおやすみモードを
  /// 貫通して鳴る。nullなら長押しは何もしない（進行中の通話に参加する時など）。
  final VoidCallback? onUrgentCallPressed;
  final VoidCallback? onUrgentVideoCallPressed;

  /// 通話ボタンに出す、進行中の通話の参加人数（広場、2026-10-21）。null又は0なら
  /// 出さない。進行中の通話は種別（音声・ビデオ）に関わらず1つなので、ボタンを
  /// 「参加」の1つにまとめてここに人数を出す（`onVideoCallPressed`はnullにする）。
  final int? callParticipantCount;

  /// 呼び出し側固有のAppBarアクション（例: 広場の詳細を開くボタン）。
  final List<Widget>? extraActions;

  /// ハンバーガーメニューボタン（通常は[extraActions]内の最後の要素）の
  /// 位置（2026-09-12追加）。狭い画面ではピン留めのポップアップ位置を
  /// このボタンに揃える（`button_anchored_menu.dart`参照）。
  final GlobalKey? menuAnchorKey;

  /// メッセージ一覧の上に常時表示するバナー（例: 絶縁の提案・同意待ち通知）。
  final Widget? banner;

  /// 相手（自分以外）のアイコン・呼び名をタップした時の処理。広場のみ渡す
  /// （一対の相手は仕組み上必ず既に友達のため不要、DmChatPaneはnullのまま）。
  final void Function(String userId)? onSenderTap;

  /// 送信者の呼び名のフォントカラーを決める（広場のカスタムロール機能、
  /// 2026-07-28追加）。nullを返す・このフィールド自体がnullの場合は既定色
  /// （[ColorScheme.onSurfaceVariant]）のまま。一対では常にnull（ロールが
  /// 存在しない為）。
  final Color? Function(String userId)? senderNameColorResolver;

  /// 選択したメッセージを自分のアカウントから見えなくする（範囲選択削除）。
  /// nullなら選択モード自体を提供しない。
  final Future<void> Function(List<String> messageIds)? onHideMessages;

  /// アカウント削除通知メッセージの「いいえ」。DM（[isDm]）のみ渡す
  /// （広場は常にボタンなし表示のみのため不要）。
  final Future<void> Function(String messageId)? onDeclineAccountDeletionNotice;

  /// アカウント削除通知メッセージの「はい」（確認ダイアログの上で呼ばれる）。
  /// この語らい自体を物理削除する。DM（[isDm]）のみ渡す。
  final Future<void> Function()? onDeleteAfterAccountDeletion;

  /// 返信を含んだメッセージをタップした時、返信先が現在ロード済み（直近50件）
  /// の範囲に無かった場合に、その周辺のメッセージをまとめて取得する
  /// （`DirectMessageRepository.getMessagesAround`/
  /// `GroupRepository.getRoomMessagesAround`参照）。nullなら未対応として
  /// 何もしない（ジャンプ出来ない）。
  final Future<List<Message>> Function(String messageId)? onFetchMessagesAround;

  /// ピン留めされたメッセージidの一覧（`DmRoom.pinnedMessageIds`/
  /// `Room.pinnedMessageIds`、2026-08-30追加）。配列の末尾が最後にピン留め
  /// したもの。AppBarのピンアイコンのポップアップ・長押しメニューの
  /// 「ピン留め解除」表示切り替えに使う。
  final List<String> pinnedMessageIds;

  /// 指定した1件のメッセージの最新状態を1回だけ取得する（`getMessage`/
  /// `getRoomMessage`）。ピン留め一覧ポップアップのプレビュー表示に使う。
  /// nullならピンボタン自体を表示しない。
  final Future<Message?> Function(String messageId)? onFetchMessage;

  /// メッセージをピン留めする。nullならピン留め機能自体を提供しない
  /// （長押しメニューに項目を出さない）。
  final void Function(String messageId)? onPinMessage;

  /// メッセージのピン留めを解除する。
  final void Function(String messageId)? onUnpinMessage;

  /// メッセージ一覧を一番上（一番古いメッセージ側）までスクロールした時に、
  /// 更に古い暦日1日分を読み込む（2026-08-20追加、1日単位ページネーション）。
  /// nullならこの機能自体を使わない（呼び出し元が[messagesStream]を1日単位
  /// ページネーションに対応させていない場合）。
  final Future<void> Function()? onLoadOlderMessages;

  /// [onLoadOlderMessages]が現在実行中かどうか。trueの間は一覧の最上部に
  /// ローディング表示を出し、スクロールでの再発火を防ぐ。
  final bool isLoadingOlderMessages;

  /// これ以上遡れる履歴が無いかどうか。falseなら一覧の最上部に終端表示を
  /// 出し、[onLoadOlderMessages]をこれ以上呼ばない。
  final bool hasMoreHistory;

  /// trueの場合、入力欄をグレーアウトして操作不能にする（承認待ちの
  /// 一対・広場を開いた時など、実際には送信・既読取得が出来ない状態を
  /// 見せる為、2026-08-05追加）。
  final bool disabled;

  /// 上部バー（寄合のハンバーガーや通話のボタンが並ぶ行）を出さず、その高さも取らない。談論のカードの
  /// 返信のように、上に別の見出し行を置いて埋め込む時に使う。メッセージの一覧は、その見出しの下から
  /// 始まる（寄合のメッセージ画面と同じ上限、2026-12-06）。選択モード中だけは、操作のボタン（削除・
  /// スクリーンショット）が要るので、上部バーを出す。
  final bool hideToolbar;

  /// 寄合単位の下書き同期（`draftSyncEnabledProvider`、2026-08-13追加）の
  /// キーに使う現在表示中の寄合id。[conversationId]が一対のdmId/広場の
  /// groupIdを表すのに対し、こちらは寄合（`DmRoom.roomId`/`Room.roomId`）
  /// 単位。nullなら下書き同期機能自体を無効化する（お知らせ画面・承認待ち
  /// プレースホルダー等、下書きの概念が無い呼び出し元向け）。
  final String? roomId;

  /// 共有ノート作成通知メッセージ（`contentType: 'noteCreated'`）をタップ
  /// した際に呼ばれる（2026-09-06追加）。ノートの全画面エディタは
  /// `CalendarPaneView`同様呼び出し元（`DmChatPane`/`GroupChatPane`）の
  /// 表示領域内に表示する為、他のcontentType（poll等）と異なり
  /// `_ChatScreenState`側で自己完結したダイアログを開かず、noteIdを
  /// そのまま呼び出し元へ伝える。
  final ValueChanged<String>? onOpenNote;

  /// マウント直後のメッセージ一覧の初期スクロール位置（2026-09-15追加）。
  /// カレンダー・共有ノート・共有アルバム・通話UI等、`DmChatPane`/
  /// `GroupChatPane`が[ChatScreen]を一時的に木から外して別のペインへ
  /// 差し替える機能（`_showingCalendar`等）から戻ってきた際、この
  /// `ChatScreen`はStateごと作り直されるため通常はスクロール位置が最新
  /// メッセージ側にリセットされてしまう。呼び出し元が
  /// [onDisposeScrollPosition]で保存しておいた直前の位置をここへ渡すことで
  /// 復元する。nullなら通常通り最新メッセージ側から表示する。
  final ChatScrollAnchor? initialScrollAnchor;

  /// [_ChatScreenState.dispose]時に、その時点の表示位置（画面下端＝最新側
  /// に最も近いアイテム、`_beginPopupGuard`と同じ算出方法）を呼び出し元へ
  /// 伝える。呼び出し元はこれをフィールドに保持し、次にこの寄合の
  /// `ChatScreen`を作る際[initialScrollPosition]として渡し戻す。
  final ValueChanged<ChatScrollAnchor?>? onDisposeScrollAnchor;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

/// ノート作成通知カードの表示用に、直近に受け取ったノートの写し（メモリのみ、
/// 2026-11-08）。語らいを開き直した直後に名前が「無題のノート」から本来の名前へ
/// 替わって見えるのを避ける。購読の値が届き次第、通常どおり更新する。
final _noteNoticeCache = <String, Note>{};

/// メッセージ一覧（`ScrollablePositionedList`）の1行分が何であるかを表す
/// 軽量なデータ（2026-09-07追加、`task_banner.dart`の`sealed class
/// _PendingTask`と同じ考え方）。以前はこのループの中で`_MessageRow`/
/// `_DateSeparator`のWidgetそのものを毎回全件分構築していた為、
/// `_olderMessages`（1日単位ページネーションで無制限に蓄積される過去分）
/// が増えるほどWidget構築コストが線形に増大し、スクロールバックのたびに
/// カクつく原因になっていた。Widget構築を伴わないこの軽量なデータの
/// リストを先に組み立て、実際の`_MessageRow`/`_DateSeparator`の構築は
/// `ScrollablePositionedList.builder`の`itemBuilder`側（表示範囲＋
/// cacheExtent分のみが呼ばれる）に遅延させることで、Widget構築コストを
/// 「読み込み済み全件」ではなく「実際に画面に表示される範囲」に比例させる。
sealed class _ChatListEntry {
  const _ChatListEntry();
}

/// 一番古いメッセージ側の端（reverse:trueのListViewでは画面上端）に出す
/// 「読み込み中」インジケータ。
class _ChatLoadingHeaderEntry extends _ChatListEntry {
  const _ChatLoadingHeaderEntry();
}

/// 同じく画面上端に出す「これ以上履歴は有りません」表示。
class _ChatNoMoreHistoryEntry extends _ChatListEntry {
  const _ChatNoMoreHistoryEntry();
}

class _ChatUploadingEntry extends _ChatListEntry {
  const _ChatUploadingEntry(this.upload);

  final PendingUpload upload;
}

/// アップロード中の添付の枠。自分の画面にだけ出る（2026-12-08）。
class _UploadingBubble extends ConsumerWidget {
  const _UploadingBubble({
    required this.upload,
    required this.alignRight,
    required this.uiStyle,
  });

  final PendingUpload upload;
  final bool alignRight;
  final AppUiStyle uiStyle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final brightness = Theme.of(context).brightness;
    final foreground = popupCardForeground(context, brightness, uiStyle);
    final more = upload.fileNames.length - 1;
    final caption = upload.caption;
    return Align(
      alignment: alignRight ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        width: 220,
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        padding: const EdgeInsets.all(12),
        decoration: popupCardDecoration(
          context,
          brightness,
          uiStyle,
          radius: 16,
        ),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: foreground, fontSize: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(Icons.attach_file, size: 16, color: foreground),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      upload.fileNames.first,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (more > 0) Text(' +$more'),
                ],
              ),
              if (caption != null) ...[
                const SizedBox(height: 4),
                Text(caption, maxLines: 3, overflow: TextOverflow.ellipsis),
              ],
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: upload.progress > 0 ? upload.progress : null,
                minHeight: 4,
              ),
              const SizedBox(height: 4),
              Text(
                strings.chatAttachmentUploadingLabel(
                  (upload.progress * 100).clamp(0, 100).round(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChatDateSeparatorEntry extends _ChatListEntry {
  const _ChatDateSeparatorEntry(this.date);
  final DateTime date;
}

class _ChatMessageEntry extends _ChatListEntry {
  const _ChatMessageEntry(this.message, this.sentAt);
  final Message message;
  final DateTime? sentAt;
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  /// 通話ボタンのアイコンに、進行中の通話の参加人数のバッジを重ねる（広場、
  /// 2026-10-21）。人数が無い（null・0）時は、そのまま返す。色は大事な数字なので
  /// 固定の濃い緑・白文字（薄い地色に白文字を乗せない、CLAUDE.mdの配色方針）。
  Widget _withCallCountBadge(Widget icon) {
    final count = widget.callParticipantCount;
    if (count == null || count <= 0) return icon;
    return Badge(
      label: Text('$count'),
      backgroundColor: Colors.green.shade800,
      textColor: Colors.white,
      child: icon,
    );
  }

  final _textController = ImeHighlightController();

  /// 入力欄の下書き複数端末同期用（2026-08-13追加）。デバウンス書き込みの
  /// タイマーと、編集モード中など「今の入力内容を下書きとして書き込んで
  /// はいけない」場面で立てる抑制フラグ。
  Timer? _draftSaveTimer;
  bool _suppressDraftSync = false;

  /// 最後にサーバーへ書いた下書き。他端末から届いた下書きが、自分の書き込みの反響と同じ値なら、
  /// 入力欄へ反映しない（2026-11-27）。
  String? _lastWrittenDraft;

  /// この端末で、最後に入力欄の文字を変えた時刻（他の端末の下書きを反映してよいかの判断に使う）。
  DateTime? _lastLocalEditAt;

  /// 他端末の下書き変化を継続的に購読する為の手動購読（2026-08-20追加）。
  /// 以前は`initState`で一度だけ読み込むだけで、開いたまま他端末の下書きが
  /// 変わっても・後から開き直しても反映されない不具合があった為、
  /// `ref.listenManual`による永続購読に置き換えた（[_applyRemoteDraft]参照）。
  ProviderSubscription<AsyncValue<Map<String, ConversationPrefs>>>? _draftSub;

  /// 語らい検索（`talks_search.dart`）のメッセージ内容検索結果をタップした
  /// 時、該当メッセージまでジャンプ＆ハイライトする為の購読（2026-09-12
  /// 追加）。狭い画面のルートpushで新規構築される場合・分割表示で既に
  /// 構築済みの場合のどちらも、`fireImmediately: true`により初回build時点で
  /// 既に立っている保留ジャンプ要求を取りこぼさない
  /// （[pendingMessageJumpProvider]のdocコメント参照）。
  ProviderSubscription<(ViewedConversation, String, String)?>? _pendingJumpSub;

  /// メッセージ内容に応じたぺったん提案（2026-09-05追加）。役割定義・
  /// 所有スタンプ一覧はFirestoreのストリームを個別に購読して保持し
  /// （`_stickerRoles`/`_ownedStickers`）、どちらかが更新されるたびに
  /// `_updateStickerSuggestions`で入力中のテキストと突き合わせ直す。
  /// `widget.onSendSticker == null`（スタンプ送信不可の画面）では
  /// 一切購読しない。
  List<StickerRole> _stickerRoles = const [];
  List<Sticker> _ownedStickers = const [];

  /// `@`メンションのサジェスト（2026-10-11追加）。[_mentionQuery]がnullなら
  /// 非表示。[_selectedMentions]は本文へ挿入済みの宛先で、送信時に本文と
  /// 突き合わせて（[mentionsStillInText]）消された分を落とす。
  MentionQuery? _mentionQuery;
  List<MentionCandidate> _mentionMatches = const [];
  int _mentionIndex = 0;
  final List<MentionCandidate> _selectedMentions = [];

  List<Sticker> _stickerSuggestions = const [];

  /// 入力中の`:クエリ`に合うカスタム絵文字の名前（2026-12-01）。空なら候補は非表示。
  EmojiQuery? _emojiQuery;
  List<String> _emojiMatches = const [];

  /// 入力中の語（カーソル直前の、空白までの文字）が名前の先頭に合うカスタム絵文字（2026-12-01）。
  /// ぺったんの提案パネルに並べる。[_emojiWordRange]は、選んだ時に置き換える範囲。
  List<String> _emojiWordMatches = const [];
  TextRange _emojiWordRange = TextRange.empty;

  /// 提案パネルの外側をクリックして閉じた時の入力文字（2026-11-21）。入力欄の文字が
  /// これと同じ間は、提案パネルを出さない。文字を打ち直すと、再び出る。提案そのもの
  /// （[_stickerSuggestions]）と入力欄の文字は消さない。
  String? _suggestionsDismissedForText;

  bool get _suggestionPanelVisible =>
      (_stickerSuggestions.isNotEmpty || _emojiWordMatches.isNotEmpty) &&
      _suggestionsDismissedForText != _textController.text;

  /// ぺったん/絵文字のドックが開いている間、メッセージ画面（一覧）への短いタップで、ドックを閉じる
  /// （2026-12-10）。スクロールでは閉じない（開いたまま探せる）。押した瞬間ではなく、動きが小さく
  /// 短いまま離した時だけ、タップとみなす。ドック自身・入力欄・上部バーは対象外。
  Offset? _dockTapDownPosition;
  Duration? _dockTapDownTime;

  void _dockTapPointerDown(PointerDownEvent event) {
    _dockTapDownPosition = null;
    if (_stickerDockStage == StickerDockStage.closed) return;
    final position = event.position;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final dockTop =
        screenHeight -
        StickerPickerDock.halfHeight(screenHeight) -
        MediaQuery.viewPaddingOf(context).bottom;
    if (position.dy >= dockTop || position.dy <= _topBarHeight) return;
    final composer = _composerAreaKey.currentContext?.findRenderObject();
    if (composer is RenderBox && composer.hasSize) {
      final rect = composer.localToGlobal(Offset.zero) & composer.size;
      if (rect.contains(position)) return;
    }
    _dockTapDownPosition = position;
    _dockTapDownTime = event.timeStamp;
  }

  void _dockTapPointerUp(PointerUpEvent event) {
    final down = _dockTapDownPosition;
    final downTime = _dockTapDownTime;
    _dockTapDownPosition = null;
    if (down == null || downTime == null) return;
    if (_stickerDockStage == StickerDockStage.closed) return;
    if ((event.position - down).distance > kTouchSlop) return;
    if (event.timeStamp - downTime > const Duration(milliseconds: 300)) return;
    _setStickerDockStage(StickerDockStage.closed);
  }

  /// 画面のどこかを押した時、提案パネルの外側なら閉じる。パネルの中は閉じない。
  void _dismissSuggestionsOnOutsidePointer(PointerDownEvent event) {
    if (!_suggestionPanelVisible) return;
    final box = _stickerPanelKey.currentContext?.findRenderObject();
    if (box is RenderBox && box.hasSize) {
      final rect = box.localToGlobal(Offset.zero) & box.size;
      if (rect.contains(event.position)) return;
    }
    setState(() {
      _suggestionsDismissedForText = _textController.text;
      _suggestionPreviewIndex = null;
    });
  }

  /// 提案ぺったんの拡大表示中の候補（`_stickerSuggestions`の添字）。nullなら非表示。
  int? _suggestionPreviewIndex;
  StreamSubscription<List<StickerRole>>? _stickerRolesSub;
  StreamSubscription<List<StickerPack>>? _ownedStickerPacksSub;
  Timer? _suggestionDebounceTimer;

  // widget.roomIdがnullな呼び出し元（お知らせ画面等、既存テストの多くも
  // 含む）でdraftSyncEnabledProviderの評価自体をスキップする為、
  // 軽量なnullチェックを先に置く（先にref.read(draftSyncEnabledProvider)を
  // 評価すると、ProviderScopeがinitialDraftSyncEnabledProviderをoverride
  // していない場面で無関係にUnimplementedErrorが飛んでしまう）。
  bool get _draftSyncActive =>
      widget.conversationId != null &&
      widget.roomId != null &&
      widget.onSend != null &&
      ref.read(draftSyncEnabledProvider);

  @override
  void initState() {
    super.initState();
    _uploads.addListener(_onUploadsChanged);
    ensureImeTracking();
    _textController.customEmojis = widget.customEmojis;
    // 別のアプリ・ウィンドウから戻った時に、入力欄へカーソルを戻す（2026-11-01、
    // Discordと同じ。コンピューターのみ、[_restoreComposerFocus]参照）。
    _lifecycleListener = AppLifecycleListener(onResume: _restoreComposerFocus);
    // 入力欄へファイル（スクリーンショット等）を貼り付けたら、送信前のトレイへ入れる。
    _cancelPasteFiles = listenPasteFiles(_onFilesPasted);
    // 語らい・寄合を開いた時に、入力欄へカーソルを合わせる（2026-11-01）。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _restoreComposerFocus(force: true);
    });
    // ドロップダウンを開いたまま、通話・動画通話・ピン留めのボタンを押して
    // 直接切り替えられるように登録する（2026-10-10追加、他のヘッダーのボタン
    // は`chat_panes.dart`の各ボタンが自分で登録する。ボタンが表示されて
    // いない場合は`HeaderMenuSwitcher.triggerAt`が読み飛ばす）。
    _menuSwitcher
      ..register(_pinButtonKey, _openPinnedMessagesPopup)
      ..register(_callButtonKey, () => widget.onCallPressed?.call())
      ..register(_videoCallButtonKey, () => widget.onVideoCallPressed?.call());
    _textController.addListener(_onComposerTextChanged);
    _composerFocusNode.addListener(_onComposerFocusChanged);
    if (_draftSyncActive) {
      _draftSub = ref.listenManual(
        conversationPrefsProvider(widget.currentUserId),
        (previous, next) => _applyRemoteDraft(next.value),
        fireImmediately: true,
      );
    }
    if (widget.conversationId != null) {
      _pendingJumpSub = ref.listenManual(pendingMessageJumpProvider, (
        previous,
        next,
      ) {
        if (next == null) return;
        final (conversation, messageId, roomId) = next;
        final own = widget.isDm
            ? ViewedDm(widget.conversationId!)
            : ViewedGroup(widget.conversationId!);
        if (conversation != own) return;
        // 会話は一致するが寄合が違う場合は、別の寄合を表示中の別の
        // ChatScreenインスタンス（分割表示）宛て。ここではクリアも消費もせず
        // 残す（2026-09-14追加、[pendingMessageJumpProvider]のdocコメント
        // 参照）。この寄合宛てなら消費してジャンプする。
        if (roomId != widget.roomId) return;
        ref.read(pendingMessageJumpProvider.notifier).clear();
        _jumpToMessage(messageId);
      }, fireImmediately: true);
    }
    if (widget.onSendSticker != null) {
      final stickerRepository = ref.read(stickerRepositoryProvider);
      _stickerRolesSub = stickerRepository.watchRoles().listen((roles) {
        _stickerRoles = roles;
        _updateStickerSuggestions();
      });
      _ownedStickerPacksSub = stickerRepository
          .watchOwnedPacks(widget.currentUserId)
          .listen((packs) {
            _ownedStickers = packs.expand((pack) => pack.stickers).toList();
            _updateStickerSuggestions();
          });
    }
    _itemPositionsListener.itemPositions.addListener(_maybeLoadOlderMessages);
    _itemPositionsListener.itemPositions.addListener(_cacheLatestItemPosition);
  }

  /// 現在の表示位置を「見ているメッセージ」のアンカーへ変換する。最新側
  /// （index 0）を見ている場合は、戻った時も通常どおり最新から始めるため
  /// null。日付区切り等メッセージでない行なら、最新側の近傍のメッセージ行を
  /// 探す（2026-10-04追加）。
  ChatScrollAnchor? _currentScrollAnchor() {
    final position = _currentItemPosition();
    if (position == null || position.index <= 0) return null;
    for (var i = position.index; i >= 0; i--) {
      if (i >= _messageIdByIndex.length) continue;
      final id = _messageIdByIndex[i];
      if (id == null) continue;
      return i == 0
          ? null
          : ChatScrollAnchor(
              messageId: id,
              leadingEdge: i == position.index ? position.itemLeadingEdge : 0,
            );
    }
    return null;
  }

  /// [_lastKnownItemPosition]を最新の表示位置で更新するだけのリスナー
  /// （2026-09-15追加）。`itemPositions`が値を持つたびに呼ばれる為、
  /// これが呼ばれた後は[_currentItemPosition]が空リスト問題に当たらない。
  void _cacheLatestItemPosition() {
    final positions = _itemPositionsListener.itemPositions.value;
    if (positions.isEmpty) return;
    _lastKnownItemPosition = positions.reduce(
      (a, b) => a.index < b.index ? a : b,
    );
    // 最新（index 0）が表示範囲に含まれない間だけジャンプボタンを出す。
    // 値が変わった時だけ代入するのでスクロール中の再描画は発生しない。
    final latestVisible = positions.any(
      (p) => p.index == 0 && p.itemTrailingEdge > 0,
    );
    final show = !latestVisible;
    if (_showJumpToLatest.value != show) _showJumpToLatest.value = show;
    if (!show && _peekMessage.value != null) _peekMessage.value = null;
  }

  /// 現在の表示位置（`reverse:true`のため画面下端＝最新側に最も近い
  /// アイテム＝最小index）を返す（2026-09-15追加）。`itemPositions.value`が
  /// たまたま空（`ScrollablePositionedList`がまだ1フレームもレイアウト
  /// されていない等）の場合は[_lastKnownItemPosition]へフォールバックする。
  /// [_beginPopupGuard]・dispose時の位置保存の双方から使う共通ロジック。
  ItemPosition? _currentItemPosition() {
    final positions = _itemPositionsListener.itemPositions.value;
    if (positions.isEmpty) return _lastKnownItemPosition;
    return positions.reduce((a, b) => a.index < b.index ? a : b);
  }

  /// メッセージ一覧（`reverse:true`の`ScrollablePositionedList`）の一番古い
  /// メッセージ側の端に近づいたら、[ChatScreen.onLoadOlderMessages]でさらに
  /// 古いメッセージ1ページを読み込む（2026-08-20追加、2026-10-06に日単位から
  /// 件数ベースへ変更）。
  /// `reverse:true`の為、indexが大きいほど古いメッセージ側（画面上端）
  /// にいる。
  /// 上端（最も古いロード済み行）までこの行数以内に近づいたら次のページを
  /// 先読みする（2026-10-06、従来の5行から変更。件数ベースのページネーション
  /// で、上端に着いてから読み始めると継ぎ目が体感される為。日付区切り等を
  /// 含む行数基準）。
  static const _loadOlderPrefetchRows = 20;

  void _maybeLoadOlderMessages() {
    final onLoadOlderMessages = widget.onLoadOlderMessages;
    if (onLoadOlderMessages == null) return;
    if (widget.isLoadingOlderMessages || !widget.hasMoreHistory) return;
    final positions = _itemPositionsListener.itemPositions.value;
    if (positions.isEmpty || _entryCount == 0) return;
    final maxIndex = positions.map((p) => p.index).reduce(math.max);
    if (_entryCount - 1 - maxIndex <= _loadOlderPrefetchRows) {
      onLoadOlderMessages();
    }
  }

  /// [ChatScrollGuardScope]から呼ばれる、ポップアップ表示開始時の処理
  /// （2026-09-15追加）。現在の表示位置（`reverse:true`のため画面下端＝
  /// 最新側に最も近いアイテム＝最小index）を保存し、[_maybeLoadOlderMessages]
  /// を一時的に無効化する。ポップアップが短時間しか開かない上、開いている
  /// 間はメッセージ一覧を操作出来ない為、この間だけリスナーを止めても
  /// 履歴読み込みの取りこぼしにはならない（閉じれば直ちに復帰する）。
  /// ポップアップを開いたまま一覧をスクロールした場合は、閉じた時に開いた時点の位置へ
  /// 戻さない（[_endPopupGuard]）。
  bool _popupScrolled = false;
  final _scrollOffsetController = ScrollOffsetController();

  void _scrollByWhilePopup(double delta) {
    if (delta == 0 || !_itemScrollController.isAttached) return;
    _popupScrolled = true;
    _scrollOffsetController.animateScroll(
      offset: delta,
      duration: const Duration(milliseconds: 16),
    );
  }

  void _beginPopupGuard() {
    if (_popupGuardDepth == 0) {
      final pending = _popupGuardPendingRestore;
      if (pending != null) {
        // 別のドロップダウンへ切り替えた場合（直前のメニューを閉じた直後の
        // 開始）。直前のメニューの保留中の復元は取り消し、元の保存位置を
        // 引き継ぐ（切り替えの途中では復元ジャンプを走らせない、2026-10-10）。
        _popupGuardSavedPosition = pending;
        _popupGuardPendingRestore = null;
        _scrollIntentToken++;
      } else {
        _popupGuardSavedPosition = _currentItemPosition();
      }
      _popupScrolled = false;
      _itemPositionsListener.itemPositions.removeListener(
        _maybeLoadOlderMessages,
      );
    }
    _popupGuardDepth++;
  }

  /// [_beginPopupGuard]の対。ポップアップが閉じたら[_maybeLoadOlderMessages]
  /// を再登録し、表示位置がずれていれば保存しておいた位置へ戻す。
  /// [_jumpToMessage]（ピン留めポップアップでメッセージを選んだ場合等）による
  /// 意図的なジャンプが既に発生していたら、[_scrollIntentToken]の不一致で
  /// この復元処理は自動的にスキップされる。
  void _endPopupGuard() {
    _popupGuardDepth--;
    if (_popupGuardDepth > 0) return;
    _itemPositionsListener.itemPositions.addListener(_maybeLoadOlderMessages);
    final saved = _popupGuardSavedPosition;
    _popupGuardSavedPosition = null;
    if (saved == null || _popupScrolled) return;
    _popupGuardPendingRestore = saved;
    final token = ++_scrollIntentToken;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // 意図的なジャンプ（[_jumpToMessage]）等で取り消された場合も、保留中の
      // 位置は必ず手放す（古い位置を次のメニューが引き継が無いように）。
      if (identical(_popupGuardPendingRestore, saved)) {
        _popupGuardPendingRestore = null;
      }
      if (!mounted || token != _scrollIntentToken) return;
      if (!_itemScrollController.isAttached) return;
      // 位置が変わっていなければ復元しない（2026-10-10）。最新のメッセージを
      // 表示している時に、ずれていないのに復元ジャンプが一覧を動かしてしまう
      // 不要なモーションを避ける。
      final current = _currentItemPosition();
      if (current != null &&
          isSameItemPosition(
            indexA: current.index,
            leadingEdgeA: current.itemLeadingEdge,
            indexB: saved.index,
            leadingEdgeB: saved.itemLeadingEdge,
          )) {
        return;
      }
      _itemScrollController.jumpTo(
        index: saved.index,
        alignment: saved.itemLeadingEdge,
      );
    });
  }

  /// 他端末の下書き（`draftByRoom[roomId]`）が変化した時に呼ばれる。画面を
  /// 開いた瞬間の復元（`fireImmediately`）と、開いたまま他端末の下書きが
  /// 変わった場合の反映を同じ経路で行う（2026-08-20変更、以前は`initState`
  /// で一度だけ読み込むだけで、開いたまま他端末の下書きが変わっても・後から
  /// 開き直しても反映されない不具合があった）。フォーカス中（＝今まさに
  /// このタブで入力中）の間だけは上書きしない。以前は「入力欄が既に非空」
  /// も上書き抑制の条件にしていたが、それだと最初の同期（空→内容あり）が
  /// 一度成功した後は以後ずっとブロックされ続け、他端末で下書きを消した
  /// （空文字列に戻した）操作が一切反映されない不具合になっていたため外した
  /// （2026-08-20修正）。
  void _applyRemoteDraft(Map<String, ConversationPrefs>? prefsMap) {
    if (!mounted || prefsMap == null) return;
    final prefs = prefsMap[widget.conversationId!];
    final draft = prefs?.draftByRoom[widget.roomId!] ?? '';
    _applyRemoteDraftFiles(prefs?.draftFilesByRoom[widget.roomId!] ?? const []);
    if (draft == _textController.text) return;
    // 自分の書き込みの反響は、反映しない。
    if (draft == _lastWrittenDraft) return;
    // 入力の途中（保存待ち）・変換中・編集中は、自分の入力を上書きしない。
    // 以前は、フォーカスが有る間は一切反映しなかった（2026-11-01から、コンピューターは語らいを
    // 開くと入力欄へ自動でカーソルが合い、開いたままの端末には、他端末の下書きが届かなくなった、
    // 2026-11-27に修正）。
    if (_draftSaveTimer?.isActive ?? false) return;
    if (_editingMessage != null) return;
    // 変換中でも、少し入力が止まっていれば反映する。AndroidのIME（Gboardなど）は、反映した直後に、
    // カーソルの下の語を変換中として再び示すことが有り、変換中を理由にずっと止めると、他の端末の
    // 削除が二度と届かなくなる（2026-11-27）。
    final composing = _textController.value.composing;
    final lastEdit = _lastLocalEditAt;
    if (composing.isValid &&
        !composing.isCollapsed &&
        lastEdit != null &&
        DateTime.now().difference(lastEdit) < const Duration(seconds: 3)) {
      return;
    }
    _suppressDraftSync = true;
    _textController.value = TextEditingValue(
      text: draft,
      selection: TextSelection.collapsed(offset: draft.length),
    );
    _suppressDraftSync = false;
  }

  TextEditingValue? _lastComposerValue;

  void _onComposerTextChanged() {
    // 背景色の範囲だけが変わった通知では、何もしない。
    final current = _textController.value;
    if (current == _lastComposerValue) return;
    final previousText = _lastComposerValue?.text ?? '';
    final textChanged = current.text != previousText;
    _lastComposerValue = current;
    // アプリ内でコピーしたメッセージを貼り付けた時は、宛先も引き継ぐ。
    if (textChanged && _editingMessage == null) {
      _selectedMentions.addAll(
        CopiedMentions.pastedInto(
          previousText,
          current.text,
          widget.mentionCandidates,
        ),
      );
    }
    ComposerDraftTracker.set(this, current.text.trim().isNotEmpty);
    _updateMentionSuggestions();
    _updateEmojiSuggestions();
    _updateEmojiWordSuggestions();
    _updateStickerSuggestions();
    if (_suppressDraftSync || _editingMessage != null) return;
    if (textChanged) _lastLocalEditAt = DateTime.now();
    // カーソルの移動だけでは、下書きを保存しない（保存待ちが立つと、他の端末の下書きを反映できない）。
    if (!textChanged) return;
    if (!_draftSyncActive) return;
    _draftSaveTimer?.cancel();
    final text = _textController.text;
    _draftSaveTimer = Timer(const Duration(milliseconds: 600), () {
      _lastWrittenDraft = text;
      ref
          .read(conversationPrefsRepositoryProvider)
          .setDraft(
            userId: widget.currentUserId,
            conversationId: widget.conversationId!,
            roomId: widget.roomId!,
            draft: text,
          );
    });
  }

  /// カーソル直前の半角`@クエリ`から、メンション候補を再計算する
  /// （2026-10-11追加）。タイプに即座に追従させるためデバウンスしない。
  void _updateMentionSuggestions() {
    if (widget.mentionCandidates.isEmpty || _editingMessage != null) {
      if (_mentionQuery != null) _closeMentionSuggestions();
      return;
    }
    final selection = _textController.selection;
    final cursor = selection.isValid && selection.isCollapsed
        ? selection.baseOffset
        : -1;
    final query = cursor < 0
        ? null
        : detectMentionQuery(_textController.text, cursor);
    if (query == null) {
      if (_mentionQuery != null) _closeMentionSuggestions();
      return;
    }
    final matches = filterMentionCandidates(
      widget.mentionCandidates,
      query.query,
    );
    if (matches.isEmpty) {
      if (_mentionQuery != null) _closeMentionSuggestions();
      return;
    }
    setState(() {
      _mentionQuery = query;
      _mentionMatches = matches;
      _mentionIndex = _mentionIndex.clamp(0, matches.length - 1);
    });
  }

  /// カーソル直前の`:クエリ`から、この広場のカスタム絵文字の候補を再計算する（2026-12-01）。
  void _updateEmojiSuggestions() {
    void clear() {
      if (_emojiQuery != null || _emojiMatches.isNotEmpty) {
        setState(() {
          _emojiQuery = null;
          _emojiMatches = const [];
        });
      }
    }

    if (widget.customEmojis.isEmpty || _editingMessage != null) {
      clear();
      return;
    }
    final selection = _textController.selection;
    final cursor = selection.isValid && selection.isCollapsed
        ? selection.baseOffset
        : -1;
    final query = cursor < 0
        ? null
        : detectEmojiQuery(_textController.text, cursor);
    final matches = query == null
        ? const <String>[]
        : filterEmojiNames(widget.customEmojis.keys, query.query);
    if (query == null || matches.isEmpty) {
      clear();
      return;
    }
    setState(() {
      _emojiQuery = query;
      _emojiMatches = matches;
    });
  }

  /// カーソル直前の語が、絵文字の名前の先頭に合う時、提案パネルに出す。`:`で始まる語は
  /// 別の候補（[_updateEmojiSuggestions]）が担う。
  void _updateEmojiWordSuggestions() {
    void clear() {
      if (_emojiWordMatches.isNotEmpty) {
        setState(() => _emojiWordMatches = const []);
      }
    }

    if (widget.customEmojis.isEmpty ||
        _editingMessage != null ||
        _emojiMatches.isNotEmpty) {
      clear();
      return;
    }
    final selection = _textController.selection;
    final text = _textController.text;
    final cursor = selection.isValid && selection.isCollapsed
        ? selection.baseOffset
        : -1;
    if (cursor <= 0 || cursor > text.length) {
      clear();
      return;
    }
    final before = text.substring(0, cursor);
    final start = before.lastIndexOf(RegExp(r'\s')) + 1;
    final word = before.substring(start);
    if (word.isEmpty ||
        word.length > kEmojiNameMaxLength ||
        word.startsWith(':')) {
      clear();
      return;
    }
    final lower = word.toLowerCase();
    final matches = [
      // 全絵文字の英語のコードは除く（普通の英単語の入力に、提案が出続けないため）。
      for (final name in filterEmojiNames(
        widget.customEmojis.entries
            .where(
              (e) =>
                  !isBuiltinEmojiPath(e.value) ||
                  kStandardAliasNames.contains(e.key),
            )
            .map((e) => e.key),
        word,
        limit: 24,
      ))
        if (name.toLowerCase().startsWith(lower)) name,
    ];
    if (matches.isEmpty) {
      clear();
      return;
    }
    setState(() {
      _emojiWordMatches = matches;
      _emojiWordRange = TextRange(start: start, end: cursor);
    });
  }

  /// 提案パネルの絵文字を選び、入力中の語を`:名前: `へ置き換える。
  void _pickEmojiWord(String name) {
    final range = _emojiWordRange;
    final text = _textController.text;
    if (!range.isValid || range.end > text.length) return;
    final insert = ':$name: ';
    _textController.value = TextEditingValue(
      text: text.replaceRange(range.start, range.end, insert),
      selection: TextSelection.collapsed(offset: range.start + insert.length),
    );
    _composerFocusNode.requestFocus();
    setState(() => _emojiWordMatches = const []);
  }

  /// 候補を選び、入力中の`:クエリ`を`:名前: `へ置き換える。
  void _pickEmoji(String name) {
    final query = _emojiQuery;
    if (query == null) return;
    final text = _textController.text;
    final end = query.start + 1 + query.query.length;
    final insert = ':$name: ';
    _textController.value = TextEditingValue(
      text: text.replaceRange(query.start, end, insert),
      selection: TextSelection.collapsed(offset: query.start + insert.length),
    );
    _composerFocusNode.requestFocus();
    setState(() {
      _emojiQuery = null;
      _emojiMatches = const [];
    });
  }

  /// ピッカーで選んだ絵文字を、入力欄のカーソル位置へ`:名前: `として入れる。
  void _insertEmoji(String name) {
    final text = _textController.text;
    final sel = _textController.selection;
    final start = sel.isValid ? sel.start : text.length;
    final end = sel.isValid ? sel.end : text.length;
    final insert = ':$name: ';
    _textController.value = TextEditingValue(
      text: text.replaceRange(start, end, insert),
      selection: TextSelection.collapsed(offset: start + insert.length),
    );
  }

  /// メッセージ内の広場のカスタム絵文字をタップした時のポップアップ（2026-12-03）。「入力欄に入れる」
  /// は、送信できる語らいで、この広場に有る絵文字の時だけ出す。
  void _openCustomEmoji(String name, String path) {
    final lower = name.toLowerCase();
    final known = widget.customEmojis.keys.any((k) => k.toLowerCase() == lower);
    showCustomEmojiPopup(
      context,
      name: name,
      path: path,
      onInsert: widget.onSend != null && known
          ? () => _insertEmoji(name)
          : null,
    );
  }

  void _closeMentionSuggestions() {
    setState(() {
      _mentionQuery = null;
      _mentionMatches = const [];
      _mentionIndex = 0;
    });
  }

  /// 候補を選び、入力中の`@クエリ`を`@表示名 `へ置き換える。
  void _pickMention(MentionCandidate candidate) {
    final query = _mentionQuery;
    if (query == null) return;
    final text = _textController.text;
    final end = query.start + 1 + query.query.length;
    final insert = '${candidate.insertText} ';
    _selectedMentions.add(candidate);
    _textController.value = TextEditingValue(
      text: text.replaceRange(query.start, end, insert),
      selection: TextSelection.collapsed(offset: query.start + insert.length),
    );
    _composerFocusNode.requestFocus();
    _closeMentionSuggestions();
  }

  /// サジェスト表示中のキー操作（↑↓で移動、Enter/Tabで確定、Escで閉じる）。
  /// 送信より優先する（Ctrl+Enterの通知なし送信だけは従来どおり送信に回す）。
  KeyEventResult _handleMentionKey(KeyEvent event) {
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowDown) {
      setState(
        () => _mentionIndex = (_mentionIndex + 1) % _mentionMatches.length,
      );
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      setState(
        () => _mentionIndex =
            (_mentionIndex - 1 + _mentionMatches.length) %
            _mentionMatches.length,
      );
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape) {
      _closeMentionSuggestions();
      return KeyEventResult.handled;
    }
    final isEnter =
        key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter;
    final ctrl =
        HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isMetaPressed;
    if (key == LogicalKeyboardKey.tab || (isEnter && !ctrl)) {
      _pickMention(_mentionMatches[_mentionIndex]);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  /// メッセージ内容に応じたぺったん提案の再計算（2026-09-05追加）。
  /// 入力テキストの変更・役割定義/所有スタンプ一覧の更新のいずれからも
  /// 呼ばれる。下書き保存と同様デバウンスし、キー入力のたびに毎回
  /// `suggestStickers`を走らせないようにする。
  void _updateStickerSuggestions() {
    if (widget.onSendSticker == null) return;
    _suggestionDebounceTimer?.cancel();
    final text = _textController.text;
    if (text.trim().isEmpty) {
      _suggestionDebounceTimer = null;
      if (_stickerSuggestions.isNotEmpty) {
        setState(() {
          _stickerSuggestions = const [];
          _suggestionPreviewIndex = null;
        });
      }
      return;
    }
    _suggestionDebounceTimer = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      final suggestions = suggestStickers(
        messageText: _textController.text,
        roles: _stickerRoles,
        candidates: _ownedStickers,
      );
      setState(() {
        _stickerSuggestions = suggestions;
        _suggestionPreviewIndex = null;
      });
    });
  }

  /// ぺったん提案ストリップ（[StickerSuggestionStrip]）のタップ処理。
  /// 設定の送信方法（`stickerSendMode`）に従う（2026-11-21）。Discord型は
  /// 1タップで送信、LINE型は1回目で拡大表示、同じ候補の2回目で送信する。
  void _handleSuggestionTap(Sticker sticker) {
    if (ref.read(stickerSendModeProvider) == StickerSendMode.discord) {
      _sendSuggestedSticker(sticker);
      return;
    }
    final index = _stickerSuggestions.indexWhere(
      (s) => s.stickerId == sticker.stickerId,
    );
    if (index < 0) return;
    if (_suggestionPreviewIndex == index) {
      _sendSuggestedSticker(sticker);
      return;
    }
    setState(() => _suggestionPreviewIndex = index);
  }

  /// 提案から送ったら、入力欄の文字と下書きも消す（2026-11-21）。
  /// 送信に失敗した時は、文字を残して再送できるようにする。
  Future<void> _sendSuggestedSticker(Sticker sticker) async {
    setState(() {
      _stickerSuggestions = const [];
      _suggestionPreviewIndex = null;
    });
    final sent = await _handleStickerPicked(sticker);
    if (!sent || !mounted) return;
    _suppressDraftSync = true;
    _textController.clear();
    _suppressDraftSync = false;
    _clearDraftNow();
  }

  /// 送信直後など、下書きを即座に消したい時に呼ぶ（デバウンス待ちを挟まない）。
  void _clearDraftNow() {
    _draftSaveTimer?.cancel();
    if (!_draftSyncActive) return;
    _lastWrittenDraft = '';
    ref
        .read(conversationPrefsRepositoryProvider)
        .setDraft(
          userId: widget.currentUserId,
          conversationId: widget.conversationId!,
          roomId: widget.roomId!,
          draft: '',
        );
  }

  /// テキスト入力欄のフォーカス制御用（2026-08-12追加）。返信モード開始時に
  /// 自動的にフォーカスを当てる、送信ボタンにフォーカスを奪われないよう
  /// 送信直後に取り戻す、の2用途で使う（[_startReply]/[_send]参照）。
  final _composerFocusNode = FocusNode();

  /// メッセージ一覧（`ScrollablePositionedList`）のスクロール制御・位置監視用
  /// （2026-08-21、`ListView`+`GlobalKey`+`Scrollable.ensureVisible`方式から
  /// 移行。返信先ジャンプ機能は`_itemScrollController.jumpTo(index:)`で
  /// 未ビルドの行にも確定的にジャンプ出来る）。
  final _itemScrollController = ItemScrollController();
  final _itemPositionsListener = ItemPositionsListener.create();

  /// ポップアップ（[ChatScrollGuardScope]/[showAnchoredMenu]参照）表示中に
  /// メッセージ一覧のスクロール位置を保護する為の状態（2026-09-15追加）。
  /// [_popupGuardDepth]はポップアップが入れ子で開かれた場合の保険で、最も
  /// 外側の開始・終了時だけ実際の保存・復元を行う。[_scrollIntentToken]は
  /// [_jumpToMessage]による意図的なジャンプと競合しない為の世代カウンタ
  /// （[_endPopupGuard]参照）。
  int _popupGuardDepth = 0;
  ItemPosition? _popupGuardSavedPosition;

  /// メニューを閉じた後、次フレームで復元判定を行うまでの間の保存位置
  /// （2026-10-10追加）。この間に別のドロップダウンが開かれたら
  /// （[_beginPopupGuard]）、この位置を引き継いで復元を取り消す。
  ItemPosition? _popupGuardPendingRestore;
  int _scrollIntentToken = 0;

  /// 直近に確認出来た表示位置のキャッシュ（2026-09-15追加）。
  /// `ItemPositionsListener.itemPositions`は`ScrollablePositionedList`が
  /// まだ1フレームもレイアウトされていない間（マウント直後・寄合切り替え
  /// 直後等）は空のまま（`scrollable_positioned_list`パッケージの実装上、
  /// `SchedulerBinding.addPostFrameCallback`で1フレーム遅れて値が入る）。
  /// この間に[_beginPopupGuard]やdispose時の位置保存が呼ばれると
  /// `itemPositions.value`が空で保存出来ず、ポップアップ表示時のスクロール
  /// 保護が効かない不具合があった（ユーザー報告「最初はずれるが数回で
  /// 直る」）。[_currentItemPosition]がこのキャッシュへ随時フォールバック
  /// することで解消する。
  ItemPosition? _lastKnownItemPosition;

  /// AppBarのピンアイコン。タップ位置ではなくこのボタン自体の直下に
  /// ポップアップを開くための位置計算に使う（[_openPinnedMessagesPopup]参照）。
  final _pinButtonKey = GlobalKey();

  /// ヘッダーのボタン同士の直接切り替え（[HeaderMenuSwitcher]）の登録先と、
  /// 通話・動画通話ボタンのキー（2026-10-10追加）。
  final _menuSwitcher = HeaderMenuSwitcher();
  final _callButtonKey = GlobalKey();
  final _videoCallButtonKey = GlobalKey();

  /// 自動スクロール開始位置（画面座標）を表示するアイコンの位置計算に使う。
  final _autoScrollAreaKey = GlobalKey();

  /// 入力欄オーバーレイ（返信/編集バー＋テキスト入力欄、build()末尾で
  /// メッセージ一覧の上に重ねて表示する）の実際の高さ計測用。メッセージ
  /// 一覧の下部余白をこの高さに追従させることで、入力欄の裏に完全に
  /// 隠れて見えなくなるメッセージが出ないようにしつつ、入力欄が伸び縮み
  /// する瞬間はメッセージがその下に滑らかに潜り込むように見せる
  /// （2026-07-30、入力欄の直前でメッセージが唐突に途切れて見える不具合の修正）。
  final _composerAreaKey = GlobalKey();
  double _composerAreaHeight = 72;

  /// 候補のぺったんのパネル（入力欄の外に重ねる）の実測の高さ（出ていなければ0）。
  /// メッセージ一覧の下部余白にだけ足し、候補にメッセージが隠れないよう
  /// 一覧をその分だけ押し上げる（「最新へジャンプ」ボタンの位置には足さない）。
  final _stickerPanelKey = GlobalKey();
  double _stickerPanelHeight = 0;

  /// 入力欄の高さが安定したか。安定するまでは一覧を透明にし、高さの変化も
  /// アニメーションさせない（開いた直後にメッセージが動いて「上から降りてくる」
  /// ように見える為）。
  bool _composerAreaMeasured = false;

  /// 開いてから少し経ち、入力欄の高さ変化を滑らかに動かしてよい状態か（2026-11-01）。
  /// 開いた直後に入力欄へカーソルが自動で合うようになり、フォーカス中の180msの
  /// アニメーション条件に開いた直後の高さの揺れが入って、メッセージが上から降りて
  /// 見えた為、[_composerAreaMeasured]になってからも少しの間はアニメーションしない。
  bool _composerAnimationReady = false;
  Timer? _composerAnimationTimer;

  void _markComposerAreaMeasured() {
    if (_composerAreaMeasured) return;
    setState(() => _composerAreaMeasured = true);
    _composerAnimationTimer = Timer(const Duration(milliseconds: 600), () {
      if (mounted) setState(() => _composerAnimationReady = true);
    });
  }

  /// メッセージ入力欄右端の専用ぺったん送信アイコン（2026-08-11追加）の
  /// アンカー位置計算用。デスクトップ幅ではこのキーを基準に
  /// [showStickerPickerPopup]でアイコン付近にポップアップを浮かせる。
  final _stickerButtonKey = GlobalKey();

  /// モバイルのぺったんドック（入力欄の下、[StickerPickerDock]）の段階と、
  /// 開く時に絞り込むぺったん（メッセージ上のぺったんタップ時）。
  /// ぺったん一覧で直前のタブを語らい毎に記憶するキー（寄合単位）。
  String? get _stickerTabKey => stickerTabKey(
    conversationId: widget.conversationId,
    roomId: widget.roomId,
  );

  StickerDockStage _stickerDockStage = StickerDockStage.closed;
  String? _stickerDockPackId;

  /// ドックを縦ドラッグしている間の高さ（下の安全領域を含む）。nullなら段の高さに
  /// 従う。ドックは本体の外に重ねて置き、この高さの分だけ本体を平行移動する
  /// （[KeyboardStableBody.extraShift]、2026-11-21）。
  double? _dockDragHeight;

  double _dockStageHeight(StickerDockStage stage, double screenHeight) =>
      switch (stage) {
        StickerDockStage.closed => 0,
        StickerDockStage.half => StickerPickerDock.halfHeight(screenHeight),
      };

  void _onDockDragUpdate(double dy) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final safeBottom = MediaQuery.viewPaddingOf(context).bottom;
    // 半分より上へは広げない（広げると入力欄が隠れる、2026-12-10）。
    final max = StickerPickerDock.halfHeight(screenHeight) + safeBottom;
    final current =
        _dockDragHeight ??
        _dockStageHeight(_stickerDockStage, screenHeight) + safeBottom;
    setState(() => _dockDragHeight = (current - dy).clamp(0.0, max));
  }

  void _onDockDragEnd(double velocity) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final safeBottom = MediaQuery.viewPaddingOf(context).bottom;
    final current =
        _dockDragHeight ??
        _dockStageHeight(_stickerDockStage, screenHeight) + safeBottom;
    final stage = StickerPickerDock.snap(
      height: math.max(0, current - safeBottom),
      velocity: velocity,
      screenHeight: screenHeight,
    );
    setState(() => _dockDragHeight = null);
    _setStickerDockStage(stage);
  }

  void _setStickerDockStage(StickerDockStage stage, {String? packId}) {
    if (!mounted) return;
    setState(() {
      // 絞り込むぺったんは、閉じる時ではなく開く時に決める（2026-11-21）。閉じる時に
      // 変えると、ドック内の一覧の`key`が変わって閉じ始めに作り直され、その重さで
      // 閉じるアニメーションが飛んで一瞬で閉じていた。
      if (_stickerDockStage == StickerDockStage.closed &&
          stage != StickerDockStage.closed) {
        _stickerDockPackId = packId;
      } else if (stage != StickerDockStage.closed && packId != null) {
        _stickerDockPackId = packId;
      }
      _stickerDockStage = stage;
    });
  }

  /// 入力欄にフォーカスが入った（ソフトキーボードが出る）時は、キーボードと
  /// 同時には出さずドックを閉じる（Discordと同じ切り替え）。
  void _onComposerFocusChanged() {
    // 変換中の文字のカーソル位置（キーボードが付けた背景色）をAndroidから受け取る間だけ動かす。
    if (_composerFocusNode.hasFocus) {
      ImeSpanSync.activate(_textController);
    } else {
      ImeSpanSync.deactivate(_textController);
    }
    if (_composerFocusNode.hasFocus &&
        _stickerDockStage != StickerDockStage.closed) {
      _setStickerDockStage(StickerDockStage.closed);
    }
  }

  /// [_composerAreaKey]が指す入力欄オーバーレイの実際の描画高さを計測し、
  /// [_composerAreaHeight]（メッセージ一覧の下部余白に使う）へ反映する。
  /// テキスト入力欄が複数行になる、返信/編集バーの表示が切り替わるなど
  /// 高さが変わるたびに呼び直す必要がある為、build()から毎フレーム後に
  /// スケジュールする。
  void _measureComposerArea() {
    if (!mounted) return;
    final panel =
        _stickerPanelKey.currentContext?.findRenderObject() as RenderBox?;
    final panelHeight = (panel != null && panel.hasSize)
        ? panel.size.height + 8
        : 0.0;
    if ((panelHeight - _stickerPanelHeight).abs() > 0.5) {
      setState(() => _stickerPanelHeight = panelHeight);
    }
    final box =
        _composerAreaKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) {
      // 入力欄の無い画面（読み取り専用）や選択モード中は計測対象が無い。
      // 一覧を透明のままにしないよう、安定済み扱いにする。
      if ((widget.onSend == null || _selecting || _screenshotSelecting) &&
          !_composerAreaMeasured) {
        _markComposerAreaMeasured();
      }
      return;
    }
    final height = box.size.height;
    if ((height - _composerAreaHeight).abs() > 0.5) {
      setState(() => _composerAreaHeight = height);
    } else {
      // 高さが安定した（変化なしで計測出来た）時点から通常のアニメーションに
      // 戻す。最初の数フレームは入力欄の高さが過渡的に大きく計測される
      // （実測で初回192→次フレーム72）ため、その縮みをアニメーションすると
      // メッセージ全体が上から降りてくる。
      _markComposerAreaMeasured();
    }
  }

  /// 入力欄オーバーレイの背景（2026-11-27刷新）。全スタイルで画面の端から浮かせる。
  /// 劇画は外側を透明にし、入力欄自体（`_GekigaComposerField`）の白塗りと太線で浮かせる。
  /// 他は面の素材のまま角丸の箱にし、左右・下に余白を取る。ガラスは半透明のぼかし、
  /// 他は不透明（フラットは、透明にすると`TextField`自体に塗りが無く視認性を損なう為、
  /// 2026-08-30から不透明のまま）。一覧は`ChatEdgeFade`で、入力欄の上端から下へ薄くなる。
  /// [_composerAreaKey]は[_measureComposerArea]の計測対象の為、
  /// どの分岐でも同じキーを付ける（現在は一番外側の[GestureDetector]に付与、
  /// 子のサイズをそのまま反映するプロキシのため計測結果は変わらない）。
  Widget _buildComposerArea({
    required bool isGlass,
    required bool isGekiga,
    required Widget child,
  }) {
    final progress = _uploadProgress;
    final content = progress == null
        ? child
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [_uploadProgressIndicator(progress), child],
          );
    // 入力欄は全スタイルで画面の端から浮かせる（2026-11-27、劇画の見た目に揃える）。
    // 劇画は入力欄自体（`_GekigaComposerField`）が白塗りと太線で浮いている為、外側は
    // 透明のまま。他のスタイルは、各スタイルの面の素材のまま、角丸の箱にして左右・下に
    // 余白を取る。透けて一覧が見えるかは素材任せ（ガラスだけ半透明、他は不透明）。
    // 下の余白は端末の安全領域を含む。キーボードの有無では変えない（変えると高さが
    // 変わり、`KeyboardStableBody`のずらす量とずれてメッセージが跳ねる）。
    final theme = Theme.of(context);
    final Widget background;
    if (isGekiga) {
      background = Container(child: content);
    } else {
      final Widget card;
      if (isGlass) {
        card = GlassSurface(
          variant: GlassVariant.chrome,
          borderRadius: BorderRadius.circular(24),
          child: content,
        );
      } else if (isBlockTheme(context)) {
        // 版画・チョーク。太い枠（版画は硬い影も、チョークは手描きの線）。
        card = Container(
          decoration: framedCardDecoration(
            context,
            borderRadius: BorderRadius.circular(BlockTheme.radius),
            color: theme.opaqueScaffoldBackground,
          ),
          child: content,
        );
      } else if (isKinariTheme(context)) {
        card = Container(
          decoration: KinariInsetBoxDecoration(
            color: theme.opaqueScaffoldBackground,
            borderRadius: BorderRadius.circular(24),
          ),
          child: appClipRRect(
            context,
            borderRadius: BorderRadius.circular(23),
            child: content,
          ),
        );
      } else {
        card = Container(
          decoration: appBoxDecoration(
            context,
            color: theme.opaqueScaffoldBackground,
            borderRadius: BorderRadius.circular(24),
            // フラットは、他の箱と同じアクセントカラーの線（2026-11-27）。
            border: Border.all(
              color: ref.watch(appUiStyleProvider) == AppUiStyle.flat
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outlineVariant,
            ),
          ),
          child: appClipRRect(
            context,
            borderRadius: BorderRadius.circular(23),
            child: content,
          ),
        );
      }
      background = Padding(
        padding: EdgeInsets.fromLTRB(
          12,
          0,
          12,
          12 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        child: card,
      );
    }
    // 語らい画面全体は`InteractiveSwipeBackTransition`で右スワイプの
    // 「戻る」ジェスチャーに包まれている為、何も指定しないと入力欄上の
    // 横方向のドラッグ（テキスト選択操作等）もそのまま画面遷移として
    // 拾われてしまっていた。ここに横ドラッグを検知するだけの
    // （何もしない）GestureDetectorを挟むと、ジェスチャーアリーナ上は
    // 子側にあるこちらが祖先より先に登録され優先される為、入力欄起点の
    // ドラッグは画面遷移側へ伝播しなくなる（`_MessageInteractions`が
    // 同じ仕組みを使って右方向だけ`InteractiveSwipeBackScope`へ中継して
    // いるのに対し、こちらは中継せずただ吸収するだけでよい、2026-09-26追加）。
    // 劇画スタイルは背景が透明なContainerの為、`opaque`にしないと
    // 余白部分のヒットテストが素通りしてしまう点にも注意。
    return GestureDetector(
      key: _composerAreaKey,
      behavior: HitTestBehavior.opaque,
      onHorizontalDragStart: (_) {},
      onHorizontalDragUpdate: (_) {},
      onHorizontalDragEnd: (_) {},
      child: background,
    );
  }

  /// 画像・動画添付の送信中に表示する進捗バー（2026-09-04追加）。
  /// [_uploadProgress]が非nullの間だけ[_buildComposerArea]が入力欄の上に
  /// 重ねる。
  Widget _uploadProgressIndicator(double progress) {
    final strings = ref.watch(appStringsProvider);
    final percent = (progress * 100).clamp(0, 100).round();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            strings.chatAttachmentUploadingLabel(percent),
            style: const TextStyle(fontSize: 12),
          ),
          const SizedBox(height: 4),
          appClipRRect(
            context,
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress > 0 ? progress : null,
              minHeight: 4,
            ),
          ),
        ],
      ),
    );
  }

  /// 既に既読リクエストを送った（又は送信中の）メッセージIDの集合。
  /// Firestoreからの再送信のたびに同じメッセージへ既読を送り直さない為の重複防止。
  final _markedReadIds = <String>{};

  /// [ChatScreen.onViewed]用。最初の表示で一度呼び、以降は新しく届いた他の人の
  /// メッセージがある時だけ呼ぶ。
  final _viewedIds = <String>{};
  bool _viewedInitial = false;

  /// メッセージの削除用・範囲選択モード。1件を長押しして「メッセージを削除」
  /// を選ぶと入り、以降はタップで選択のオン/オフを切り替える（連続していない
  /// 複数選択も可能）。スクリーンショット機能（[_screenshotSelecting]）とは
  /// 別モードで、同時には成立しない（2026-08-09、当初は同じ状態を共有する
  /// 実装だったが、削除は「バラバラに複数選択」・スクリーンショットは
  /// 「区間選択」と選び方の性質が違うため分離した）。
  bool _selecting = false;
  final _selectedMessageIds = <String>{};

  /// 範囲選択の目的が要約か（falseならスクリーンショット）。
  bool _rangeForSummary = false;

  /// 要約のカードの中身。nullなら出さない。
  _SummaryState? _summary;
  int _summaryRequest = 0;

  /// 同じ範囲と本文の要約は、画面を開いている間だけ覚える。
  final _summaryCache = <String, String>{};

  /// スクリーンショット用の範囲選択モード中かどうか（2026-08-09追加）。
  /// [_selecting]（削除用）とは独立した状態。タップの付け外しは
  /// [_selectedMessageIds]と全く同じトグル方式（[_toggleScreenshotSelected]）
  /// だが、実際にハイライト・撮影対象になるのは[_screenshotEffectiveIds]で
  /// 「選択済みの最古〜最新の間を全て埋めた」区間（2026-08-09、当初は
  /// 起点・終点の2点だけを保持する方式だったが、同じメッセージを再タップ
  /// しても値が変わらず「チェックを外せない」ように見える不具合があった
  /// ため、削除機能と同じ可逆的なトグル方式に変更した）。
  bool _screenshotSelecting = false;
  final _screenshotSelectedIds = <String>{};

  /// 文言コピー用に、現在「本文が選択可能」になっているメッセージ1件の
  /// ID（2026-08-09追加）。削除・スクリーンショットは複数メッセージの
  /// 選択だが、コピーは長押しした1件の本文中の一部を選ぶ機能の為、
  /// `Set`ではなく単一のnullableフィールドで持つ。
  String? _textCopyMessageId;

  /// [_textCopyMessageId]がセットされている間の本文表示・選択を担う
  /// `TextField`（読み取り専用）用コントローラ。`TextEditingController`は
  /// 普通のオブジェクトなので`text`/`selection`を直接いつでも設定出来る
  /// （2026-08-24変更。以前は`SelectionArea`＋`GlobalKey`だったが、選択
  /// ハイライトが実際の画面に描画されない不具合があり、`TextField`と同じ
  /// `RenderEditable`系の選択機構に乗り換えた）。1件しか同時に成立しない
  /// ため使い回しでよい。
  late final _partialCopyController = LinkifiedEditingController();

  /// 返信中・編集中のメッセージ（同時にはどちらか一方のみ）。入力欄上部に
  /// プレビューバーとして表示し、キャンセルボタンでnullに戻す。
  Message? _replyingTo;

  /// 次の1回の送信を予定にする日時（送信ボタンのメニュー・＋メニューで設定、2026-11-10）。
  DateTime? _scheduledAt;

  /// 二重返信の2件目の返信先（2026-11-06）。返信中にもう一度「返信」を選ぶと入る。
  /// 1件目（[_replyingTo]）が無い間は常にnull。
  Message? _replyingTo2;
  Message? _editingMessage;

  /// 返信先ジャンプ機能用に、現在表示中の各メッセージ行の
  /// `ScrollablePositionedList`上のインデックス（2026-08-21、`GlobalKey`＋
  /// `Scrollable.ensureVisible`方式から移行）。build()内でsetStateを介さず
  /// 直接更新する（[_cachedMessages]と同じパターン、このフィールド自体は
  /// 再描画のトリガーにする必要が無い為）。
  Map<String, int> _messageIndexById = {};

  /// 「最新へジャンプ」ボタンの表示可否（[_cacheLatestItemPosition]が更新）。
  final _showJumpToLatest = ValueNotifier<bool>(false);

  /// 過去を読んでいる間に届いた、他の人の一番新しい投稿。入力欄の上の帯で知らせる
  /// （2026-12-07）。最新が見えたら消す。
  final _peekMessage = ValueNotifier<Message?>(null);

  /// 新着の行の動き（[MessageEntrance]、2026-12-01）。画面を開いた後に現れたメッセージの検出
  /// （最初の表示は、全て既知にして動かさない）と、これから動かす行のid。
  Set<String>? _knownMessageIds;
  DateTime? _newestMessageAt;
  final Set<String> _entranceIds = {};

  /// [_messageIndexById]の逆引き（indexが指す行のメッセージID、日付区切り等
  /// メッセージでない行はnull）。dispose時に表示位置をメッセージIDの
  /// アンカーへ変換する為に使う（2026-10-04追加）。
  List<String?> _messageIdByIndex = const [];

  /// [_messageIndexById]構築時点でのメッセージ一覧の総行数
  /// （日付区切り等を含む、[_maybeLoadOlderMessages]の閾値判定用）。
  int _entryCount = 0;

  /// [widget.messagesStream]に含まれない返信先へジャンプする際、
  /// [widget.onFetchMessagesAround]で1回だけ取得したメッセージを一時的に
  /// 保持しておく置き場（購読はしないので、ここに置かないと再ビルドのたびに
  /// 消えてしまう）。build()で[widget.messagesStream]の内容とマージして表示する。
  final _extraMessages = <String, Message>{};

  /// 直近のStreamBuilderスナップショット（新しい順）のキャッシュ。
  /// スクリーンショット機能は、選択後にダイアログでのユーザー確認を挟んで
  /// から実際のキャプチャを行うため、選択した時点のローカル変数
  /// （combined/messagesById）ではなく、常に最新化されるこのキャッシュから
  /// Messageを引く（2026-08-09追加）。`_extraMessages`と同じく、build()内で
  /// setStateを介さず直接更新する（このフィールド自体は再描画のトリガーに
  /// する必要が無い為）。
  List<Message> _cachedMessages = [];

  /// ジャンプ直後に対象メッセージを一瞬ハイライトする為の状態。
  String? _highlightedMessageId;

  /// 返信元メッセージへジャンプする（2026-08-21、`ScrollablePositionedList`
  /// への移行に伴い書き換え）。`ItemScrollController.jumpTo(index:)`は
  /// 対象行が事前にビルドされていなくても確定的にジャンプ出来る為、旧実装
  /// にあったGlobalKeyのビルド待ちリトライ・`Scrollable.ensureVisible`の
  /// 再試行は不要になった。
  /// 引用のタップで返信先へ飛んだ後、元のメッセージ（引用していた側）へ戻る為のid
  /// （2026-11-06）。nullなら「元のメッセージに戻る」ブロックを出さない。
  String? _returnToMessageId;

  /// 引用をタップした時。返信先へ飛び、飛べたら元のメッセージへ戻るブロックを出す。
  Future<void> _jumpToReplyTarget(String targetId, String fromMessageId) async {
    final jumped = await _jumpToMessage(targetId);
    if (!mounted || !jumped) return;
    // 一覧の位置の通知はレイアウトの後に届く。ジャンプ後の位置になるまで待つ。
    await WidgetsBinding.instance.endOfFrame;
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    // 元のメッセージが画面内に見えているなら、戻るブロックは出さない（2026-11-21）。
    // 出すかどうかはこの時点で1回だけ決める。後でスクロールして画面外へ出ても出さない。
    final fromIndex = _messageIndexById[fromMessageId];
    if (fromIndex != null && _isItemFullyVisible(fromIndex)) {
      setState(() => _returnToMessageId = null);
      return;
    }
    setState(() => _returnToMessageId = fromMessageId);
  }

  /// 「元のメッセージに戻る」。ブロックは戻ったら消す。
  Future<void> _returnToOriginalMessage() async {
    final id = _returnToMessageId;
    if (id == null) return;
    setState(() => _returnToMessageId = null);
    await _jumpToMessage(id);
  }

  Future<bool> _jumpToMessage(String messageId) async {
    // ポップアップを閉じた際の位置復元（[_endPopupGuard]参照）と競合しない
    // よう、意図的なジャンプが発生したことを世代トークンで記録しておく
    // （2026-09-15追加）。
    _scrollIntentToken++;
    var index = _messageIndexById[messageId];
    if (index == null) {
      final fetched = await widget.onFetchMessagesAround?.call(messageId);
      if (!mounted) return false;
      if (fetched == null || fetched.isEmpty) {
        // フェッチしても存在しない＝対象メッセージが本当に無い
        // （全員から削除され物理削除済み等）と確定出来るケース。
        _showJumpNotFoundBanner();
        return false;
      }
      setState(() {
        for (final message in fetched) {
          _extraMessages[message.messageId] = message;
        }
      });
      // フェッチ結果がbuild()に反映され_messageIndexByIdへ載るまで1フレーム待つ。
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return false;
      index = _messageIndexById[messageId];
    }
    if (index == null || !_itemScrollController.isAttached) {
      _showJumpNotFoundBanner();
      return false;
    }

    // 既に見えている行は動かさず、揺れだけを再生する（2026-11-21）。最新付近の行を
    // 中央へ寄せようとすると置き切れず、次のフレームの位置補正で一覧が跳ねていた。
    final fullyVisible = _isItemFullyVisible(index);
    if (!fullyVisible) {
      _itemScrollController.jumpTo(index: index, alignment: 0.5);
    }

    setState(() => _highlightedMessageId = messageId);
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (!mounted) return;
      setState(() => _highlightedMessageId = null);
    });
    return true;
  }

  /// 直近の構築での、上部バーの下端の高さ。名前の行を含む。
  double _topBarHeight = 0;

  /// 上部バーを出していないか（[ChatScreen.hideToolbar]、選択中を除く）。
  bool get _toolbarHidden =>
      widget.hideToolbar && !_selecting && !_screenshotSelecting;

  /// 一覧の[index]行が、上部バー・入力欄の裏を除いた見える範囲に完全に収まって
  /// いるか（[isItemFullyVisible]）。
  bool _isItemFullyVisible(int index) {
    final box = _autoScrollAreaKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return false;
    for (final position in _itemPositionsListener.itemPositions.value) {
      if (position.index != index) continue;
      final topInset = widget.banner == null && !_toolbarHidden
          ? _topBarHeight
          : 0.0;
      return isItemFullyVisible(
        leadingEdge: position.itemLeadingEdge,
        trailingEdge: position.itemTrailingEdge,
        viewportHeight: box.size.height,
        bottomInset: widget.onSend != null
            ? _composerAreaHeight + _stickerPanelHeight
            : 0,
        topInset: topInset,
      );
    }
    return false;
  }

  /// [_jumpToMessage]で返信元メッセージが見つからなかった場合の通知。参加者
  /// 全員がその後削除し物理削除済みのメッセージへの返信等で恒久的に起こり
  /// うる為、無反応のままにせず理由を伝える（2026-08-14追加）。
  void _showJumpNotFoundBanner() {
    showAutoDismissBanner(
      context,
      message: ref.read(appStringsProvider).chatJumpNotFoundMessage,
    );
  }

  /// AppBarのピンアイコンをタップした時、ボタンの真下にピン留め済み
  /// メッセージ一覧をポップアップ表示する（2026-08-30追加）。追跡・ジャンプの
  /// 仕組みは引用プレビューのタップ（[_jumpToMessage]）と共通。
  Future<void> _openPinnedMessagesPopup() async {
    final position = computeButtonAnchoredMenuPosition(
      context,
      buttonKey: _pinButtonKey,
      narrowAnchorKey: widget.menuAnchorKey,
    );
    if (position == null) return;
    final strings = ref.read(appStringsProvider);

    final ids = widget.pinnedMessageIds;
    final fetchMessage = widget.onFetchMessage;
    final loaded = ids.isEmpty || fetchMessage == null
        ? const <({String id, Message message})>[]
        : [
            for (final r in await Future.wait(
              ids.reversed.map(
                (id) async => (id: id, message: await fetchMessage(id)),
              ),
            ))
              if (r.message != null) (id: r.id, message: r.message!),
          ];
    if (!mounted) return;
    final vocabulary = ref.read(vocabularyProvider);
    final timeFormat = ref.read(messageTimeFormatProvider);
    final uiStyle = ref.read(appUiStyleProvider);

    final action = await showAnchoredMenu<String>(
      context: context,
      position: position,
      anchorKey: _pinButtonKey,
      color: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      items: [
        PopupMenuItem<String>(
          enabled: false,
          padding: EdgeInsets.zero,
          child: _PinnedMessagesPopupContent(
            initialEntries: loaded,
            strings: strings,
            vocabulary: vocabulary,
            timeFormat: timeFormat,
            conversationId: widget.conversationId,
            uiStyle: uiStyle,
            onUnpinMessage: widget.onUnpinMessage,
          ),
        ),
      ],
    );
    if (action != null) _jumpToMessage(action);
  }

  /// 「返信」を選んだ時。返信中にもう一度選ぶと2件目として追加する（二重返信、
  /// 2026-11-06）。同じメッセージを選び直しても増えず、3件目は2件目を入れ替える。
  void _startReply(Message message) {
    setState(() {
      _editingMessage = null;
      final first = _replyingTo;
      if (first == null) {
        _replyingTo = message;
        _replyingTo2 = null;
      } else if (first.messageId != message.messageId) {
        _replyingTo2 = message;
      }
    });
    _composerFocusNode.requestFocus();
  }

  /// 返信バーの×。1件目を外すと2件目が1件目に繰り上がる（[first]がfalseなら2件目を外す）。
  void _removeReplyTarget({required bool first}) {
    setState(() {
      if (first) {
        _replyingTo = _replyingTo2;
      }
      _replyingTo2 = null;
    });
  }

  void _startEdit(Message message) {
    // 編集対象メッセージの本文で、この寄合の下書きを上書きしないよう
    // 書き込みリスナーを止めておく（2026-08-13追加）。
    _suppressDraftSync = true;
    setState(() {
      _editingMessage = message;
      _replyingTo = null;
      _replyingTo2 = null;
      _textController.text = message.content;
    });
    _composerFocusNode.requestFocus();
  }

  void _cancelComposerContext() {
    final wasEditing = _editingMessage != null;
    setState(() {
      _replyingTo = null;
      _replyingTo2 = null;
      _editingMessage = null;
      if (wasEditing) _textController.clear();
    });
    if (wasEditing) _suppressDraftSync = false;
  }

  void _enterSelectionMode(String messageId) {
    setState(() {
      _selecting = true;
      _selectedMessageIds
        ..clear()
        ..add(messageId);
      // 削除用の選択とスクリーンショット用の範囲選択・コピー用の文言選択は
      // 別モードの為、どれか1つに入ったら他は必ず抜ける（同時には成立
      // しない）。
      _screenshotSelecting = false;
      _screenshotSelectedIds.clear();
      _textCopyMessageId = null;
    });
  }

  void _toggleSelected(String messageId) {
    setState(() {
      if (!_selectedMessageIds.remove(messageId)) {
        _selectedMessageIds.add(messageId);
      }
    });
  }

  void _exitSelectionMode() {
    setState(() {
      _selecting = false;
      _selectedMessageIds.clear();
    });
  }

  /// スクリーンショット用の範囲選択モードに入る。削除用の複数選択とは
  /// 別モードで、長押しした1件を選択済みにして開始する（2026-08-09、
  /// 削除機能との混同を避けるためユーザー指摘を受けて分離）。
  /// 範囲選択を要約にも使う。選び方はスクリーンショットと同じ（2026-12-25追加）。
  void _enterSummarySelection(String messageId) {
    _enterScreenshotSelection(messageId);
    setState(() => _rangeForSummary = true);
  }

  Future<void> _confirmSummarySelected() async {
    final ids = _screenshotEffectiveIds(_cachedMessages);
    final selected =
        _cachedMessages.where((m) => ids.contains(m.messageId)).toList()..sort(
          (a, b) => (a.sentAt?.toDate() ?? DateTime.now()).compareTo(
            b.sentAt?.toDate() ?? DateTime.now(),
          ),
        );
    _exitScreenshotSelection();
    final strings = ref.read(appStringsProvider);
    final locale = switch (ref.read(appLocaleProvider)) {
      AppLocale.japanese => 'ja',
      AppLocale.french => 'fr',
      _ => 'en',
    };
    final request = ++_summaryRequest;
    void show(_SummaryState state) {
      // 閉じた後や、別の範囲を要約し始めた後の結果は、出さない。
      if (mounted && request == _summaryRequest) {
        setState(() => _summary = state);
      }
    }

    show(const _SummaryState.loading());
    try {
      final inputs = <SummaryInput>[];
      for (final message in selected) {
        final text =
            (message.contentType == 'text' ? message.content : message.caption)
                ?.trim() ??
            '';
        if (text.isEmpty) continue;
        inputs.add((
          sender: await _summarySenderName(message),
          // 秒より下は、要約には要らない。
          sentAt: (message.sentAt?.toDate() ?? DateTime.now())
              .toString()
              .substring(0, 16),
          text: text,
        ));
      }
      if (inputs.isEmpty) {
        show(_SummaryState.error(strings.chatSummaryNoText));
        return;
      }
      final key = '$locale\n${inputs.join('\n')}';
      final summary = _summaryCache[key] ??= await ref
          .read(summaryRepositoryProvider)
          .summarize(inputs, locale: locale);
      show(_SummaryState.done(summary));
    } on SummaryException catch (e) {
      show(
        _SummaryState.error(switch (e.failure) {
          SummaryFailure.tooLarge => strings.chatSummaryTooLarge,
          SummaryFailure.rateLimited => strings.chatSummaryRateLimited,
          SummaryFailure.timeout => strings.chatSummaryTimeout,
          SummaryFailure.other => strings.chatSummaryFailed,
        }),
      );
    } catch (e, st) {
      debugPrint('Failed to summarise: $e\n$st');
      show(_SummaryState.error(strings.chatSummaryFailed));
    }
  }

  /// 画面の呼び名と同じ順で決める（自分が付けた呼び名、語らいでの呼び名、Rhing Seed）。
  Future<String> _summarySenderName(Message message) async {
    final botName = message.botName;
    if (botName != null && message.assistantOwnerId == null) return botName;
    final userId = message.assistantOwnerId ?? message.senderId;
    final user = await ref.read(userRepositoryProvider).getUser(userId);
    return resolveDisplayName(
      alias: aliasOf(ref.read(myContactAliasesProvider).value, userId),
      nickname: user?.effectiveNicknameFor(widget.conversationId)?.text,
      rhingSeed: user?.rhingSeed ?? message.senderRhingSeed ?? '?',
    );
  }

  void _closeSummary() {
    _summaryRequest++;
    setState(() => _summary = null);
  }

  void _enterScreenshotSelection(String messageId) {
    setState(() {
      _rangeForSummary = false;
      _screenshotSelecting = true;
      _screenshotSelectedIds
        ..clear()
        ..add(messageId);
      // 削除用の選択モード・コピー用の文言選択モードと同時には成立しない。
      _selecting = false;
      _selectedMessageIds.clear();
      _textCopyMessageId = null;
    });
  }

  /// 部分コピー用の文言選択モードに入る。長押しメニューの「部分コピー」
  /// から呼ばれる（2026-08-09、メッセージへの直接コピー＝ホバーでの入り口は
  /// 廃止し、メニュー経由のみに変更）。削除・スクリーンショットのような
  /// 複数メッセージ選択ではなく、[messageId]1件だけの本文（[content]）を
  /// 選択可能にし、入った直後は全文が選択済みの状態からスタートする
  /// （カーソルでコピーしたい範囲だけに絞り込める）。終了は明示的な×ボタン
  /// ではなく、コピー操作（Ctrl+C／選択ツールバーの「コピー」）をした時点で
  /// 自動的に行う（[_copyPartialSelectionAndExit]参照、2026-08-09変更）。
  ///
  /// `TextEditingController`は普通のオブジェクトなので、`SelectionArea`
  /// 時代のようにGlobalKey・複数フレーム待機を挟先ずその場で
  /// `text`/`selection`を設定出来る（2026-08-24変更）。
  void _enterTextCopyMode(String messageId, String content) {
    _partialCopyController.text = content;
    _partialCopyController.selection = TextSelection(
      baseOffset: 0,
      extentOffset: content.length,
    );
    setState(() {
      _textCopyMessageId = messageId;
      _selecting = false;
      _selectedMessageIds.clear();
      _screenshotSelecting = false;
      _screenshotSelectedIds.clear();
    });
  }

  void _exitTextCopyMode() {
    setState(() => _textCopyMessageId = null);
  }

  /// 部分コピーモード中に、選択済みの文字列をクリップボードへコピーして
  /// モードを終了する（Ctrl+C・選択ツールバーの「コピー」ボタン双方から
  /// 呼ばれる共通処理、2026-08-09追加）。選択範囲は`_partialCopyController`
  /// （`TextEditingController`）自身が保持している為、専用のキャッシュ
  /// フィールドは不要（2026-08-24、`onSelectionChanged`が`TextField`には
  /// 公開されていないため`.selection`を直接参照する方式に変更）。
  void _copyPartialSelectionAndExit() {
    final selection = _partialCopyController.selection;
    if (selection.isValid && !selection.isCollapsed) {
      final text = _partialCopyController.text.substring(
        selection.start,
        selection.end,
      );
      if (text.isNotEmpty) {
        CopiedMentions.remember(
          text,
          _cachedMessages
              .where((m) => m.messageId == _textCopyMessageId)
              .firstOrNull,
        );
        Clipboard.setData(ClipboardData(text: text));
      }
    }
    _exitTextCopyMode();
  }

  /// 長押しメニューの「コピー」。選択操作を挟先ず、メッセージ本文全体を
  /// 即座にクリップボードへコピーする（2026-08-09、部分コピーとは別の
  /// 即時実行アクション）。完了通知は表示しない（2026-08-12、成功通知の
  /// 全面廃止方針）。
  Future<void> _copyMessageText(Message message) async {
    CopiedMentions.remember(message.content, message);
    await Clipboard.setData(ClipboardData(text: message.content));
  }

  /// 寄合単位の共有アルバムへの登録ボトムシートを開く（2026-08-30追加）。
  /// `widget.conversationId`/`widget.roomId`が非nullの場合のみ呼び出し元
  /// （`_MessageRow.onAddToAlbum`）から渡される。
  void _addToAlbum(Message message) {
    showAlbumPickerSheet(
      context,
      isDm: widget.isDm,
      conversationId: widget.conversationId!,
      roomId: widget.roomId!,
      message: message,
      currentUserId: widget.currentUserId,
    );
  }

  /// 他の住人のメッセージを通報する（2026-11-22追加）。`widget.conversationId`/
  /// `widget.roomId`が非nullの場合のみ呼び出し元（`_MessageRow.onReportMessage`）から渡される。
  /// 一対の会話はdmId、広場の会話はgroupIdとして送る。
  void _reportMessage(Message message) {
    showReportDialog(
      context,
      ReportMessageTarget(
        dmId: widget.isDm ? widget.conversationId! : null,
        groupId: widget.isDm ? null : widget.conversationId!,
        roomId: widget.roomId!,
        messageId: message.messageId,
      ),
    );
  }

  /// 予定追加通知メッセージ（`contentType: 'calendarEventCreated'`）をタップ
  /// した際、その予定の出欠確認ポップアップを開く（2026-09-04追加）。
  /// `widget.conversationId`/`widget.roomId`が非nullの場合のみ呼び出し元
  /// （`_MessageRow.onOpenCalendarEvent`）から渡される。`_MessageRow`は
  /// `currentUserId`しか持たない為、`showCalendarEventDetailDialog`が
  /// 必要とするフルの`AppUser`をここで単発取得する。
  Future<void> _openCalendarEvent(Message message) async {
    final eventId = message.calendarEventId;
    if (eventId == null) return;
    final conversationId = widget.conversationId!;
    final roomId = widget.roomId!;
    final event = await ref
        .read(calendarEventRepositoryProvider)
        .getEvent(
          isDm: widget.isDm,
          conversationId: conversationId,
          roomId: roomId,
          eventId: eventId,
        );
    if (event == null || !mounted) return;
    final currentUser = await ref
        .read(userRepositoryProvider)
        .getUser(widget.currentUserId);
    if (currentUser == null || !mounted) return;
    showCalendarEventDetailDialog(
      context,
      isDm: widget.isDm,
      conversationId: conversationId,
      roomId: roomId,
      event: event,
      currentUser: currentUser,
    );
  }

  /// 日程調整開始通知メッセージ（`contentType: 'scheduleCoordinationCreated'`）
  /// をタップした際、その日程調整の投票ダイアログを開く（2026-09-05追加、
  /// `_openCalendarEvent`と同じ構造）。
  Future<void> _openScheduleCoordination(Message message) async {
    final coordinationId = message.scheduleCoordinationId;
    if (coordinationId == null) return;
    final conversationId = widget.conversationId!;
    final roomId = widget.roomId!;
    final coordination = await ref
        .read(scheduleCoordinationRepositoryProvider)
        .getCoordination(
          isDm: widget.isDm,
          conversationId: conversationId,
          roomId: roomId,
          coordinationId: coordinationId,
        );
    if (coordination == null || !mounted) return;
    final currentUser = await ref
        .read(userRepositoryProvider)
        .getUser(widget.currentUserId);
    if (currentUser == null || !mounted) return;
    showScheduleCoordinationDetailDialog(
      context,
      isDm: widget.isDm,
      conversationId: conversationId,
      roomId: roomId,
      coordination: coordination,
      currentUser: currentUser,
    );
  }

  /// 投票開始通知メッセージ（`contentType: 'pollCreated'`）をタップした際、
  /// その投票の詳細/投票ダイアログを開く（2026-09-06追加、
  /// `_openScheduleCoordination`と同じ構造）。
  Future<void> _openPoll(Message message) async {
    final pollId = message.pollId;
    if (pollId == null) return;
    final conversationId = widget.conversationId!;
    final roomId = widget.roomId!;
    final poll = await ref
        .read(pollRepositoryProvider)
        .getPoll(
          isDm: widget.isDm,
          conversationId: conversationId,
          roomId: roomId,
          pollId: pollId,
        );
    if (poll == null || !mounted) return;
    final currentUser = await ref
        .read(userRepositoryProvider)
        .getUser(widget.currentUserId);
    if (currentUser == null || !mounted) return;
    showPollDetailDialog(
      context,
      isDm: widget.isDm,
      conversationId: conversationId,
      roomId: roomId,
      poll: poll,
      currentUser: currentUser,
    );
  }

  /// ノート作成通知メッセージ（`contentType: 'noteCreated'`）をタップした
  /// 際、呼び出し元（`DmChatPane`/`GroupChatPane`）へnoteIdを伝えて全画面
  /// エディタを開かせる（2026-09-06追加、`widget.onOpenNote`参照）。
  void _openNote(Message message) {
    final noteId = message.noteId;
    if (noteId == null) return;
    widget.onOpenNote?.call(noteId);
  }

  /// 現在の実効範囲（[_screenshotEffectiveIds]）に含まれるメッセージを
  /// クリックした場合は、時系列でそれより後ろ（新しい側）を全て解除する
  /// （「上にあるメッセージを優先する」、2026-08-09変更）。例:
  /// 1〜3件目を選択中に2件目をクリック→1件目だけ残る。範囲外のメッセージを
  /// クリックした場合はこれまで通り追加し、[_screenshotEffectiveIds]の
  /// 穴埋めで範囲が広がる。
  void _toggleScreenshotSelected(String messageId) {
    setState(() {
      final chronological = [..._cachedMessages]
        ..sort((a, b) {
          final aTime = a.sentAt?.toDate() ?? DateTime.now();
          final bTime = b.sentAt?.toDate() ?? DateTime.now();
          return aTime.compareTo(bTime);
        });
      final effective = _screenshotEffectiveIds(chronological);
      if (effective.contains(messageId)) {
        final idx = chronological.indexWhere((m) => m.messageId == messageId);
        final lo = chronological.indexWhere(
          (m) => effective.contains(m.messageId),
        );
        if (idx == lo) {
          _screenshotSelectedIds.clear();
        } else {
          _screenshotSelectedIds
            ..clear()
            ..addAll(chronological.sublist(lo, idx).map((m) => m.messageId));
        }
      } else {
        _screenshotSelectedIds.add(messageId);
      }
    });
  }

  void _exitScreenshotSelection() {
    setState(() {
      _screenshotSelecting = false;
      _screenshotSelectedIds.clear();
    });
  }

  /// [_screenshotSelectedIds]に含まれるメッセージのうち、[orderedMessages]
  /// （新しい順・古い順どちらでもよい）上で最も古い位置〜最も新しい位置の
  /// 間を全て埋めて返す（「1件目・3件目を選ぶと2件目も自動的に選択される」
  /// という区間選択の実体。実際にトグルされる[_screenshotSelectedIds]自体は
  /// 個別にon/off可能な集合のままにして、表示・撮影対象の算出にのみ
  /// この穴埋めを適用する、2026-08-09変更）。
  Set<String> _screenshotEffectiveIds(List<Message> orderedMessages) {
    if (_screenshotSelectedIds.isEmpty) return const {};
    var lo = -1;
    var hi = -1;
    for (var i = 0; i < orderedMessages.length; i++) {
      if (!_screenshotSelectedIds.contains(orderedMessages[i].messageId)) {
        continue;
      }
      if (lo == -1) lo = i;
      hi = i;
    }
    if (lo == -1) return {..._screenshotSelectedIds};
    return {for (var i = lo; i <= hi; i++) orderedMessages[i].messageId};
  }

  Future<void> _confirmDeleteSelected() async {
    final strings = ref.read(appStringsProvider);
    final isGlass = ref.read(appUiStyleProvider) == AppUiStyle.glass;
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (context) {
        final title = Text(strings.chatDeleteConfirmTitle);
        final content = Text(strings.chatDeleteConfirmMessage);
        final actions = [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            // colorScheme.errorはダークテーマ下では明るいサーモンピンクに
            // 近い色になり白文字が読みにくい為、固定の濃い赤に変更する
            // （2026-08-21、`group_delete_dialog.dart`と同じ対応）。
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(strings.chatDeleteConfirmButton),
          ),
        ];
        // 横幅いっぱいに広がって縦に詰まって見えないよう幅を制限する
        // （2026-08-21、`group_delete_dialog.dart`と同じパターン）。
        return isGlass
            ? ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: GlassAlertDialog(
                  title: title,
                  content: content,
                  actions: actions,
                ),
              )
            : KeyboardAlertDialog(
                constraints: const BoxConstraints(maxWidth: 400),
                title: title,
                content: content,
                actions: actions,
              );
      },
    );
    if (confirmed != true) return;
    final ids = _selectedMessageIds.toList();
    _exitSelectionMode();
    await widget.onHideMessages?.call(ids);
  }

  /// 選択した範囲のスクリーンショットを作成する前に、「呼び名にぼかしを
  /// 入れる」チェックボックス付きの確認ダイアログを出す（2026-08-09追加）。
  /// キャンセルした場合は範囲選択モードを維持する（削除と異なり、選び直す
  /// 余地を残すため即座に[_exitScreenshotSelection]しない）。
  Future<void> _confirmScreenshotSelected() async {
    final strings = ref.read(appStringsProvider);
    final isGlass = ref.read(appUiStyleProvider) == AppUiStyle.glass;
    var blur = false;
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final title = Text(strings.chatScreenshotDialogTitle);
          final content = AppCheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: blur,
            title: Text(strings.chatScreenshotBlurCheckboxLabel),
            onChanged: (value) => setDialogState(() => blur = value ?? false),
          );
          final actions = [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(strings.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(strings.chatScreenshotConfirmButton),
            ),
          ];
          // コンピューターで、チェックボックスの文言が狭い幅で折り返して縦長になるため、
          // 横幅を確保する（2026-11-14）。
          const dialogConstraints = BoxConstraints(
            minWidth: 360,
            maxWidth: 420,
          );
          final dialog = isGlass
              ? GlassAlertDialog(
                  constraints: dialogConstraints,
                  title: title,
                  content: content,
                  actions: actions,
                )
              : KeyboardAlertDialog(
                  constraints: dialogConstraints,
                  title: title,
                  content: content,
                  actions: actions,
                );

          return dialog;
        },
      ),
    );
    if (confirmed != true) return;
    final ids = _screenshotEffectiveIds(_cachedMessages).toList();
    _exitScreenshotSelection();
    await _captureAndShareScreenshot(ids, blurSenderInfo: blur);
  }

  /// [ids]に対応するメッセージだけをオフスクリーンに組み立てて画像化し、
  /// 共有シート（[SharePlus]）へ渡す（2026-08-09追加）。選択は連続していなく
  /// てもよい為、表示中のビューポートをそのまま撮影するのではなく、
  /// 選択分だけを別のウィジェットツリーとして`Overlay`上に組み立てて
  /// キャプチャする（`Offstage`は`offstage:true`の間`paint`自体を行わない
  /// ため、`RepaintBoundary.toImage()`用のレイヤーが作られず使えない）。
  ///
  /// 選択範囲全体を1枚の巨大な画像として`RepaintBoundary`ごとキャプチャ
  /// すると、件数が増えるほど動作が重くなり、合成画像の物理ピクセル数が
  /// GPU/Skiaの最大テクスチャサイズを超えた時点で`toImage()`自体が失敗する
  /// 不具合があった（2026-09-15修正）。[_kScreenshotChunkMessageCount]件
  /// 毎に複数の`RepaintBoundary`へ分割してそれぞれ個別にキャプチャし、
  /// 複数枚のPNGとして共有する（1枚に合成し直すと結局同じ上限に当たり
  /// 得る為、分割したまま複数ファイルで共有する）。選択件数がこの定数
  /// 以下なら従来通り1枚になり、挙動は変わらない。
  Future<void> _captureAndShareScreenshot(
    List<String> ids, {
    required bool blurSenderInfo,
  }) async {
    final strings = ref.read(appStringsProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final floatingShadow =
        Theme.of(context).extension<AppThemeExtras>()?.floatingShadow ??
        AppThemeExtras.none;
    final uiStyle = ref.read(appUiStyleProvider);
    final layoutStyle = ref.read(chatLayoutStyleProvider);
    final timeFormat = ref.read(messageTimeFormatProvider);
    final locale = ref.read(appLocaleProvider);
    final vocabulary = ref.read(vocabularyProvider);
    final scaffoldBackground = Theme.of(context).opaqueScaffoldBackground;
    // 高DPI環境（devicePixelRatio 3〜4等）では物理ピクセル数が過大になり
    // 重くなる/失敗しやすくなるため上限を設ける（2026-09-15追加）。
    final devicePixelRatio = MediaQuery.devicePixelRatioOf(
      context,
    ).clamp(1.0, 2.0);
    final chatAreaWidth =
        (_autoScrollAreaKey.currentContext?.findRenderObject() as RenderBox?)
            ?.size
            .width ??
        MediaQuery.sizeOf(context).width;

    final idSet = ids.toSet();
    final selected =
        _cachedMessages.where((m) => idSet.contains(m.messageId)).toList()
          ..sort((a, b) {
            final aTime = a.sentAt?.toDate() ?? DateTime.now();
            final bTime = b.sentAt?.toDate() ?? DateTime.now();
            return aTime.compareTo(bTime);
          });
    if (selected.isEmpty) {
      if (!mounted) return;
      _bannerTimer = showAutoDismissBanner(
        context,
        message: strings.chatScreenshotErrorMessage,
        previousTimer: _bannerTimer,
      );
      return;
    }
    final messagesById = {for (final m in _cachedMessages) m.messageId: m};

    // アイコン画像は_MessageRowが内部で非同期に読み込むため、キャプチャ前に
    // 事前読み込みしておかないと空欄のまま撮影されてしまう可能性がある。
    // 1件failしても他のアイコンの撮影を妨げないよう個別にcatchする。
    final iconUrls = <String>{};
    for (final m in selected) {
      final url = ref
          .read(watchedUserProvider(m.senderId))
          .value
          ?.effectiveIconFor(widget.conversationId)
          ?.url;
      if (url != null) iconUrls.add(url);
    }
    if (!mounted) return;
    await Future.wait(
      iconUrls.map(
        (url) =>
            precacheImage(cachedNetworkImage(url), context).catchError((_) {}),
      ),
    );
    if (!mounted) return;

    // 選択範囲を[_kScreenshotChunkMessageCount]件毎のチャンクに分割する。
    // 日付区切りはチャンクの先頭でその日の分を出し直す（各画像が単独で
    // 見ても日付が分かるようにする為）。
    final chunks = <List<Widget>>[];
    var currentRows = <Widget>[];
    var currentCount = 0;
    DateTime? currentDay;
    for (final message in selected) {
      if (currentCount >= _kScreenshotChunkMessageCount) {
        chunks.add(currentRows);
        currentRows = <Widget>[];
        currentCount = 0;
        currentDay = null;
      }
      final sentAt = message.sentAt?.toDate();
      if (sentAt != null &&
          (currentDay == null || !isSameDay(sentAt, currentDay))) {
        currentDay = sentAt;
        currentRows.add(
          _DateSeparator(date: sentAt, locale: locale, uiStyle: uiStyle),
        );
      }
      currentRows.add(
        _MessageRow(
          key: ValueKey('capture_${message.messageId}'),
          customEmojis: widget.customEmojis,
          message: message,
          isMe: _isMine(message),
          currentUserId: widget.currentUserId,
          timeLabel: sentAt != null
              ? formatMessageTime(sentAt, timeFormat)
              : null,
          colorScheme: colorScheme,
          floatingShadow: floatingShadow,
          uiStyle: uiStyle,
          readReceiptsEnabled: widget.readReceiptsEnabled,
          readReceiptsCountOnly: widget.readReceiptsCountOnly,
          layoutStyle: layoutStyle,
          isDm: widget.isDm,
          forceShowSenderInfo: widget.forceShowSenderInfo,
          conversationId: widget.conversationId,
          roomId: widget.roomId,
          senderNameColorResolver: widget.senderNameColorResolver,
          mentionRoleColors: widget.mentionRoleColors,
          mentionCandidates: widget.mentionCandidates,
          blurSenderInfo: blurSenderInfo,
          messagesById: messagesById,
          timeFormat: timeFormat,
          vocabulary: vocabulary,
        ),
      );
      currentCount++;
    }
    if (currentRows.isNotEmpty) chunks.add(currentRows);

    final chunkKeys = [for (var i = 0; i < chunks.length; i++) GlobalKey()];
    final overlay = Overlay.of(context);
    final entry = OverlayEntry(
      // Web(CanvasKit)では極端に画面外（大きな負の座標）へ置いた
      // RepaintBoundaryがtoImage()で正しく描画されない不具合がある為、
      // 実座標としては画面左上（0,0）に置いた上でClipRectで見た目上0x0に
      // 畳んで隠す（ClipRectによる祖先側のクリップはRepaintBoundary自身の
      // 独立したレイヤーには影響しない為、toImage()側は全体を正しく
      // キャプチャ出来る、2026-08-09変更）。
      builder: (context) => Positioned(
        left: 0,
        top: 0,
        width: 0,
        height: 0,
        child: ClipRect(
          child: Material(
            type: MaterialType.transparency,
            child: OverflowBox(
              minWidth: 0,
              maxWidth: double.infinity,
              minHeight: 0,
              maxHeight: double.infinity,
              alignment: Alignment.topLeft,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < chunks.length; i++)
                    RepaintBoundary(
                      key: chunkKeys[i],
                      child: ColoredBox(
                        color: scaffoldBackground,
                        child: SizedBox(
                          width: chatAreaWidth,
                          // 通常のメッセージ一覧（ListView）が持つ12pxの
                          // 余白を再現する。これが無いとアイコンの左上
                          // 突き出し部分（GekigaPhotoFrameのoverflow）が
                          // 撮影範囲の外に出て左端が欠けて見える
                          // （2026-08-09追加）。
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: chunks[i],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(entry);
    final pngList = <Uint8List>[];
    try {
      // ネットワーク画像・レイアウトが確実に反映されるよう2フレーム待つ。
      await WidgetsBinding.instance.endOfFrame;
      await WidgetsBinding.instance.endOfFrame;
      for (final key in chunkKeys) {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: devicePixelRatio);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        final bytes = byteData?.buffer.asUint8List();
        if (bytes == null) throw StateError('toByteData returned null');
        pngList.add(bytes);
      }
    } catch (e, st) {
      // web-serverターゲットではflutter runのターミナルへdebugPrintが
      // 転送されない為、ブラウザのDevToolsコンソールでも確認出来るよう
      // 残しておく（2026-08-09追加）。
      debugPrint('スクリーンショットのキャプチャに失敗: $e\n$st');
      if (mounted) {
        _bannerTimer = showAutoDismissBanner(
          context,
          message: strings.chatScreenshotErrorMessage,
          previousTimer: _bannerTimer,
        );
      }
      return;
    } finally {
      entry.remove();
    }
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final multiple = pngList.length > 1;

    // コンピューター版: OS標準のスクリーンショット保存先へ直接書き込む
    // （2026-09-15追加）。以前は全プラットフォームで`SharePlus`の共有シートに
    // 任せていたが、Linuxではファイル共有自体が未対応で常に失敗し、
    // Windows/macOSでも一時ディレクトリ経由でOS標準の共有UIを開くだけで保存先が
    // ユーザーの選択次第で不定だった。
    if (isDesktopPlatform) {
      try {
        final directory = await resolveScreenshotSaveDirectory();
        for (var i = 0; i < pngList.length; i++) {
          final fileName = multiple
              ? 'daidai_screenshot_${timestamp}_${i + 1}.png'
              : 'daidai_screenshot_$timestamp.png';
          final file = File(
            '${directory.path}${Platform.pathSeparator}$fileName',
          );
          await file.writeAsBytes(pngList[i]);
        }
        if (mounted) {
          _bannerTimer = showAutoDismissBanner(
            context,
            message: strings.chatScreenshotSavedMessage(
              pngList.length,
              directory.path,
            ),
            actions: [
              TextButton(
                onPressed: () {
                  dismissAutoDismissBanner();
                  final openCommand = Platform.isWindows
                      ? 'explorer'
                      : Platform.isMacOS
                      ? 'open'
                      : 'xdg-open';
                  Process.run(openCommand, [directory.path]);
                },
                child: Text(strings.chatScreenshotOpenFolderAction),
              ),
            ],
            previousTimer: _bannerTimer,
            kind: BannerKind.success,
          );
        }
      } catch (e, st) {
        debugPrint('スクリーンショットの保存に失敗: $e\n$st');
        if (mounted) {
          _bannerTimer = showAutoDismissBanner(
            context,
            message: strings.chatScreenshotErrorMessage,
            previousTimer: _bannerTimer,
          );
        }
      }
      return;
    }

    // モバイル版: OSの写真ライブラリへ直接保存する（2026-09-15追加）。
    // Android/iOSにはアプリから任意のパスへ書き込める「スクリーンショット
    // ディレクトリ」は無いため（スコープドストレージ/Photosサンドボックス）、
    // `gal`パッケージ経由でMediaStore/PHPhotoLibraryへ追加する。iOSには
    // サードパーティアプリが書き込める「スクリーンショット」専用アルバムが
    // 存在しない（OS自身が撮った本物のスクリーンショットのみ自動分類される
    // 仕組みの為）ので、通常の写真ライブラリへそのまま保存する。Androidは
    // OS標準のスクリーンショットの慣習（`Pictures/Screenshots`）に合わせて
    // アルバムを指定する。
    if (isMobileCallPlatform) {
      try {
        final toAlbum = Platform.isAndroid;
        var hasAccess = await Gal.hasAccess(toAlbum: toAlbum);
        if (!hasAccess) {
          hasAccess = await Gal.requestAccess(toAlbum: toAlbum);
        }
        if (!hasAccess) {
          if (mounted) {
            _bannerTimer = showAutoDismissBanner(
              context,
              message: strings.chatScreenshotPhotoPermissionDeniedMessage,
              previousTimer: _bannerTimer,
            );
          }
          return;
        }
        for (var i = 0; i < pngList.length; i++) {
          await Gal.putImageBytes(
            pngList[i],
            name: multiple
                ? 'daidai_screenshot_${timestamp}_${i + 1}'
                : 'daidai_screenshot_$timestamp',
            album: Platform.isAndroid ? 'Screenshots' : null,
          );
        }
        if (mounted) {
          _bannerTimer = showAutoDismissBanner(
            context,
            message: strings.chatScreenshotSavedToGalleryMessage(
              pngList.length,
            ),
            previousTimer: _bannerTimer,
            kind: BannerKind.success,
          );
        }
      } on GalException catch (e, st) {
        debugPrint('スクリーンショットの保存に失敗: $e\n$st');
        if (mounted) {
          final message = e.type == GalExceptionType.accessDenied
              ? strings.chatScreenshotPhotoPermissionDeniedMessage
              : strings.chatScreenshotErrorMessage;
          _bannerTimer = showAutoDismissBanner(
            context,
            message: message,
            previousTimer: _bannerTimer,
          );
        }
      } catch (e, st) {
        debugPrint('スクリーンショットの保存に失敗: $e\n$st');
        if (mounted) {
          _bannerTimer = showAutoDismissBanner(
            context,
            message: strings.chatScreenshotErrorMessage,
            previousTimer: _bannerTimer,
          );
        }
      }
      return;
    }

    // Web: 従来通りOSの共有シートに委ねる（ブラウザの既定ダウンロード先が
    // 明確な着地点になるため対象外）。
    if (mounted && multiple) {
      _bannerTimer = showAutoDismissBanner(
        context,
        message: strings.chatScreenshotSplitMessage(pngList.length),
        previousTimer: _bannerTimer,
        kind: BannerKind.success,
      );
    }
    try {
      final files = [
        for (var i = 0; i < pngList.length; i++)
          XFile.fromData(
            pngList[i],
            mimeType: 'image/png',
            name: multiple
                ? 'daidai_screenshot_${timestamp}_${i + 1}.png'
                : 'daidai_screenshot_$timestamp.png',
          ),
      ];
      await SharePlus.instance.share(ShareParams(files: files));
    } catch (e, st) {
      debugPrint('スクリーンショットの共有に失敗: $e\n$st');
      if (mounted) {
        _bannerTimer = showAutoDismissBanner(
          context,
          message: strings.chatScreenshotErrorMessage,
          previousTimer: _bannerTimer,
        );
      }
    }
  }

  /// 新しく届いたメッセージのうち、まだ自分が読んでいないものを既読にする。
  /// 書き込みが失敗した場合（通信不安定・画面を閉じるタイミング等）は
  /// [_markedReadIds]から外し、次回のスナップショット受信時に再試行出来る
  /// ようにする（投げっぱなしで失敗を握りつぶすと、二度と既読が付かなくなる）。
  /// 自分の投稿か。自分のAIエージェント連携の投稿（`assistantOwnerId`が自分、
  /// 2026-11-09）も、自分が送ったものとして扱う（右側の自分の吹き出し・取り消し）。
  /// 新着の帯。送信者はアイコンと呼び名、本文は語らい一覧と同じ表記。
  Widget _newMessagePeek(Message message) => Consumer(
    builder: (context, ref, _) {
      final isBot =
          message.botName != null || message.senderId.startsWith('webhook:');
      final name =
          message.botName ??
          callParticipantDisplayName(
            ref,
            userId: message.senderId,
            rhingSeed: message.senderRhingSeed ?? '',
            conversationId: widget.conversationId,
          );
      final caption = message.caption;
      final body = caption != null && caption.isNotEmpty
          ? caption
          : conversationPreviewLabel(
                  ref.watch(appStringsProvider),
                  ref.watch(vocabularyProvider),
                  message.contentType,
                  message.content,
                ) ??
                message.content;
      return NewMessagePeek(
        messageId: message.messageId,
        avatar: isBot
            ? const Icon(Icons.smart_toy_outlined, size: 24)
            : MemberAvatar(
                userId: message.senderId,
                rhingSeed: message.senderRhingSeed ?? '',
                conversationId: widget.conversationId ?? '',
              ),
        name: name,
        body: body,
        surface: (child) => _FloatingPopupSurface(child: child),
        onTap: () {
          _peekMessage.value = null;
          _scrollToLatestMessage();
        },
        onDismiss: () => _peekMessage.value = null,
      );
    },
  );

  bool _isMine(Message m) =>
      m.senderId == widget.currentUserId ||
      m.assistantOwnerId == widget.currentUserId;

  void _notifyViewed(List<Message> messages) {
    final onViewed = widget.onViewed;
    if (onViewed == null) return;
    var changed = !_viewedInitial;
    _viewedInitial = true;
    for (final m in messages) {
      if (!_isMine(m) && _viewedIds.add(m.messageId)) {
        changed = true;
      }
    }
    if (changed) {
      onViewed().catchError((Object e) => debugPrint('未読数のリセットに失敗: $e'));
    }
  }

  Future<void> _markUnreadMessages(List<Message> messages) async {
    if (!widget.readReceiptsEnabled || widget.onMarkRead == null) return;
    final toMark = messages
        .where((m) => !_isMine(m))
        .where((m) => !m.readBy.any((r) => r.userId == widget.currentUserId))
        .where((m) => _markedReadIds.add(m.messageId))
        .map((m) => m.messageId)
        .toList();
    if (toMark.isEmpty) return;
    try {
      await widget.onMarkRead!(toMark);
    } catch (_) {
      _markedReadIds.removeAll(toMark);
    }
  }

  @override
  void didUpdateWidget(covariant ChatScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _textController.customEmojis = widget.customEmojis;
    // ChatScreenは会話単位のKey（dm-$dmId/group-$groupId）でのみ区別されて
    // おり、currentUserId自体はKeyに含まれない。万一同一Widgetインスタンスが
    // 別ユーザーに使い回された場合に既読の取りこぼしが起きないよう、
    // ユーザーが変わったら重複防止セットをリセットする。
    // 同じ会話の別の寄合へ切り替えた時も、入力欄へカーソルを合わせる。
    if (oldWidget.roomId != widget.roomId ||
        oldWidget.conversationId != widget.conversationId) {
      _summaryRequest++;
      _summary = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _restoreComposerFocus(force: true);
      });
    }
    if (oldWidget.currentUserId != widget.currentUserId) {
      _markedReadIds.clear();
      _viewedIds.clear();
      _viewedInitial = false;
    }
  }

  /// 本文に残っている挿入済みメンションから、送信用の宛先を組み立てる。
  MessageMentions _buildMentions(String content) {
    final alive = mentionsStillInText(content, _selectedMentions);
    if (alive.isEmpty) return MessageMentions.none;
    return MessageMentions(
      userIds: [
        for (final c in alive)
          if (c.kind == MentionKind.user) c.id,
      ],
      roleIds: [
        for (final c in alive)
          if (c.kind == MentionKind.role) c.id,
      ],
      everyone: alive.any((c) => c.kind == MentionKind.everyone),
      labels: [for (final c in alive) c.insertText],
    );
  }

  Future<void> _send({bool silent = false}) async {
    if (widget.onSend == null || widget.disabled) return;
    final content = trimMessage(_textController.text);
    // 送信前のトレイがあれば、入力欄の文字（空ならなし）を添えた1つのメッセージとして
    // 送る（2026-11-01、以前は添付と文字を別メッセージで送っていた）。編集中は対象外。
    final sendingTray =
        _editingMessage == null && _pendingAttachments.isNotEmpty;
    if (content.isEmpty && !sendingTray) return;

    // 送信予定の日時が設定されていれば、この1回の送信を予定にする（編集中は対象外）。
    final sendAt = _editingMessage == null ? _takeScheduledAt() : null;

    if (sendingTray) {
      final replyTo = _replyingTo;
      if (replyTo != null) setSecondReply(replyTo, _replyingTo2);
      _selectedMentions.clear();
      _textController.clear();
      _clearDraftNow();
      _composerFocusNode.requestFocus();
      setState(() {
        _replyingTo = null;
        _replyingTo2 = null;
      });
      final sending = _sendPendingAttachments(
        caption: content.isEmpty ? null : content,
        replyTo: replyTo,
        sendAt: sendAt,
      );
      // 押した位置の枠が見えるよう、完了を待たずに最新へ。
      _scrollToLatestMessage();
      await sending;
      _scrollToLatestMessage();
      return;
    }

    if (_editingMessage != null) {
      final messageId = _editingMessage!.messageId;
      _textController.clear();
      _composerFocusNode.requestFocus();
      setState(() => _editingMessage = null);
      _suppressDraftSync = false;
      await widget.onEditMessage?.call(messageId, content);
      return;
    }

    final replyTo = _replyingTo;
    if (replyTo != null) setSecondReply(replyTo, _replyingTo2);
    final mentions = _buildMentions(content);
    _selectedMentions.clear();
    _textController.clear();
    // 送信済みなのでこの寄合の下書きは残さない（デバウンス待ちを挟先ず
    // 即座に消す、2026-08-13追加）。
    _clearDraftNow();
    // 送信ボタン（`InkWell`）のタップでフォーカスを奪われても、モバイルで
    // ソフトウェアキーボードが閉じないよう、送信直後にテキスト欄へ
    // フォーカスを戻す（2026-08-12、送信ボタン側のcanRequestFocus:false
    // と合わせて対処）。
    _composerFocusNode.requestFocus();
    setState(() {
      _replyingTo = null;
      _replyingTo2 = null;
    });
    await widget.onSend!(
      content,
      silent: silent,
      replyTo: replyTo,
      mentions: mentions,
      sendAt: sendAt,
    );
    _scrollToLatestMessage();
  }

  /// この寄合の自分の送信待ちの件数（＋メニューの表示用）。
  int _scheduledPendingCount() {
    final conversationId = widget.conversationId;
    final roomId = widget.roomId;
    if (conversationId == null || roomId == null) return 0;
    final items = ref
        .watch(
          scheduledMessagesProvider((
            userId: widget.currentUserId,
            conversationId: conversationId,
            roomId: roomId,
          )),
        )
        .value;
    return items?.where((e) => e.isPending).length ?? 0;
  }

  /// 設定済みの送信予定の日時を取り出して消す（次の1回だけ予定にする）。
  DateTime? _takeScheduledAt() {
    final at = _scheduledAt;
    if (at == null) return null;
    setState(() => _scheduledAt = null);
    _bannerTimer = showAutoDismissBanner(
      context,
      message: ref.read(appStringsProvider).scheduledAdded,
      previousTimer: _bannerTimer,
      kind: BannerKind.success,
    );
    return at;
  }

  /// 送信予定の日時を選び、チップとして入力欄の上に出す（次の送信が予定になる）。
  Future<void> _chooseScheduledTime() async {
    final strings = ref.read(appStringsProvider);
    final userId = widget.currentUserId;
    final conversationId = widget.conversationId;
    final roomId = widget.roomId;
    if (conversationId != null && roomId != null) {
      final items = await ref.read(
        scheduledMessagesProvider((
          userId: userId,
          conversationId: conversationId,
          roomId: roomId,
        )).future,
      );
      if (!mounted) return;
      if (items.where((e) => e.isPending).length >= kScheduledMaxPerRoom) {
        _bannerTimer = showAutoDismissBanner(
          context,
          message: strings.scheduledLimitReached(kScheduledMaxPerRoom),
          previousTimer: _bannerTimer,
        );
        return;
      }
    }
    final picked = await pickScheduledDateTime(
      context: context,
      strings: strings,
      conversationId: conversationId ?? '',
      initial: _scheduledAt,
    );
    if (picked == null || !mounted) return;
    setState(() => _scheduledAt = picked);
    _composerFocusNode.requestFocus();
  }

  /// 送信ボタンの長押しメニュー（通知なしで送信／日時を指定して送信）。
  SendOptionsMenuHandle? _sendMenu;

  Future<void> _openSendOptions(BuildContext buttonContext) async {
    final box = buttonContext.findRenderObject() as RenderBox;
    final handle = showSendOptionsMenu(
      context: context,
      strings: ref.read(appStringsProvider),
      anchorBox: box,
    );
    _sendMenu = handle;
    final choice = await handle.result;
    if (identical(_sendMenu, handle)) _sendMenu = null;
    if (!mounted) return;
    switch (choice) {
      case SendOptionChoice.silent:
        await _send(silent: true);
      case SendOptionChoice.schedule:
        await _chooseScheduledTime();
      case null:
        break;
    }
  }

  void _openScheduledList() {
    final conversationId = widget.conversationId;
    final roomId = widget.roomId;
    if (conversationId == null || roomId == null) return;
    showScheduledMessagesDialog(
      context: context,
      userId: widget.currentUserId,
      conversationId: conversationId,
      roomId: roomId,
    );
  }

  /// 自分が送信したメッセージが必ず画面に表示されるよう、送信後は一覧の
  /// 最新側（`reverse:true`のためindex 0）へジャンプする（2026-09-26追加）。
  /// 返信対象を選ぶ長押し/右クリックメニューを経由した送信では、
  /// [_endPopupGuard]がメニューを開いた時点の表示位置（返信対象が画面を
  /// 遡った古いメッセージなら、その古い位置）へ強制的に復元してしまい、
  /// その後に送信した新着メッセージが画面外のままになる不具合があった。
  /// [_scrollIntentToken]を進めることで、その復元処理がまだ実行されて
  /// いなくても無効化されるようにする（[_jumpToMessage]と同じパターン）。
  void _scrollToLatestMessage() {
    final token = ++_scrollIntentToken;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || token != _scrollIntentToken) return;
      if (!_itemScrollController.isAttached) return;
      _itemScrollController.jumpTo(index: 0);
    });
  }

  /// ＋ボタンで選んだ添付を送信する（技術仕様書5.5・5.6参照、2026-08-10追加）。
  /// 失敗時はエラー内容に応じたバナーを画面上部に3秒程度表示する
  /// （2026-08-10変更、以前はSnackBarで自動的に消えるまでの時間が
  /// 分かりにくく、連続失敗時に表示され続けているように見えていた為。
  /// `MaterialBanner`はSnackBarと違いキューイングされず常に最新の1件だけが
  /// 表示される）。自動リトライ・レジュームは行わず、再送はバナーの
  /// 「再送」アクションから同じ添付を渡してもう一度呼び直す形にする。
  Future<void> _handleAttachmentsPicked(
    List<PickedAttachment> picked, {
    String? caption,
    Message? replyTo,
    DateTime? sendAt,
  }) async {
    final onSendAttachment = widget.onSendAttachment;
    if (onSendAttachment == null || picked.isEmpty) return;
    final strings = ref.read(appStringsProvider);
    var attachments = picked;
    if (attachments.length > kMaxMultiAttachments) {
      attachments = attachments.sublist(0, kMaxMultiAttachments);
      _bannerTimer = showAutoDismissBanner(
        context,
        message: strings.chatAttachmentTooManyMessage(kMaxMultiAttachments),
        previousTimer: _bannerTimer,
      );
    }
    final onSendMulti = widget.onSendMultiAttachment;
    setState(() => _uploadProgress = 0);
    // 自分の画面にだけ、押した位置へ枠を出す。送信予定は、今は送らないので出さない。
    final uploads = _uploads;
    final upload = sendAt != null
        ? null
        : PendingUpload(
            senderId: widget.currentUserId,
            fileNames: [for (final a in attachments) a.fileName],
            caption: caption,
            afterMessageId: _cachedMessages.firstOrNull?.messageId,
            knownIds: {for (final m in _cachedMessages) m.messageId},
          );
    if (upload != null) uploads.value = [...uploads.value, upload];
    try {
      void onProgress(double progress) {
        upload?.progress = progress;
        uploads.value = [...uploads.value];
        if (mounted) setState(() => _uploadProgress = progress);
      }

      if (attachments.length > 1 && onSendMulti != null) {
        // 複数は1つのメッセージにまとめる。1件でも失敗したら何も送られない。
        await onSendMulti(
          attachments,
          onProgress: onProgress,
          caption: caption,
          replyTo: replyTo,
          sendAt: sendAt,
        );
      } else {
        for (final attachment in attachments) {
          await onSendAttachment(
            attachment,
            onProgress: onProgress,
            caption: caption,
            replyTo: replyTo,
            sendAt: sendAt,
          );
        }
      }
    } catch (e) {
      if (!mounted) return;
      final message = switch (e) {
        AttachmentTooLargeException() => strings.chatAttachmentTooLargeMessage,
        AttachmentExtensionBlockedException() =>
          strings.chatAttachmentBlockedExtensionMessage,
        _ => strings.chatAttachmentSendFailedMessage,
      };
      final canResend =
          e is! AttachmentTooLargeException &&
          e is! AttachmentExtensionBlockedException;
      _bannerTimer = showAutoDismissBanner(
        context,
        message: message,
        previousTimer: _bannerTimer,
        actions: [
          if (canResend)
            TextButton(
              onPressed: () {
                dismissAutoDismissBanner();
                _handleAttachmentsPicked(
                  attachments,
                  caption: caption,
                  replyTo: replyTo,
                  sendAt: sendAt,
                );
              },
              child: Text(strings.chatResendAction),
            )
          else
            TextButton(
              onPressed: dismissAutoDismissBanner,
              child: Text(strings.cancel),
            ),
        ],
      );
    } finally {
      uploads.value = [
        for (final u in uploads.value)
          if (u != upload) u,
      ];
      if (mounted) setState(() => _uploadProgress = null);
    }
  }

  /// ぺったん（スタンプ）選択時の送信処理。バイトデータのアップロードを
  /// 伴わないため添付ファイルより単純だが、失敗時のバナー表示・再送導線は
  /// [_handleAttachmentPicked]と同じパターンを踏襲する（2026-08-11追加）。
  Future<bool> _handleStickerPicked(
    Sticker sticker, {
    DateTime? resendAt,
    Message? resendReplyTo,
  }) async {
    final onSendSticker = widget.onSendSticker;
    if (onSendSticker == null) return false;
    // 送信予定の日時が設定されていれば、このぺったんを予定にする（再送では同じ日時を使う）。
    final sendAt = resendAt ?? _takeScheduledAt();
    // 返信先は、テキスト・添付と同じく送信前に取り出してクリアする。再送では、
    // 失敗した時の返信先（2件目は`Message`に結び付け済み）をそのまま使う。
    final Message? replyTo;
    if (resendReplyTo != null) {
      replyTo = resendReplyTo;
    } else {
      replyTo = _replyingTo;
      if (replyTo != null) setSecondReply(replyTo, _replyingTo2);
      if (replyTo != null && mounted) {
        setState(() {
          _replyingTo = null;
          _replyingTo2 = null;
        });
      }
    }
    try {
      await onSendSticker(sticker, sendAt: sendAt, replyTo: replyTo);
      unawaited(
        ref.read(recentStickersProvider.notifier).record(sticker.stickerId),
      );
      return true;
    } catch (_) {
      if (!mounted) return false;
      final strings = ref.read(appStringsProvider);
      _bannerTimer = showAutoDismissBanner(
        context,
        message: strings.chatAttachmentSendFailedMessage,
        previousTimer: _bannerTimer,
        actions: [
          TextButton(
            onPressed: () {
              dismissAutoDismissBanner();
              _handleStickerPicked(
                sticker,
                resendAt: sendAt,
                resendReplyTo: replyTo,
              );
            },
            child: Text(strings.chatResendAction),
          ),
        ],
      );
      return false;
    }
  }

  /// メッセージ入力欄右端の専用ぺったん送信アイコンのタップ処理
  /// （2026-08-11追加）。既存の「＋」ボタン内のぺったん項目とは別の近道で、
  /// 画面幅で表示形式を切り替える：コンピューターUI（`kTalksSplitBreakpoint`
  /// 以上）はアイコン付近にアンカー表示するポップアップ、モバイルUIは
  /// ボトムシート（[StickerPickerSheet]、＋ボタン側と共通）。
  Future<void> _openStickerPicker() async {
    final isWide = MediaQuery.sizeOf(context).width >= kTalksSplitBreakpoint;
    final sticker = isWide
        ? await showStickerPickerPopup(
            context,
            anchorRect: _anchorRectFromContext(
              _stickerButtonKey.currentContext!,
            ),
            conversationKey: _stickerTabKey,
            customEmojis: widget.customEmojis,
            onEmojiSelected: widget.customEmojis.isEmpty ? null : _insertEmoji,
          )
        : null;
    if (!isWide) {
      // モバイルは画面内のドック（開いたままでもスクロール・入力出来る）。
      // ぺったんボタンはトグル。
      _composerFocusNode.unfocus();
      _setStickerDockStage(
        _stickerDockStage == StickerDockStage.closed
            ? StickerDockStage.half
            : StickerDockStage.closed,
      );
      return;
    }
    if (sticker == null || !mounted) return;
    await _handleStickerPicked(sticker);
  }

  /// テキスト欄の`suffixIcon`に埋め込むぺったん送信アイコン本体。
  /// [_openStickerPicker]の項のコメント参照。劇画スタイルの入力欄
  /// （`_GekigaComposerField`）は白い吹き出しに黒文字・黒カーソルという
  /// 配色（`_GekigaComposerFieldPainter`の`fillColor: Colors.white`参照）
  /// の為、アイコンも同じ黒で明示しないとダークテーマのIconThemeから
  /// 白が継承され、白背景に白アイコンで見えなくなる（2026-08-11修正）。
  /// 通常スタイルは他画面のsuffixIcon（例:
  /// `settings_tab.dart`のアクセントカラー入力欄）と同じくTheme既定に
  /// 委ねて問題ない為、明示しない。
  Widget? _stickerComposerButton({required bool isGekiga}) {
    if (widget.onSendSticker == null || widget.disabled) return null;
    return IconButton(
      key: _stickerButtonKey,
      icon: Icon(
        Icons.emoji_emotions_outlined,
        color: isGekiga ? Colors.black : null,
      ),
      onPressed: _openStickerPicker,
    );
  }

  /// メッセージ入力欄でのEnterキー処理。設定（[SendKeyMode]）に応じて、
  /// 送信・相手に通知しない送信・改行のどれを行うかを自前で判定する。
  /// TextFieldの既定のEnter処理（ハードウェアキーボードからの生キーイベントに
  /// 対しては、プラットフォームのIME経由の改行挿入が常に走るとは限らない）に
  /// 依存すると環境によって改行が入らないことがあった為、改行も自前で挿入する。
  ///
  /// Android/iOS（モバイル）はソフトウェアキーボードにShiftキーが無く
  /// Shift+Enterによる改行が出来ない上、機種・IMEによっては改行キーを
  /// 押しただけで生のEnterキーイベントが飛んでくることがあり、送信キー設定に
  /// 応じた判定をそのまま適用すると誤って送信されてしまう（実機で報告された
  /// 不具合）。その為、モバイルでは[SendKeyMode]の設定に関わらずEnterは
  /// 常に改行のみとし、送信は送信ボタンのタップに固定する。
  ///
  /// キー割り当て（Windows/Linux/macOS等、物理キーボード前提の環境のみ）:
  /// - Enterで送信モード: Enter=送信 / Shift+Enter=改行 / Ctrl+Enter=通知せず送信
  /// - Ctrl+Enterで送信モード: Enter=改行 / Ctrl+Enter=送信 / Ctrl+Shift+Enter=通知せず送信
  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final isMobile =
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    // 変換中のキー（確定のEnterなど）は、IMEに任せる。送信もメンションの選択もしない
    // （2026-12-07）。モバイルは、常に変換中を示すキーボードが有るので、判定を掛けない。
    if (!isMobile && isImeComposing(_textController.value)) {
      return KeyEventResult.skipRemainingHandlers;
    }
    if (_mentionQuery != null && _mentionMatches.isNotEmpty) {
      final result = _handleMentionKey(event);
      if (result == KeyEventResult.handled) return result;
    }
    if (event.logicalKey != LogicalKeyboardKey.enter &&
        event.logicalKey != LogicalKeyboardKey.numpadEnter) {
      return KeyEventResult.ignored;
    }

    if (isMobile) {
      _insertNewline();
      return KeyEventResult.handled;
    }

    // Alt+Enter: 日時を選んで送信予約（送信ボタンの長押しメニューと同じ、2026-11-14）。
    if (HardwareKeyboard.instance.isAltPressed) {
      if (widget.scheduledSendEnabled) _scheduleSendByKeyboard();
      return KeyEventResult.handled;
    }

    final mode = ref.read(sendKeyModeProvider);
    final shiftPressed = HardwareKeyboard.instance.isShiftPressed;
    final ctrlPressed =
        HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isMetaPressed;

    if (mode == SendKeyMode.enterToSend) {
      if (ctrlPressed) {
        _send(silent: true);
      } else if (shiftPressed) {
        _insertNewline();
      } else {
        _send();
      }
    } else {
      if (ctrlPressed && shiftPressed) {
        _send(silent: true);
      } else if (ctrlPressed) {
        _send();
      } else {
        _insertNewline();
      }
    }
    return KeyEventResult.handled;
  }

  /// キーボード（Alt+Enter）での送信予約。送信予定の日時が未設定なら選び、決まったら送る。
  Future<void> _scheduleSendByKeyboard() async {
    if (trimMessage(_textController.text).isEmpty &&
        _pendingAttachments.isEmpty &&
        _scheduledAt == null) {
      return;
    }
    if (_scheduledAt == null) {
      await _chooseScheduledTime();
      if (_scheduledAt == null || !mounted) return;
    }
    await _send();
  }

  void _insertNewline() {
    final selection = _textController.selection;
    final text = _textController.text;
    final start = selection.start < 0 ? text.length : selection.start;
    final end = selection.end < 0 ? text.length : selection.end;
    final newText = text.replaceRange(start, end, '\n');
    _textController.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: start + 1),
    );
  }

  /// このチャット画面で表示する通知バナー（添付・ぺったん送信失敗、
  /// スクリーンショットのキャプチャ・共有失敗等）を3秒後に自動的に
  /// 閉じる為のタイマー（2026-08-10導入、2026-08-12に用途を拡張し
  /// 共通の[showAutoDismissBanner]ヘルパーを使う形にリファクタ）。
  Timer? _bannerTimer;

  /// 画像・動画添付の送信中の進捗（0.0〜1.0）。非送信中は`null`
  /// （2026-09-04追加、送信中に何も変化が無く「固まっている」ように見える
  /// 体感の悪さを改善する為）。
  double? _uploadProgress;

  /// アップロード中の添付。画面を作り直しても残るよう、画面の外に持つ。
  late final ValueNotifier<List<PendingUpload>> _uploads = pendingUploadsFor(
    widget.key == null ? null : '${widget.currentUserId}/${widget.key}',
  );

  void _onUploadsChanged() {
    if (mounted) setState(() {});
  }

  /// 送信前のトレイに載せている画像・動画（2026-10-31）。送信ボタンでまとめて送る。
  final List<PickedAttachment> _pendingAttachments = [];

  late final AppLifecycleListener _lifecycleListener;

  /// 直前に、この画面が見えていた（ホームの別タブに隠れていなかった）か。
  bool _wasPaneVisible = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 設定など別のタブから語らいタブへ戻った時に、入力欄へカーソルを戻す（2026-11-01）。
    final visible = PaneVisibility.of(context) && TickerMode.of(context);
    if (visible && !_wasPaneVisible) {
      // 見えるようになった時は、語らい・寄合を開いた時と同じ扱い（force）にする。裏に残っていた
      // 前の会話の入力欄が、フォーカスを持ったままだと、別の入力欄の扱いで弾かれ、カーソルが
      // 合う時と合わない時が出た（2026-12-07、ユーザー報告）。
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _restoreComposerFocus(force: true);
      });
    }
    _wasPaneVisible = visible;
  }

  /// 入力欄にカーソルを戻す（コンピューター・タブレットなど物理キーボード環境のみ。
  /// モバイルはソフトウェアキーボードが勝手に開くため行わない）。別の入力欄（検索欄・
  /// ダイアログの入力など）に既にフォーカスがある時、別の画面（ダイアログ・拡大ビューア）が
  /// 上に出ている時、画面が隠れている時、選択モード中は奪わない。
  void _restoreComposerFocus({bool force = false}) {
    final platform = defaultTargetPlatform;
    if (platform == TargetPlatform.android || platform == TargetPlatform.iOS) {
      return;
    }
    if (!mounted ||
        widget.disabled ||
        widget.onSend == null ||
        _selecting ||
        _screenshotSelecting) {
      return;
    }
    if (!PaneVisibility.of(context) || !TickerMode.of(context)) return;
    final route = ModalRoute.of(context);
    // ダイアログ・拡大ビューア等が開いている間は奪わない。`route.isCurrent`では判定
    // 出来ない（ホームの上には常に透明ルート`/_b/*`が積まれていて常にfalseになり、
    // 入力欄へ一度もカーソルが合わなかった、2026-11-01修正）ため、透明ルートを
    // 数えない`hasOpenOverlay`を使う。
    if (ref.read(backStackControllerProvider).hasOpenOverlay) return;
    final primary = FocusManager.instance.primaryFocus;
    // [force]（語らい・寄合を開いた時）は、検索欄など同じ画面の別の入力欄からも
    // 入力欄へ移す。ダイアログなど別の画面（ルート）のフォーカスは奪わない。
    if (primary != null && primary != _composerFocusNode) {
      final primaryContext = primary.context;
      if (primaryContext != null) {
        if (ModalRoute.of(primaryContext) != route) return;
        if (!force &&
            primaryContext.findAncestorWidgetOfExactType<EditableText>() !=
                null) {
          return;
        }
      }
    }
    _composerFocusNode.requestFocus();
  }

  void Function()? _cancelPasteFiles;

  /// 入力欄に、ファイルを貼り付けた時（Webの`paste`イベント）。入力欄にカーソルが有る時だけ、
  /// ＋ボタンで選んだ時と同じく、送信前のトレイへ入れる。
  void _onFilesPasted(List<PastedFile> files) {
    if (!mounted ||
        !_composerFocusNode.hasFocus ||
        widget.disabled ||
        widget.onSendAttachment == null ||
        _editingMessage != null) {
      return;
    }
    _onAttachmentsChosen([
      for (final f in files)
        PickedAttachment(
          bytes: f.bytes,
          fileName: f.name,
          contentType: classifyAttachmentKind(
            fileName: f.name,
            bytes: f.bytes,
            mimeType: f.mimeType,
          ),
        ),
    ]);
  }

  // --- 下書きのファイルの同期（2026-11-27） ---

  /// 同期済みのファイルの、保存先などの情報（`PickedAttachment.syncId`→情報）。
  final Map<String, DraftFile> _draftFileMeta = {};

  /// 他の端末から取得中のファイルのid（二重に取得しない）。
  final Set<String> _downloadingDraftIds = {};

  /// 一覧の書き込み中の数。書き込み中は、他の端末の一覧を反映しない（自分の追加を消さない）。
  int _publishingDraftFiles = 0;

  /// 最後に届いた、他の端末も含む、サーバー上の一覧。
  List<DraftFile> _latestRemoteDraftFiles = const [];

  bool get _fileSyncActive =>
      _draftSyncActive && widget.onSendAttachment != null;

  /// 下書きのファイルの新しいid。`1 << 32`は、Webでは0になり、`nextInt`が例外になる
  /// （2026-11-27）。Webでも通る範囲（2の30乗未満）で、2回引く。
  String _newDraftFileId() {
    final r = math.Random.secure();
    return '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
        '${r.nextInt(1 << 30).toRadixString(36)}'
        '${r.nextInt(1 << 30).toRadixString(36)}';
  }

  /// [added]のうち、上限以下のものをサーバーへ一時保存し、一覧へ載せる。
  Future<void> _uploadDraftFiles(List<PickedAttachment> added) async {
    if (!_fileSyncActive) return;
    final repo = ref.read(draftFileRepositoryProvider);
    final userId = widget.currentUserId;
    final conversationId = widget.conversationId!;
    final roomId = widget.roomId!;
    var changed = false;
    for (final a in added) {
      if (a.syncId != null || a.bytes.length > kMaxDraftFileSyncBytes) continue;
      final id = _newDraftFileId();
      try {
        final path = await repo.upload(
          userId: userId,
          conversationId: conversationId,
          roomId: roomId,
          fileId: id,
          bytes: a.bytes,
          contentType: _draftMimeType(a),
        );
        final index = _pendingAttachments.indexWhere((p) => identical(p, a));
        // 上げている間に、外された・画面が閉じられた時は、保存したファイルを消す。
        if (!mounted || index < 0) {
          await repo.delete(path);
          continue;
        }
        _draftFileMeta[id] = DraftFile(
          id: id,
          name: a.fileName,
          contentType: a.contentType,
          path: path,
          size: a.bytes.length,
        );
        setState(() => _pendingAttachments[index] = a.withSyncId(id));
        changed = true;
      } catch (e) {
        // 同期できなかったファイルは、この端末の入力欄にだけ残る。
        debugPrint('[DRAFT-FILE] upload failed: $e');
      }
    }
    if (changed && mounted) await _publishDraftFiles();
  }

  String _draftMimeType(PickedAttachment a) => switch (a.contentType) {
    'image' => 'image/webp',
    'video' => 'video/mp4',
    _ => 'application/octet-stream',
  };

  /// 今の入力欄の、同期済みのファイルの一覧を、サーバーへ書く。
  Future<void> _publishDraftFiles() async {
    if (!_fileSyncActive) return;
    final files = [
      for (final a in _pendingAttachments)
        if (a.syncId != null && _draftFileMeta[a.syncId] != null)
          _draftFileMeta[a.syncId]!,
    ];
    _publishingDraftFiles++;
    try {
      await ref
          .read(conversationPrefsRepositoryProvider)
          .setDraftFiles(
            userId: widget.currentUserId,
            conversationId: widget.conversationId!,
            roomId: widget.roomId!,
            files: files,
          )
          .timeout(const Duration(seconds: 5));
    } catch (e) {
      // 通信できない間は、次の機会に任せる。
      debugPrint('[DRAFT-FILE] publish failed: $e');
    } finally {
      _publishingDraftFiles--;
    }
    if (mounted && _publishingDraftFiles == 0) {
      _applyRemoteDraftFiles(_latestRemoteDraftFiles);
    }
  }

  /// 外した・送った[attachments]のうち、同期済みのものを、一覧とサーバーから消す。
  Future<void> _releaseDraftFiles(List<PickedAttachment> attachments) async {
    final released = <DraftFile>[];
    for (final a in attachments) {
      final id = a.syncId;
      if (id == null) continue;
      final meta = _draftFileMeta.remove(id);
      if (meta != null) released.add(meta);
    }
    if (released.isEmpty) return;
    if (_fileSyncActive) await _publishDraftFiles();
    final repo = ref.read(draftFileRepositoryProvider);
    for (final f in released) {
      await repo.delete(f.path);
    }
  }

  /// 他の端末の一覧を、入力欄のトレイへ反映する。トレイに無いものは取得して足し、一覧から
  /// 外れた（他の端末で送った・外した）同期済みのものは、トレイから外す。
  void _applyRemoteDraftFiles(List<DraftFile> remote) {
    _latestRemoteDraftFiles = remote;
    if (!mounted || !_fileSyncActive || _publishingDraftFiles > 0) return;
    final remoteIds = {for (final f in remote) f.id};
    final gone = _pendingAttachments
        .where((a) => a.syncId != null && !remoteIds.contains(a.syncId))
        .toList();
    if (gone.isNotEmpty) {
      for (final a in gone) {
        _draftFileMeta.remove(a.syncId);
      }
      setState(() => _pendingAttachments.removeWhere(gone.contains));
    }
    for (final f in remote) {
      final have = _pendingAttachments.any((a) => a.syncId == f.id);
      if (have || !_downloadingDraftIds.add(f.id)) continue;
      unawaited(_downloadDraftFile(f));
    }
  }

  Future<void> _downloadDraftFile(DraftFile f) async {
    try {
      final bytes = await ref
          .read(draftFileRepositoryProvider)
          .download(f.path, kMaxDraftFileSyncBytes);
      if (bytes == null || !mounted) return;
      // 取得している間に、一覧から外れた・トレイが一杯になった時は、足さない。
      if (!_latestRemoteDraftFiles.any((r) => r.id == f.id)) return;
      if (_pendingAttachments.length >= kMaxMultiAttachments) return;
      if (_pendingAttachments.any((a) => a.syncId == f.id)) return;
      _draftFileMeta[f.id] = f;
      setState(
        () => _pendingAttachments.add(
          PickedAttachment(
            bytes: bytes,
            fileName: f.name,
            contentType: f.contentType,
            syncId: f.id,
          ),
        ),
      );
    } finally {
      _downloadingDraftIds.remove(f.id);
    }
  }

  /// ＋ボタンで選んだ添付の受け口。画像・動画・ファイルはどれも送信前のトレイへ入れ、
  /// 文字（あれば）と一緒に1つのメッセージとして送る（ファイルも複数まとめて送れる、2026-11-10。
  /// 以前は、ファイルだけ選んだ直後に1件ずつ送っていた）。
  void _onAttachmentsChosen(List<PickedAttachment> picked) {
    if (picked.isEmpty) return;
    // 画像の送信品質は、設定の既定値（極みだけ。無料は標準）を付ける。送る前に、トレイで変えられる。
    final defaultQuality = effectiveImageSendQuality(
      ref.read(imageSendQualityProvider),
      isKiwami: ref.read(isKiwamiProvider(widget.currentUserId)),
    );
    final staged = [
      for (final a in picked)
        a.contentType == 'image' ? a.withQuality(defaultQuality) : a,
    ];
    final room = kMaxMultiAttachments - _pendingAttachments.length;
    final added = staged.take(room).toList();
    setState(() => _pendingAttachments.addAll(added));
    // 他の端末の入力欄へ同期する（上限を超えるものは、この端末だけに残す）。
    unawaited(_uploadDraftFiles(added));
    _refocusComposerForTray();
    if (staged.length > room) {
      _bannerTimer = showAutoDismissBanner(
        context,
        message: ref
            .read(appStringsProvider)
            .chatPendingTrayLimitMessage(kMaxMultiAttachments),
        previousTimer: _bannerTimer,
      );
    }
  }

  /// トレイの内容を送る。トレイは先に空にし、失敗時の再送は既存のバナー
  /// （[_handleAttachmentsPicked]）が保持する添付で行う。
  Future<void> _sendPendingAttachments({
    String? caption,
    Message? replyTo,
    DateTime? sendAt,
  }) async {
    if (_pendingAttachments.isEmpty) return;
    final toSend = List<PickedAttachment>.of(_pendingAttachments);
    setState(_pendingAttachments.clear);
    // 送ったので、他の端末の入力欄からも、サーバーの一時保存からも消す。
    unawaited(_releaseDraftFiles(toSend));
    await _handleAttachmentsPicked(
      toSend,
      caption: caption,
      replyTo: replyTo,
      sendAt: sendAt,
    );
  }

  /// トレイに画像・動画を足した後・外した後・拡大を閉じた後に、入力欄へフォーカスを戻す
  /// （2026-11-01）。＋メニューやOSのファイル選択を経由するとフォーカスが外れ、Enterで
  /// 送れなくなる為。モバイルはソフトウェアキーボードが勝手に開くので行わない
  /// （モバイルはEnterが改行で、送信ボタンで送る）。
  void _refocusComposerForTray() {
    final platform = defaultTargetPlatform;
    if (platform == TargetPlatform.android || platform == TargetPlatform.iOS) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _pendingAttachments.isNotEmpty) {
        _composerFocusNode.requestFocus();
      }
    });
  }

  /// 入力欄の上のトレイ。劇画は入力欄と同じ手描き風の白い箱で包む。
  Widget _pendingTray(
    Strings strings, {
    required bool isGekiga,
    required bool isGlass,
  }) {
    final tray = PendingAttachmentTray(
      attachments: _pendingAttachments,
      strings: strings,
      enabled: _uploadProgress == null,
      isGekiga: isGekiga,
      isGlass: isGlass,
      onRemove: (index) {
        final removed = _pendingAttachments[index];
        setState(() => _pendingAttachments.removeAt(index));
        unawaited(_releaseDraftFiles([removed]));
        _refocusComposerForTray();
      },
      onRemoveMany: (items) {
        setState(() {
          _pendingAttachments.removeWhere(
            (a) => items.any((r) => identical(r, a)),
          );
        });
        unawaited(_releaseDraftFiles(items));
        _refocusComposerForTray();
      },
      onViewerClosed: _refocusComposerForTray,
    );
    if (!isGekiga) return tray;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      child: _GekigaComposerField(child: tray),
    );
  }

  @override
  void dispose() {
    _cancelPasteFiles?.call();
    _uploads.removeListener(_onUploadsChanged);
    ComposerDraftTracker.set(this, false);
    _composerAnimationTimer?.cancel();
    _lifecycleListener.dispose();
    _draftSaveTimer?.cancel();
    _draftSub?.close();
    _pendingJumpSub?.close();
    _suggestionDebounceTimer?.cancel();
    _stickerRolesSub?.cancel();
    _ownedStickerPacksSub?.cancel();
    _textController.removeListener(_onComposerTextChanged);
    ImeSpanSync.deactivate(_textController);
    _textController.dispose();
    _composerFocusNode.removeListener(_onComposerFocusChanged);
    _composerFocusNode.dispose();
    _partialCopyController.dispose();
    _itemPositionsListener.itemPositions.removeListener(
      _maybeLoadOlderMessages,
    );
    _itemPositionsListener.itemPositions.removeListener(
      _cacheLatestItemPosition,
    );
    _showJumpToLatest.dispose();
    _peekMessage.dispose();
    _bannerTimer?.cancel();
    // カレンダー・ノート・アルバム・通話UI等への切り替えで、呼び出し元
    // （`DmChatPane`/`GroupChatPane`）がこの`ChatScreen`を作り直す直前に
    // 呼ばれる。現在の表示位置（画面下端＝最新側に最も近いアイテム）を
    // 伝え、再構築時に`initialScrollPosition`として渡し戻してもらうことで、
    // 最新メッセージへ強制的にジャンプしてしまう不具合を防ぐ
    // （2026-09-15追加）。
    widget.onDisposeScrollAnchor?.call(_currentScrollAnchor());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final timeFormat = ref.watch(messageTimeFormatProvider);
    final locale = ref.watch(appLocaleProvider);
    final layoutStyle = ref.watch(chatLayoutStyleProvider);
    final strings = ref.watch(appStringsProvider);
    // ぺったん送信を使わない呼び出し元（テストの素朴なChatScreen構築を含む）に
    // 新規プロバイダの購読を強制しないよう、実際に必要な場合のみwatchする。
    final vocabulary = widget.onSendSticker == null
        ? null
        : ref.watch(vocabularyProvider);
    final uiStyle = ref.watch(appUiStyleProvider);
    final isGekiga = uiStyle == AppUiStyle.gekiga;
    final isGlass = uiStyle == AppUiStyle.glass;
    // 端末にカメラが1台も無いと判定出来た場合、ビデオ通話の発信自体を
    // 出さない（2026-08-19追加、通話UIの簡略化に伴う。判定は起動後1回のみ
    // 実行してキャッシュされる。cameraAvailabilityProviderのdocコメント
    // 参照）。
    final cameraAvailability =
        ref.watch(cameraAvailabilityProvider).value ??
        CameraAvailability.unknown;
    final floatingShadow =
        Theme.of(context).extension<AppThemeExtras>()?.floatingShadow ??
        AppThemeExtras.none;
    // 入力欄オーバーレイの高さは行数や返信/編集バーの有無で変わる為、
    // 毎フレーム後に実測してメッセージ一覧の下部余白へ反映する
    // （_measureComposerAreaのコメント参照）。
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureComposerArea());

    // 広い画面で、機能ボタンと同じ行に出す人数・アイコン。出さない時はnull。人数の無い
    // 語らいにも空の行を置き、直前のアイコンが転がって消えるようにする（2026-12-08）。
    final nameLineData = widget.nameLine;
    final wideNameLineData =
        (MediaQuery.sizeOf(context).width >= 600 &&
            !_selecting &&
            !_screenshotSelecting)
        ? (nameLineData != null && nameLineData.memberIds.isNotEmpty
              ? nameLineData
              : ChatNameLineData(
                  memberIds: const [],
                  conversationId: widget.conversationId ?? '',
                  showCount: false,
                  ownerFirst: false,
                ))
        : null;

    AppBar buildToolbar() {
      return AppBar(
        systemOverlayStyle: systemOverlayStyleOf(context),
        foregroundColor: isGekiga ? Colors.white : null,
        // 上部バーの背景を消し、アイコンだけが浮いているように見せる
        // （2026-08-30追加、ガラスUIは元々`wrapToolbar`でGlassAppBarに
        // 差し替わるためここのbackgroundColorは参照されず無関係）。
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        // 版画のテーマは、全ての上部バーの下端に太線を引くが、メッセージ画面は背景を透明にして
        // アイコンだけを浮かせているので、線は引かない（ユーザー指示、2026-12-02）。
        shape: const Border(),
        automaticallyImplyLeading: false,
        leading: _selecting
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: _exitSelectionMode,
              )
            : _screenshotSelecting
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: _exitScreenshotSelection,
              )
            : null,
        // 寄合名（widget.title）は、広い画面ではRoomListPaneのタブ、狭い
        // 画面ではRoomTabBarに既に表示されており冗長なため、全スタイルで
        // 非表示にする（2026-08-04劇画スタイルのみ非表示化、2026-08-30に
        // フラット・ガラスも同様に非表示化。選択モード中の「n件選択中」
        // 表示は別物なので維持する）。
        title: _selecting
            ? Text(strings.chatSelectionModeTitle(_selectedMessageIds.length))
            : _screenshotSelecting
            ? Text(
                (_rangeForSummary
                    ? strings.chatSummarySelectionModeTitle
                    : strings.chatScreenshotSelectionModeTitle)(
                  _screenshotEffectiveIds(_cachedMessages).length,
                ),
              )
            : wideNameLineData != null
            ? Align(
                alignment: Alignment.centerLeft,
                child: ChatNameLine(
                  data: wideNameLineData,
                  color: isGekiga
                      ? Colors.white
                      : Theme.of(context).colorScheme.onSurface,
                  showName: false,
                ),
              )
            : null,
        centerTitle: false,
        titleSpacing: 16,
        actions: _selecting
            ? [
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: _selectedMessageIds.isEmpty
                      ? null
                      : _confirmDeleteSelected,
                ),
              ]
            : _screenshotSelecting
            ? [
                IconButton(
                  tooltip: '',
                  icon: Icon(
                    _rangeForSummary
                        ? Icons.summarize_outlined
                        : Icons.camera_alt_outlined,
                  ),
                  onPressed: _screenshotSelectedIds.isEmpty
                      ? null
                      : _rangeForSummary
                      ? _confirmSummarySelected
                      : _confirmScreenshotSelected,
                ),
              ]
            : [
                // 幅が足りない時（3分割のメッセージ画面・スマホ縦持ち等、8個×48dp
                // =384dpに満たない）は、列全体を縮小して全ボタンを収める
                // （2026-10-07、以前はRowがあふれて右端のハンバーガーメニューが
                // 見えなかった）。`Flexible`で有限幅を与えないと`FittedBox`が
                // 縮小出来ない（AppBarのactionsはRowの非flex子として幅無制限で
                // 渡される為）。
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // 通話・動画通話・ピン留めの3アイコンは、`chat_panes.dart`の
                        // アルバム・カレンダー・投票・ハンバーガーメニュー各ボタンと
                        // 同じ「`IconButton`が汎用のタップ領域を持ち、中身の
                        // アイコンだけをスタイル別に差し替える」構成に統一している
                        // （2026-09-06修正、以前は`GekigaIconButton`/`GlassIconButton`
                        // という別系統のタップ済みウィジェットを使っており、
                        // フラットの`IconButton`(48×48)に対しガラス(32×32)・
                        // 劇画(36×36)だけ実サイズが異なりアイコン間隔がばらついて
                        // 見えていた。バッジサイズを32に揃えたことで
                        // `IconButton`既定のpadding込みでどのスタイルも48×48に
                        // 収束する）。
                        if (widget.onCallPressed case final onCall?)
                          TutorialTarget(
                            id: TutorialTargetIds.chatCallButton,
                            child: GestureDetector(
                              onLongPress: widget.onUrgentCallPressed,
                              child: IconButton(
                                key: _callButtonKey,
                                tooltip: '',
                                icon: _withCallCountBadge(switch (uiStyle) {
                                  AppUiStyle.gekiga => const GekigaIconBadge(
                                    icon: Icons.call_outlined,
                                    size: 32,
                                    seed: gekigaToolbarIconSeed,
                                  ),
                                  AppUiStyle.glass => const GlassIconBadge(
                                    icon: Icons.call_outlined,
                                    size: 32,
                                    opaque: true,
                                  ),
                                  AppUiStyle.block ||
                                  AppUiStyle.chalk => const BlockIconBadge(
                                    icon: Icons.call_outlined,
                                  ),
                                  AppUiStyle.flat ||
                                  AppUiStyle.slant => const FlatIconBadge(
                                    icon: Icons.call_outlined,
                                  ),
                                  AppUiStyle.kinari => const KinariIconBadge(
                                    icon: Icons.call_outlined,
                                  ),
                                }),
                                onPressed: onCall,
                              ),
                            ),
                          ),
                        if (widget.onVideoCallPressed case final onVideoCall?)
                          if (cameraAvailability !=
                              CameraAvailability.unavailable)
                            TutorialTarget(
                              id: TutorialTargetIds.chatVideoButton,
                              child: GestureDetector(
                                onLongPress: widget.onUrgentVideoCallPressed,
                                child: IconButton(
                                  key: _videoCallButtonKey,
                                  tooltip: '',
                                  icon: switch (uiStyle) {
                                    AppUiStyle.gekiga => const GekigaIconBadge(
                                      icon: Icons.videocam_outlined,
                                      size: 32,
                                      seed: gekigaToolbarIconSeed,
                                    ),
                                    AppUiStyle.glass => const GlassIconBadge(
                                      icon: Icons.videocam_outlined,
                                      size: 32,
                                      opaque: true,
                                    ),
                                    AppUiStyle.block ||
                                    AppUiStyle.chalk => const BlockIconBadge(
                                      icon: Icons.videocam_outlined,
                                    ),
                                    AppUiStyle.flat ||
                                    AppUiStyle.slant => const FlatIconBadge(
                                      icon: Icons.videocam_outlined,
                                    ),
                                    AppUiStyle.kinari => const KinariIconBadge(
                                      icon: Icons.videocam_outlined,
                                    ),
                                  },
                                  onPressed: onVideoCall,
                                ),
                              ),
                            ),
                        if (widget.onFetchMessage != null)
                          IconButton(
                            key: _pinButtonKey,
                            tooltip: '',
                            icon: switch (uiStyle) {
                              AppUiStyle.gekiga => const GekigaIconBadge(
                                icon: Icons.push_pin_outlined,
                                size: 32,
                                seed: gekigaToolbarIconSeed,
                              ),
                              AppUiStyle.glass => const GlassIconBadge(
                                icon: Icons.push_pin_outlined,
                                size: 32,
                                opaque: true,
                              ),
                              AppUiStyle.block ||
                              AppUiStyle.chalk => const BlockIconBadge(
                                icon: Icons.push_pin_outlined,
                              ),
                              AppUiStyle.flat ||
                              AppUiStyle.slant => const FlatIconBadge(
                                icon: Icons.push_pin_outlined,
                              ),
                              AppUiStyle.kinari => const KinariIconBadge(
                                icon: Icons.push_pin_outlined,
                              ),
                            },
                            onPressed: _openPinnedMessagesPopup,
                          ),
                        ...?widget.extraActions,
                      ],
                    ),
                  ),
                ),
              ],
      );
    }

    // 狭い画面の寄合タブ帯（`RoomTabBar`）は、`ChatScreen`のkeyがroomId込み
    // で部屋切替のたびに作り直されるのを避ける為、`ChatScreen`の外
    // （呼び出し元の`chat_panes.dart`）で組み立てるようになった（2026-09-14
    // 変更、以前は`ChatScreen.roomTabBar`パラメータでここに渡しAppBarの
    // 一部として組み込んでいた。詳細は`chat_panes.dart`参照）。そのため
    // ここのAppBarは常に単一の通常のツールバーのままでよい。
    // ガラススタイルでは、AppBarをそのまま使わずtitle/leading/actionsを
    // GlassAppBar（ぼかし付き）へ差し替える。中身を組み立てるロジック
    // （選択モード・劇画分岐等）は`buildToolbar`にまとめたまま、その結果の
    // AppBarから必要なフィールドだけ読み替える（ロジックの二重管理を避ける）。
    PreferredSizeWidget wrapToolbar(AppBar bar) {
      if (!isGlass) return bar;
      return GlassAppBar(
        systemOverlayStyle: bar.systemOverlayStyle,
        title: bar.title,
        leading: bar.leading,
        actions: bar.actions,
        automaticallyImplyLeading: bar.automaticallyImplyLeading,
        // メッセージ画面の上部の横線は、全てのデザインで引かない（2026-12-06、ユーザー指示）。
        showBottomEdge: false,
      );
    }

    // 狭い画面の、機能ボタンの上の名前の行。バーの上に積み、全体の高さに含める為、一覧の上端の
    // 余白（`appBar.preferredSize`から計算）は、そのまま追従する。
    PreferredSizeWidget withNameLine(PreferredSizeWidget? bar) {
      final data = widget.nameLine;
      final barHeight = bar?.preferredSize.height ?? 0;
      // 人数・アイコンの無い行（一対）は、名前を出さない広い画面では、行ごと出さない。
      final narrow = MediaQuery.sizeOf(context).width < 600;
      // 広い画面（コンピューターの横画面）は、設定に関わらず、人数とアイコンを常に出す。
      // 機能ボタンのあるバーでは、同じ行（バーの左）に置く。バーが無い時だけ、上に積む。
      final wide = !narrow;
      if (wide && bar != null) return bar;
      if (data == null ||
          (narrow && !ref.watch(chatNameLineEnabledProvider)) ||
          _selecting ||
          _screenshotSelecting ||
          (data.memberIds.isEmpty && !narrow)) {
        return bar ??
            const PreferredSize(
              preferredSize: Size.zero,
              child: SizedBox.shrink(),
            );
      }
      // 名前の行の高さ。札・アイコンの28に、上下に4ずつの同じ余白を付ける。
      const nameHeight = 36.0;
      final topPadding = MediaQuery.paddingOf(context).top;
      final color = isGekiga
          ? Colors.white
          : Theme.of(context).colorScheme.onSurface;
      return PreferredSize(
        preferredSize: Size.fromHeight(barHeight + nameHeight),
        child: Column(
          children: [
            SizedBox(
              height: topPadding + nameHeight,
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, topPadding + 4, 16, 4),
                child: ChatNameLine(
                  data: data,
                  color: color,
                  // 広い画面は、寄合一覧のタブが名前を示すので、人数とアイコンだけを出す。
                  showName: MediaQuery.sizeOf(context).width < 600,
                ),
              ),
            ),
            if (bar != null)
              MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: SizedBox(height: barHeight, child: bar),
              ),
          ],
        ),
      );
    }

    // 上部バーを出さない埋め込みは、高さ0にして、一覧を見出しの直下から始める（選択中を除く）。
    final toolbarHidden = _toolbarHidden;
    final PreferredSizeWidget appBar = withNameLine(
      toolbarHidden ? null : wrapToolbar(buildToolbar()),
    );

    // 上部バーの下端の高さ。`Scaffold`の外の`context`で1回だけ計算する（2026-12-07）。
    // `extendBodyBehindAppBar`の本体の中の`MediaQuery`は、上の余白が既に上部バー全体の
    // 高さになるので、そこへバーの高さを足すと二重になる。
    final topBarHeight =
        appBar.preferredSize.height + MediaQuery.paddingOf(context).top;
    _topBarHeight = topBarHeight;

    final scaffold = Scaffold(
      // フラット・劇画UIも含め全スタイルでAppBarの裏までメッセージ一覧を
      // 伸ばす（2026-08-30変更、以前はガラスUIのみ。上部バーの背景透過と
      // セットで、アイコンの奥をメッセージがスクロールして通っていくように
      // 見せる）。
      extendBodyBehindAppBar: true,
      // モバイルでは、キーボードでbodyを縮めず、`KeyboardStableBody`が画面全体を
      // 平行移動する（縮めると一覧のビューポートと入力欄の高さが変わり、
      // キーボードの開閉でメッセージが跳ねる、2026-11-12）。
      resizeToAvoidBottomInset: !KeyboardStableBody.enabledOnPlatform,
      appBar: appBar,
      body: TweenAnimationBuilder<double>(
        // ぺったんドックの高さ（下の安全領域を含む）。段の切り替えは滑らかに、
        // ドラッグ中は指に追従させる。本体は縮めず、この高さの分だけ平行移動する
        // （一覧のビューポートと入力欄の高さが変わらない為、メッセージが跳ねない）。
        tween: Tween<double>(
          end:
              _dockDragHeight ??
              (_stickerDockStage == StickerDockStage.closed
                  ? 0
                  : _dockStageHeight(
                          _stickerDockStage,
                          MediaQuery.sizeOf(context).height,
                        ) +
                        MediaQuery.viewPaddingOf(context).bottom),
        ),
        duration: _dockDragHeight == null
            ? const Duration(milliseconds: 180)
            : Duration.zero,
        curve: Curves.easeOut,
        builder: (context, dockHeight, bodyChild) {
          final safeBottom = MediaQuery.viewPaddingOf(context).bottom;
          return Stack(
            fit: StackFit.expand,
            children: [
              KeyboardStableBody(
                // バーの裏にもメッセージを薄く通すので、切り取らない（2026-12-25）。バナーや
                // 上部バーの無い埋め込みは、一覧の始まりが違うので、今までどおり切る。
                topClip: widget.banner != null || toolbarHidden
                    ? topBarHeight
                    : 0,
                // 入力欄の下の余白12のうち8を、ドックが開いている間だけ詰める（2026-12-10）。入力欄と
                // ドックの間を、12から4へ狭める。開閉の途中は、ドックの高さに合わせて滑らかに変える。
                extraShift: math.max(
                  dockHeight -
                      safeBottom -
                      8 * (dockHeight / 48).clamp(0.0, 1.0),
                  0,
                ),
                child: bodyChild!,
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: dockHeight,
                // ドックの上の右スワイプは、画面を戻さない。横ドラッグを子側で受けて、祖先の右スワイプ
                // 戻る（入力欄と同じ作り）に渡さない（2026-12-10）。
                child: GestureDetector(
                  onHorizontalDragUpdate: (_) {},
                  child: StickerPickerDock(
                    key: const ValueKey('stickerDock'),
                    stage: _stickerDockStage,
                    height: dockHeight,
                    bottomInset: safeBottom,
                    initialPackId: _stickerDockPackId,
                    conversationKey: _stickerTabKey,
                    customEmojis: widget.customEmojis,
                    onEmojiSelected: widget.customEmojis.isEmpty
                        ? null
                        : _insertEmoji,
                    onStageChanged: _setStickerDockStage,
                    onDragUpdate: _onDockDragUpdate,
                    onDragEnd: _onDockDragEnd,
                    // 送信後も開いたまま（続けて送れる）。
                    onStickerSelected: _handleStickerPicked,
                  ),
                ),
              ),
            ],
          );
        },
        child: Column(
          // 幅を常に画面いっぱいにする（2026-11-08）。指定しないと、Columnは一番幅の広い
          // 子の幅になり、メッセージ一覧がまだ無い最初の数フレーム（読み込み表示だけ）は
          // 下のStackの幅が0になっていた。すると、Stackに重ねた入力欄が幅0で配置され、
          // 入力欄の文字が1文字ずつ折り返して最大6行ぶんの高さ（実測192〜254px）になり、
          // それを「安定した高さ」と誤判定して一覧の下余白に使い、直後に72pxへ縮んで
          // 内容全体が約180px動いて見えていた（画面を開いた直後のカクつきの根本原因）。
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // extendBodyBehindAppBarによりbodyはAppBarの裏（y=0）から始まる
            // ため、バナーをそのまま置くとAppBarの矩形と重なり、AppBar側の
            // Materialがタップを吸収してしまいバナーに届かない（2026-09-04
            // 発覚・修正）。AppBarの実高さ分だけ明示的に下げることで、
            // AppBarの裏を通り抜けるのはメッセージ一覧だけにする。
            if (widget.banner != null)
              Padding(
                padding: EdgeInsets.only(top: topBarHeight),
                child: widget.banner!,
              ),
            Expanded(
              child: Stack(
                key: _autoScrollAreaKey,
                children: [
                  // 縦画面では、一覧の短いタップでキーボードを閉じる（スクロールでは閉じない）。
                  KeyboardDismissTapArea(
                    focusNode: _composerFocusNode,
                    child: StreamBuilder<List<Message>>(
                      initialData: widget.initialMessages,
                      stream: widget.messagesStream,
                      builder: (context, snapshot) {
                        // snapshot.hasDataも確認する（2026-08-20追加）。
                        // streamが（何らかの理由で）再購読された場合でも、
                        // 既にデータを表示済みならメッセージ一覧のListView
                        // （＝スクロール位置）を再構築でリセットしない為の
                        // 防御的な措置。根本的な対策は呼び出し元
                        // （`DmChatPane`/`GroupChatPane`）がmessagesStream
                        // 自体のidentityを固定していること。
                        if (snapshot.connectionState ==
                                ConnectionState.waiting &&
                            !snapshot.hasData) {
                          return _ChatMessagesSkeleton(
                            topInset: widget.banner != null || toolbarHidden
                                ? 0
                                : topBarHeight,
                            bottomInset:
                                _composerAreaHeight + _stickerPanelHeight,
                            colorScheme: colorScheme,
                            floatingShadow: floatingShadow,
                            uiStyle: uiStyle,
                            layoutStyle: layoutStyle,
                            isDm: widget.isDm,
                            forceShowSenderInfo: widget.forceShowSenderInfo,
                            timeFormat: timeFormat,
                          );
                        }
                        if (snapshot.hasError) {
                          return Padding(
                            padding: EdgeInsets.only(
                              bottom: _composerAreaHeight,
                            ),
                            child: Center(
                              child: Text(
                                ref
                                    .read(appStringsProvider)
                                    .genericErrorTemplate(snapshot.error ?? ''),
                              ),
                            ),
                          );
                        }
                        final messages = snapshot.data ?? [];
                        // 裏に隠れているだけの画面（選択を外した会話・別の語らい）では、既読にしない。
                        // 見えるようになった時に、この構築で改めて既読にする（2026-12-07）。
                        final viewing = PaneVisibility.of(context);
                        if (viewing) _notifyViewed(messages);
                        if (messages.isEmpty && _uploads.value.isEmpty) {
                          return Padding(
                            padding: EdgeInsets.only(
                              bottom: _composerAreaHeight,
                            ),
                            child: Center(
                              child: Text(
                                ref.read(appStringsProvider).chatNoMessagesYet,
                              ),
                            ),
                          );
                        }
                        if (viewing) _markUnreadMessages(messages);

                        // 直近50件（messages、購読中）に、返信先ジャンプで一時的に
                        // 取得したメッセージ（_extraMessages、購読していない）を
                        // マージして表示する。同じidがあればmessages側を優先する
                        // （購読中で最新の為）。既にmessagesに含まれるようになった
                        // 分はもう保持しておく必要が無いので削除する。
                        _extraMessages.removeWhere(
                          (id, _) => messages.any((m) => m.messageId == id),
                        );
                        // messagesは呼び出し元（DmChatPane/GroupChatPane）で
                        // 既にsentAt降順ソート済み。_extraMessages（返信先ジャンプ
                        // で一時取得した分）が空の時（大半のケース）は、
                        // 追加のO(n log n)ソートを省略する（2026-09-07、遡るたびの
                        // カクつき対策）。
                        final combined = _extraMessages.isEmpty
                            ? messages
                            : ([...messages, ..._extraMessages.values]
                                ..sort((a, b) {
                                  final aTime =
                                      a.sentAt?.toDate() ?? DateTime.now();
                                  final bTime =
                                      b.sentAt?.toDate() ?? DateTime.now();
                                  return bTime.compareTo(aTime);
                                }));
                        _cachedMessages = combined;

                        // 新着の行を見つける（画面を開いた後に現れたもの）。自分のは常に動かし、
                        // 他人のは、最新付近を見ている時だけ動かす（過去を見ている間の
                        // スクロール位置を驚かせない）。
                        final scan = detectNewMessages(
                          known: _knownMessageIds,
                          newest: _newestMessageAt,
                          messages: [
                            for (final m in combined)
                              (id: m.messageId, sentAt: m.sentAt?.toDate()),
                          ],
                        );
                        _knownMessageIds = scan.known;
                        _newestMessageAt = scan.newest;
                        if (scan.fresh.isNotEmpty) {
                          final latestVisible = !_showJumpToLatest.value;
                          final byId = {
                            for (final m in combined) m.messageId: m,
                          };
                          for (final id in scan.fresh) {
                            final m = byId[id];
                            if (m != null && (_isMine(m) || latestVisible)) {
                              _entranceIds.add(id);
                            }
                          }
                          // 過去を見ている間の、他の人の新着は、帯で知らせる。
                          if (!latestVisible) {
                            final incoming = [
                              for (final id in scan.fresh)
                                if (byId[id] case final m? when !_isMine(m)) m,
                            ];
                            if (incoming.isNotEmpty) {
                              final newest = incoming.reduce(
                                (a, b) =>
                                    (a.sentAt?.millisecondsSinceEpoch ?? 0) >=
                                        (b.sentAt?.millisecondsSinceEpoch ?? 0)
                                    ? a
                                    : b,
                              );
                              // 組み立ての途中なので、描画の後に反映する。
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (mounted && _showJumpToLatest.value) {
                                  _peekMessage.value = newest;
                                }
                              });
                            }
                          }
                        }
                        // 帯の投稿が取り消されたら、帯も消す。
                        final peeked = _peekMessage.value;
                        if (peeked != null &&
                            !combined.any(
                              (m) => m.messageId == peeked.messageId,
                            )) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted) _peekMessage.value = null;
                          });
                        }

                        // 返信元メッセージの引用プレビュー・返信先ジャンプに使う。
                        // 現在ロード済み（直近50件＋ジャンプで追加取得した分）の
                        // 範囲に返信元があれば、こちらを優先して表示する（編集済み
                        // なら最新の内容を反映出来る）。範囲外ならMessage側の
                        // 非正規化フィールド（replyToSnippet等）にフォールバックする
                        // （_MessageRow参照）。
                        final messagesById = {
                          for (final m in combined) m.messageId: m,
                        };

                        // 画像/動画の拡大表示（`_MediaViewerScreen`）での
                        // 前後スワイプ・矢印キーナビゲーション用（2026-08-14
                        // 追加）。`combined`は新しい順なので反転して古い順にする
                        // （右スワイプ＝前＝古い方向、という仕様に合わせる為）。
                        final mediaMessages = combined
                            .where(
                              (m) =>
                                  !m.attachmentsExpired &&
                                  (m.contentType == 'image' ||
                                      m.contentType == 'video' ||
                                      (m.contentType == 'multi' &&
                                          m.attachments.any((a) => a.isMedia))),
                            )
                            .toList()
                            .reversed
                            .toList();

                        // combinedは新しい順（index 0が最新）。日付区切りを「その日の
                        // 最初のメッセージの直上」に挿入したいので、一旦古い順に走査して
                        // 区切り込みのリストを組み立ててから反転する。reverse:trueの
                        // ListViewにそのまま渡すと、index 0（リストの末尾＝一番新しい
                        // 要素）が画面下端に来て、見た目は上から古い順（区切り→その日の
                        // メッセージ…）に正しく並ぶ。
                        final screenshotEffectiveIds = _screenshotSelecting
                            ? _screenshotEffectiveIds(combined)
                            : const <String>{};

                        final entries = <_ChatListEntry>[];
                        // 1日単位ページネーション対応の呼び出し元
                        // （onLoadOlderMessagesが非null）の場合のみ、一覧の
                        // 一番古いメッセージ側の端（entries[0]、reverse:trueの
                        // ListViewでは画面上端）にローディング／終端表示を
                        // 追加する（2026-08-20追加）。
                        if (widget.onLoadOlderMessages != null) {
                          if (widget.isLoadingOlderMessages) {
                            entries.add(const _ChatLoadingHeaderEntry());
                          } else if (!widget.hasMoreHistory) {
                            entries.add(const _ChatNoMoreHistoryEntry());
                          }
                        }
                        // 届いた添付の枠は出さない（送信の完了より先に一覧へ出る）。
                        final uploading = [
                          for (final u in _uploads.value)
                            if (!combined.any(u.matches)) u,
                        ];
                        void addUploading(bool Function(PendingUpload) test) {
                          for (final u in uploading.where(test)) {
                            entries.add(_ChatUploadingEntry(u));
                          }
                        }

                        addUploading((u) => u.afterMessageId == null);
                        DateTime? currentDay;
                        for (var i = combined.length - 1; i >= 0; i--) {
                          final message = combined[i];
                          final sentAt = message.sentAt?.toDate();
                          if (sentAt != null &&
                              (currentDay == null ||
                                  !isSameDay(sentAt, currentDay))) {
                            currentDay = sentAt;
                            entries.add(_ChatDateSeparatorEntry(sentAt));
                          }
                          entries.add(_ChatMessageEntry(message, sentAt));
                          addUploading(
                            (u) => u.afterMessageId == message.messageId,
                          );
                        }
                        // 直後に置くはずのメッセージが消えていたら、末尾に置く。
                        addUploading(
                          (u) =>
                              u.afterMessageId != null &&
                              !combined.any(
                                (m) => m.messageId == u.afterMessageId,
                              ),
                        );
                        final reversedEntries = entries.reversed.toList();

                        // 返信先ジャンプ機能（_jumpToMessage）用に、messageIdから
                        // ScrollablePositionedList上のインデックスを引けるように
                        // しておく（2026-08-21、ItemScrollController.jumpTo(index:)
                        // は対象が未ビルドでも確定的にジャンプ出来る為、旧実装の
                        // ような「ロード済みは最新50件程度」という前提は不要）。
                        // Widgetではなく軽量なエントリのリストから計算する為、
                        // 件数が多くてもコストは無視出来る（2026-09-07）。
                        _entryCount = reversedEntries.length;
                        _messageIndexById = {
                          for (var i = 0; i < reversedEntries.length; i++)
                            if (reversedEntries[i] case _ChatMessageEntry(
                              :final message,
                            ))
                              message.messageId: i,
                        };
                        _messageIdByIndex = [
                          for (final entry in reversedEntries)
                            if (entry case _ChatMessageEntry(:final message))
                              message.messageId
                            else
                              null,
                        ];
                        // 離れる直前に見ていたメッセージのアンカーから、現在の
                        // 一覧でのindexを引き直す（新着でindexがずれても同じ
                        // メッセージに戻る）。見つからなければ最新から始める。
                        final initialAnchor = widget.initialScrollAnchor;
                        final anchoredIndex = initialAnchor == null
                            ? null
                            : _messageIndexById[initialAnchor.messageId];
                        final initialScrollIndex = anchoredIndex ?? 0;

                        // メッセージ一覧は入力欄の裏まで全画面分の高さで敷き、
                        // 入力欄自体はStack最前面のオーバーレイとして重ねる
                        // （下記Positioned参照）。下部余白（bottomInset）を
                        // 入力欄の実測高さに合わせてTweenAnimationBuilderで
                        // アニメーションさせることで、入力欄が伸び縮みする際に
                        // メッセージがその下へ滑らかに潜り込むように見せている
                        // （2026-07-30、入力欄の直前でメッセージが唐突に
                        // 途切れて見える不具合の修正）。

                        // 読み込み済みの内容が画面を埋めきらない（＝そもそも
                        // スクロールする余地が無い）場合、ユーザーのスクロール
                        // 操作を待つ`_maybeLoadOlderMessages`（スクロール通知
                        // 起点）が一切発火しない。フレーム描画後にその状態を
                        // 検知し、スクロール無しでも自動的に次の日を読み込む
                        // （2026-08-21、直近日のメッセージ数が少ない語らいで
                        // 過去日が全く読み込まれない不具合の修正）。
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) _maybeLoadOlderMessages();
                        });

                        // 実際に表示される範囲＋cacheExtent分のみ呼ばれる
                        // （`ScrollablePositionedList`が要求したindexの分だけ
                        // その場で構築する、2026-09-07）。`_MessageRow`の
                        // 引数はこれまで`entries`構築ループ内で直接渡していた
                        // ものと同一で、いずれもこのStreamBuilder.builderの
                        // クロージャスコープ内にあるためそのまま参照出来る。
                        Widget buildEntry(
                          _ChatListEntry entry,
                        ) => switch (entry) {
                          _ChatLoadingHeaderEntry() => const SizedBox.shrink(),
                          _ChatNoMoreHistoryEntry() => Padding(
                            padding: const EdgeInsets.all(16),
                            child: Center(
                              child: Text(
                                strings.chatNoMoreHistory,
                                style: TextStyle(
                                  color:
                                      gekigaBackgroundInk(context) ??
                                      colorScheme.onSurfaceVariant,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                          _ChatUploadingEntry(:final upload) =>
                            _UploadingBubble(
                              upload: upload,
                              alignRight:
                                  layoutStyle == ChatLayoutStyle.sideBySide,
                              uiStyle: uiStyle,
                            ),
                          _ChatDateSeparatorEntry(:final date) =>
                            _DateSeparator(
                              date: date,
                              locale: locale,
                              uiStyle: uiStyle,
                            ),
                          _ChatMessageEntry(:final message, :final sentAt) =>
                            MessageEntrance(
                              key: ValueKey('enter-${message.messageId}'),
                              play: _entranceIds.contains(message.messageId),
                              fromRight:
                                  _isMine(message) &&
                                  layoutStyle == ChatLayoutStyle.sideBySide,
                              onDone: () =>
                                  _entranceIds.remove(message.messageId),
                              child: _MessageRow(
                                key: ValueKey(message.messageId),
                                message: message,
                                isMe: _isMine(message),
                                currentUserId: widget.currentUserId,
                                timeLabel: sentAt != null
                                    ? formatMessageTime(sentAt, timeFormat)
                                    : null,
                                colorScheme: colorScheme,
                                floatingShadow: floatingShadow,
                                uiStyle: uiStyle,
                                readReceiptsEnabled: widget.readReceiptsEnabled,
                                readReceiptsCountOnly:
                                    widget.readReceiptsCountOnly,
                                layoutStyle: layoutStyle,
                                isDm: widget.isDm,
                                forceShowSenderInfo: widget.forceShowSenderInfo,
                                conversationId: widget.conversationId,
                                roomId: widget.roomId,
                                onSenderTap:
                                    (_selecting || _screenshotSelecting)
                                    ? null
                                    : widget.onSenderTap,
                                senderNameColorResolver:
                                    widget.senderNameColorResolver,
                                mentionRoleColors: widget.mentionRoleColors,
                                mentionCandidates: widget.mentionCandidates,
                                selecting: _selecting || _screenshotSelecting,
                                selected: _selecting
                                    ? _selectedMessageIds.contains(
                                        message.messageId,
                                      )
                                    : screenshotEffectiveIds.contains(
                                        message.messageId,
                                      ),
                                canSelect: widget.onHideMessages != null,
                                onEnterSelection: _enterSelectionMode,
                                onEnterScreenshotSelection:
                                    _enterScreenshotSelection,
                                onEnterSummarySelection:
                                    ref.watch(isAdminProvider).value == true
                                    ? _enterSummarySelection
                                    : null,
                                textCopySelecting:
                                    _textCopyMessageId == message.messageId,
                                onEnterTextCopy: _enterTextCopyMode,
                                partialCopyController: _partialCopyController,
                                onCopyPartialSelection:
                                    _copyPartialSelectionAndExit,
                                onCopyMessage: _copyMessageText,
                                onToggleSelected: _selecting
                                    ? _toggleSelected
                                    : (_screenshotSelecting
                                          ? _toggleScreenshotSelected
                                          : null),
                                messagesById: messagesById,
                                mediaMessages: mediaMessages,
                                onReply: widget.onSend != null
                                    ? _startReply
                                    : null,
                                onEdit: widget.onEditMessage != null
                                    ? _startEdit
                                    : null,
                                onUnsend: widget.onUnsendMessage,
                                onSetReaction: widget.onSetReaction,
                                customEmojis: widget.customEmojis,
                                onTapCustomEmoji: _openCustomEmoji,
                                onAddToAlbum:
                                    widget.conversationId != null &&
                                        widget.roomId != null
                                    ? _addToAlbum
                                    : null,
                                onReportMessage:
                                    widget.conversationId != null &&
                                        widget.roomId != null
                                    ? _reportMessage
                                    : null,
                                onOpenCalendarEvent:
                                    widget.conversationId != null &&
                                        widget.roomId != null
                                    ? _openCalendarEvent
                                    : null,
                                onOpenScheduleCoordination:
                                    widget.conversationId != null &&
                                        widget.roomId != null
                                    ? _openScheduleCoordination
                                    : null,
                                onOpenPoll:
                                    widget.conversationId != null &&
                                        widget.roomId != null
                                    ? _openPoll
                                    : null,
                                pollConversationId: widget.conversationId,
                                pollRoomId: widget.roomId,
                                // お触れ（会話・寄合のidを持たない）も、`onOpenNote`が渡されれば開ける
                                // （2026-12-02）。
                                onOpenNote: widget.onOpenNote != null
                                    ? _openNote
                                    : null,
                                pinnedMessageIds: widget.pinnedMessageIds,
                                onPinMessage: widget.onPinMessage,
                                onUnpinMessage: widget.onUnpinMessage,
                                onJumpToReply: _jumpToReplyTarget,
                                onSendSticker: widget.onSendSticker != null
                                    ? _handleStickerPicked
                                    : null,
                                stickerButtonKey: _stickerButtonKey,
                                onOpenStickerDock: (packId) =>
                                    _setStickerDockStage(
                                      StickerDockStage.half,
                                      packId: packId,
                                    ),
                                highlighted:
                                    _highlightedMessageId == message.messageId,
                                timeFormat: timeFormat,
                                onDeclineAccountDeletionNotice:
                                    widget.onDeclineAccountDeletionNotice,
                                onDeleteAfterAccountDeletion:
                                    widget.onDeleteAfterAccountDeletion,
                                vocabulary: vocabulary,
                              ),
                            ),
                        };

                        final listTopInset =
                            widget.banner != null || toolbarHidden
                            ? 0.0
                            : topBarHeight;

                        return TweenAnimationBuilder<double>(
                          tween: Tween<double>(
                            end: (_selecting || _screenshotSelecting)
                                ? 0
                                : _composerAreaHeight + _stickerPanelHeight,
                          ),
                          // 滑らかに動かすのは、入力中（フォーカス中）の伸び縮みと
                          // 返信/編集バーの開閉だけ。開いた直後などフォーカスの無い
                          // 高さの変化（フォント読み込み・下書き復元等）をアニメー
                          // ションすると、メッセージ全体が下がって見える。
                          duration:
                              _composerAreaMeasured &&
                                  _composerAnimationReady &&
                                  (_composerFocusNode.hasFocus ||
                                      _replyingTo != null ||
                                      _editingMessage != null)
                              ? const Duration(milliseconds: 180)
                              : Duration.zero,
                          curve: Curves.easeOut,
                          builder: (context, bottomInset, _) => Opacity(
                            // 入力欄の高さが安定するまでは一覧を見せない（過渡的な
                            // 高さで一瞬配置され、安定時に一気にずれて見える為）。
                            opacity: _composerAreaMeasured ? 1 : 0,
                            // 上下をアルファマスクで透明へ溶かす（2026-11-27、全UI
                            // スタイル共通）。上は上部バーの裏を完全に透明にして、その
                            // 下端からフェードイン。下はフェードしない（2026-11-27、ユーザー
                            // 指示。入力欄は不透明のまま、周りの余白で、背面を
                            // スクロールするメッセージを見せる）。バナーが有る時は一覧が上部バーの下から始まる為、
                            // 上の透明範囲は0。
                            child: ChatEdgeFade(
                              topClear: listTopInset,
                              // 入力欄の周り全てを滲ませる（入力欄が出ている時だけ）。
                              boxTopFromBottom: bottomInset > 24
                                  ? bottomInset
                                  : 0,
                              positions: _itemPositionsListener.itemPositions,
                              lastIndex: reversedEntries.length - 1,
                              topRestInset: listTopInset + 12,
                              child: // この一覧の滲みは`ChatEdgeFade`が受け持つ。
                              WithoutEdgeFade(
                                child: ScrollablePositionedList.builder(
                                  itemScrollController: _itemScrollController,
                                  scrollOffsetController:
                                      _scrollOffsetController,
                                  itemPositionsListener: _itemPositionsListener,
                                  reverse: true,
                                  // 上限・下限を超えたラバーバンド（iOSの
                                  // バウンス）を無効化する（2026-11-23、他の一覧
                                  // 系ウィジェットと同じ統一方針）。端に近い行へ飛んだ時は、
                                  // 跳ねずに端へ合わせる（2026-12-07）。
                                  physics: const SnapIntoRangeScrollPhysics(),
                                  itemCount: reversedEntries.length,
                                  itemBuilder: (context, index) =>
                                      buildEntry(reversedEntries[index]),
                                  initialScrollIndex: initialScrollIndex,
                                  initialAlignment: anchoredIndex == null
                                      ? 0
                                      : initialAnchor!.leadingEdge,
                                  // 上は、上部バーの下から始まる（バナーが無い時）。止まった時に
                                  // 一番古いメッセージが上部バーの裏へ入らない。
                                  padding: EdgeInsets.fromLTRB(
                                    12,
                                    12 + listTopInset,
                                    12,
                                    // 入力欄の上端へ薄くなる長さを足す（一番新しいメッセージが
                                    // 止まった時に、薄くならない為）。
                                    12 +
                                        bottomInset +
                                        (bottomInset > 24
                                            ? ChatEdgeFade.defaultBoxFade
                                            : 0),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  if (!_selecting &&
                      !_screenshotSelecting &&
                      widget.onSend != null)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: _buildComposerArea(
                        isGlass: isGlass,
                        isGekiga: isGekiga,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_replyingTo != null || _editingMessage != null)
                              _ComposerContextBar(
                                replyingTo: _replyingTo,
                                replyingTo2: _replyingTo2,
                                onRemoveReply: _removeReplyTarget,
                                editing: _editingMessage != null,
                                strings: strings,
                                onCancel: _cancelComposerContext,
                                vocabulary: vocabulary,
                                conversationId: widget.conversationId,
                              ),
                            if (_emojiMatches.isNotEmpty)
                              _EmojiSuggestionStrip(
                                names: _emojiMatches,
                                paths: widget.customEmojis,
                                onPick: _pickEmoji,
                              ),
                            if (_mentionQuery != null &&
                                _mentionMatches.isNotEmpty)
                              MentionSuggestionList(
                                candidates: _mentionMatches,
                                selectedIndex: _mentionIndex,
                                onPick: _pickMention,
                                strings: strings,
                                plazaLabel:
                                    (vocabulary ?? Vocabulary.japanese).plaza,
                                isGlass: isGlass,
                                isGekiga: isGekiga,
                              ),
                            if (_scheduledAt case final scheduledAt?)
                              ScheduledSendChip(
                                sendAt: scheduledAt,
                                strings: strings,
                                onClear: () =>
                                    setState(() => _scheduledAt = null),
                              ),
                            if (_pendingAttachments.isNotEmpty)
                              _pendingTray(
                                strings,
                                isGekiga: isGekiga,
                                isGlass: isGlass,
                              ),
                            SafeArea(
                              top: false,
                              // 劇画以外は入力欄が浮いた箱で、下の安全領域は箱の外の余白
                              // （`_buildComposerArea`）に取る。
                              bottom: isGekiga,
                              // ドックが出ている間も下端の安全領域は外さない（入力欄の高さが
                              // 変わると、メッセージが跳ねる。本体をずらす量は「ドックの高さ
                              // − 下の安全領域」で、入力欄の下端がドックの上端に付く）。
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    // ＋ボタン（技術仕様書5.6参照）。左端に配置し、
                                    // 送信ボタンとは反対側に置くことでタップ位置を
                                    // 明確に分ける（2026-08-10変更、以前はテキスト欄の
                                    // 右・送信ボタンの左にあった）。TextFieldの
                                    // suffixIconとして持たせると、TextField自身が
                                    // 持つタップ検出（ジェスチャーアリーナに
                                    // 参加しない`Listener`ベースの独自実装と
                                    // 競合しない側）がこのタップも検出してしまい、
                                    // ソフトウェアキーボードが開いてポップアップの
                                    // 表示位置がズレる不具合があった為、TextFieldの
                                    // 外（Rowの兄弟要素）に出している。
                                    if (widget.onSendAttachment != null &&
                                        !widget.disabled)
                                      AttachmentPopupButton(
                                        strings: strings,
                                        isGekiga: isGekiga,
                                        onPicked: _onAttachmentsChosen,
                                        onScheduleList:
                                            widget.scheduledSendEnabled
                                            ? _openScheduledList
                                            : null,
                                        scheduleListLabel:
                                            widget.scheduledSendEnabled
                                            ? strings.scheduledListMenuLabel(
                                                _scheduledPendingCount(),
                                              )
                                            : null,
                                      ),
                                    Expanded(
                                      child: TutorialTarget(
                                        id: TutorialTargetIds.chatInput,
                                        child: Focus(
                                          onKeyEvent: _handleKeyEvent,
                                          child: isGekiga
                                              ? _GekigaComposerField(
                                                  // ぺったんアイコンを固定位置に
                                                  // 保つため、Stack+Positioned
                                                  // （確定後サイズを基準に位置
                                                  // 決めする間接的な仕組み）は
                                                  // 狙った通りに動かなかったため
                                                  // 撤回し、Row+
                                                  // CrossAxisAlignment.endに
                                                  // 変更した（2026-08-12修正、
                                                  // 当初.startとしていたのは
                                                  // 誤りだったため再修正）。
                                                  // 入力欄コンテナ自体は画面下端
                                                  // にPositioned(bottom: 0)で
                                                  // 固定されており、行数が増える
                                                  // とボックスは上方向にしか
                                                  // 伸びない。そのため固定48×48
                                                  // のアイコンをRowの下端に揃え
                                                  // れば、アイコンの絶対位置は
                                                  // 行数によらず常に変化しない
                                                  // （逆に上揃えだと、行が増える
                                                  // たびにアイコンが上へ動いて
                                                  // しまっていた）。
                                                  child: Row(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment.end,
                                                    children: [
                                                      Expanded(
                                                        // Rowが.end（下揃え）の
                                                        // ため、1行だけの場合
                                                        // TextField自身の高さが
                                                        // 48×48のアイコンより
                                                        // 低いと、その差分だけ
                                                        // TextFieldの上に空白が
                                                        // でき、textAlignVertical
                                                        // .centerで中央寄せして
                                                        // いても見た目上は下寄り
                                                        // に見えていた
                                                        // （2026-08-12修正）。
                                                        // 最小高さをアイコンと
                                                        // 揃えることで、1行の
                                                        // 時もアイコンと同じ
                                                        // 48px基準で縦中央に
                                                        // なるようにする。
                                                        child: ConstrainedBox(
                                                          constraints:
                                                              const BoxConstraints(
                                                                minHeight: 48,
                                                              ),
                                                          // 劇画テーマ全体の
                                                          // 選択ハイライトは白
                                                          // 基準だが、この入力欄
                                                          // だけ白背景・黒文字
                                                          // 固定（fillColor:
                                                          // Colors.white、
                                                          // _GekigaComposerField
                                                          // Painter参照）の為、
                                                          // 選択色も黒系にローカル
                                                          // 上書きしないと白地に
                                                          // 白ハイライトで見えなく
                                                          // なる（2026-09-14）。
                                                          child: TextSelectionTheme(
                                                            data: const TextSelectionThemeData(
                                                              cursorColor:
                                                                  Colors.black,
                                                              selectionColor:
                                                                  Color.fromRGBO(
                                                                    0,
                                                                    0,
                                                                    0,
                                                                    0.25,
                                                                  ),
                                                              selectionHandleColor:
                                                                  Colors.black,
                                                            ),
                                                            child: TextField(
                                                              contextMenuBuilder:
                                                                  appTextContextMenu,
                                                              controller:
                                                                  _textController,
                                                              focusNode:
                                                                  _composerFocusNode,
                                                              enabled: !widget
                                                                  .disabled,
                                                              minLines: 1,
                                                              maxLines: 6,
                                                              textAlignVertical:
                                                                  TextAlignVertical
                                                                      .center,
                                                              textInputAction:
                                                                  TextInputAction
                                                                      .newline,
                                                              keyboardType:
                                                                  TextInputType
                                                                      .multiline,
                                                              style:
                                                                  const TextStyle(
                                                                    color: Colors
                                                                        .black,
                                                                  ),
                                                              decoration: InputDecoration(
                                                                hintText: strings
                                                                    .chatInputHint,
                                                                hintStyle: TextStyle(
                                                                  color: Colors
                                                                      .black
                                                                      .withValues(
                                                                        alpha:
                                                                            0.4,
                                                                      ),
                                                                ),
                                                                filled: false,
                                                                border:
                                                                    InputBorder
                                                                        .none,
                                                                enabledBorder:
                                                                    InputBorder
                                                                        .none,
                                                                focusedBorder:
                                                                    InputBorder
                                                                        .none,
                                                                // 内容量に応じて
                                                                // 箱の高さがぴったり
                                                                // 詰まる為、上下に
                                                                // 8pxの余白を確保
                                                                // して文字が上端に
                                                                // 張り付いて見え
                                                                // ないようにする。
                                                                // 水平方向も明示
                                                                // しないと0pxに
                                                                // なり左端に文字が
                                                                // 寄って見えていた
                                                                // ため、4pxを確保
                                                                // する
                                                                // （2026-08-12修正）。
                                                                contentPadding:
                                                                    const EdgeInsets.symmetric(
                                                                      horizontal:
                                                                          4,
                                                                      vertical:
                                                                          8,
                                                                    ),
                                                              ),
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                      if (widget.onSendSticker !=
                                                              null &&
                                                          !widget.disabled)
                                                        SizedBox(
                                                          width: 48,
                                                          height: 48,
                                                          child:
                                                              _stickerComposerButton(
                                                                isGekiga: true,
                                                              ),
                                                        ),
                                                    ],
                                                  ),
                                                )
                                              : _ComposerBlockBox(
                                                  child: Stack(
                                                    children: [
                                                      TextField(
                                                        contextMenuBuilder:
                                                            appTextContextMenu,
                                                        controller:
                                                            _textController,
                                                        focusNode:
                                                            _composerFocusNode,
                                                        enabled:
                                                            !widget.disabled,
                                                        minLines: 1,
                                                        maxLines: 6,
                                                        textAlignVertical:
                                                            const TextAlignVertical(
                                                              y: 0.4,
                                                            ),
                                                        textInputAction:
                                                            TextInputAction
                                                                .newline,
                                                        keyboardType:
                                                            TextInputType
                                                                .multiline,
                                                        decoration: InputDecoration(
                                                          hintText: strings
                                                              .chatInputHint,
                                                          // フラットは、入力欄の面（塗り）を持たない（2026-11-01、ユーザー指示）。
                                                          // 入力欄エリアの背景にそのまま文字を置く。無効時だけ薄く塗る。
                                                          filled:
                                                              (!isGlass &&
                                                                  !isBlockTheme(
                                                                    context,
                                                                  ) &&
                                                                  widget
                                                                      .disabled) ||
                                                              false,
                                                          fillColor:
                                                              ref.watch(
                                                                    appUiStyleProvider,
                                                                  ) ==
                                                                  AppUiStyle
                                                                      .kinari
                                                              ? Color.lerp(
                                                                  Theme.of(
                                                                        context,
                                                                      )
                                                                      .colorScheme
                                                                      .surface,
                                                                  Colors.black,
                                                                  0.07,
                                                                )
                                                              : isGlass
                                                              ? null
                                                              : Color.alphaBlend(
                                                                  Theme.of(
                                                                        context,
                                                                      )
                                                                      .disabledColor
                                                                      .withValues(
                                                                        alpha:
                                                                            0.08,
                                                                      ),
                                                                  Theme.of(
                                                                    context,
                                                                  ).opaqueScaffoldBackground,
                                                                ),
                                                          // ガラスUIでは、既に入力欄
                                                          // コンテナ自体がすりガラス
                                                          // （GlassSurface）の為、
                                                          // ここでさらに別スタイルの
                                                          // 縁取りされた箱を重ねない
                                                          // （二重の箱に見えて
                                                          // フラットUIっぽく見えて
                                                          // しまう不具合の修正、
                                                          // 2026-08-29）。
                                                          border:
                                                              isGlass ||
                                                                  isBlockTheme(
                                                                    context,
                                                                  ) ||
                                                                  isKinariTheme(
                                                                    context,
                                                                  )
                                                              ? InputBorder.none
                                                              : appOutlineInputBorder(
                                                                  context,
                                                                  borderRadius:
                                                                      BorderRadius.circular(
                                                                        24,
                                                                      ),
                                                                  borderSide:
                                                                      BorderSide
                                                                          .none,
                                                                ),
                                                          enabledBorder:
                                                              isGlass ||
                                                                  isBlockTheme(
                                                                    context,
                                                                  ) ||
                                                                  isKinariTheme(
                                                                    context,
                                                                  )
                                                              ? InputBorder.none
                                                              : null,
                                                          focusedBorder:
                                                              isGlass ||
                                                                  isBlockTheme(
                                                                    context,
                                                                  ) ||
                                                                  isKinariTheme(
                                                                    context,
                                                                  )
                                                              ? InputBorder.none
                                                              : null,
                                                          // suffixIconは既定で常に
                                                          // 縦中央揃えになり、複数
                                                          // 行になるほど絶対位置が
                                                          // 動いてしまう。実アイコン
                                                          // はStack最前面のPositioned
                                                          // （下揃え固定）で描くため、
                                                          // ここでは同じ横幅48pxだけ
                                                          // を確保するダミーにする
                                                          // （2026-08-12修正）。
                                                          suffixIcon:
                                                              widget.onSendSticker !=
                                                                      null &&
                                                                  !widget
                                                                      .disabled
                                                              ? const SizedBox(
                                                                  width: 48,
                                                                )
                                                              : null,
                                                        ),
                                                      ),
                                                      if (widget.onSendSticker !=
                                                              null &&
                                                          !widget.disabled)
                                                        Positioned(
                                                          bottom: 0,
                                                          right: 4,
                                                          height: 48,
                                                          child:
                                                              _stickerComposerButton(
                                                                isGekiga: false,
                                                              )!,
                                                        ),
                                                    ],
                                                  ),
                                                ),
                                        ),
                                      ),
                                    ),
                                    // 物理キーボード接続の判定に関わらず、何か入力されている間は
                                    // 常に送信ボタンを表示する（判定を誤っても送信手段が
                                    // 無くならないようにする為）。disabled時は入力自体が
                                    // 出来ない為、送信ボタンも常に出さない。
                                    if (!widget.disabled)
                                      ValueListenableBuilder<TextEditingValue>(
                                        valueListenable: _textController,
                                        builder: (context, value, _) {
                                          if (value.text.isEmpty &&
                                              _pendingAttachments.isEmpty) {
                                            return const SizedBox.shrink();
                                          }
                                          // コンピューターでも送信ボタンを表示する（2026-11-07）。
                                          // 長押しで通知せず送信できる操作をモバイルと揃える為。
                                          return TutorialTarget(
                                            id: TutorialTargetIds.chatSend,
                                            child: Material(
                                              color: Colors.transparent,
                                              shape: appCircle(context),
                                              child: Builder(
                                                builder: (buttonContext) => RawGestureDetector(
                                                  // 長押しの秒数は標準（0.5秒）の半分（2026-11-10、ユーザー指示）。
                                                  gestures: {
                                                    LongPressGestureRecognizer:
                                                        GestureRecognizerFactoryWithHandlers<
                                                          LongPressGestureRecognizer
                                                        >(
                                                          () => LongPressGestureRecognizer(
                                                            duration:
                                                                const Duration(
                                                                  milliseconds:
                                                                      250,
                                                                ),
                                                          ),
                                                          (recognizer) {
                                                            if (widget
                                                                .scheduledSendEnabled) {
                                                              // 長押しのまま項目へなぞって離すと選べる。
                                                              recognizer
                                                                  .onLongPress = () =>
                                                                  _openSendOptions(
                                                                    buttonContext,
                                                                  );
                                                              recognizer
                                                                  .onLongPressMoveUpdate = (d) {
                                                                _sendMenu?.update(
                                                                  d.globalPosition,
                                                                );
                                                              };
                                                              recognizer
                                                                  .onLongPressEnd = (d) {
                                                                _sendMenu?.release(
                                                                  d.globalPosition,
                                                                );
                                                              };
                                                            } else {
                                                              recognizer
                                                                      .onLongPress =
                                                                  () => _send(
                                                                    silent:
                                                                        true,
                                                                  );
                                                            }
                                                          },
                                                        ),
                                                  },
                                                  child: InkWell(
                                                    customBorder: appCircle(
                                                      context,
                                                    ),
                                                    // タップでこのボタン自身が
                                                    // フォーカスを奪うと、テキスト欄が
                                                    // フォーカスを失いモバイルで
                                                    // ソフトウェアキーボードが閉じて
                                                    // しまうため、フォーカス移動を
                                                    // 抑制する（2026-08-12）。
                                                    canRequestFocus: false,
                                                    onTap: _send,
                                                    child: Padding(
                                                      padding:
                                                          const EdgeInsets.all(
                                                            12,
                                                          ),
                                                      child: Icon(
                                                        Icons.send,
                                                        // フラット・ガラスは文字色に合わせる
                                                        // （劇画は従来のまま）。
                                                        color: isGekiga
                                                            ? colorScheme
                                                                  .primary
                                                            : colorScheme
                                                                  .onSurface,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  // 候補のぺったん（2026-10-29）。入力欄エリアの外（真上）に重ねる為、
                  // 入力欄の高さ（_composerAreaHeight）に含まれず、「最新へジャンプ」
                  // ボタンが候補の出ている間だけ上にずれることも無い。
                  if (!_selecting &&
                      !_screenshotSelecting &&
                      widget.onSend != null &&
                      _suggestionPanelVisible)
                    Positioned(
                      left: 8,
                      right: 8,
                      bottom: _composerAreaHeight + 8,
                      child: StickerSuggestionStrip(
                        panelKey: _stickerPanelKey,
                        stickers: _stickerSuggestions,
                        onStickerTap: _handleSuggestionTap,
                        emojiNames: _emojiWordMatches,
                        emojiPaths: widget.customEmojis,
                        onEmojiTap: _pickEmojiWord,
                        previewIndex: _suggestionPreviewIndex,
                        onPreviewIndexChanged: (i) =>
                            setState(() => _suggestionPreviewIndex = i),
                        onPreviewSend: _sendSuggestedSticker,
                      ),
                    ),
                  // 引用から返信先へ飛んだ後、元のメッセージへ戻るブロック（2026-11-06）。
                  if (!_selecting &&
                      !_screenshotSelecting &&
                      _returnToMessageId != null)
                    Positioned(
                      left: 12,
                      right: 12,
                      bottom:
                          (widget.onSend != null ? _composerAreaHeight : 0) +
                          12,
                      // 出した後に、スクロールで元のメッセージが画面内（上部バー・入力欄の
                      // 裏を除いた範囲に完全に収まる）に入ったら、役目を終えたものとして
                      // 閉じる（2026-11-21）。一覧の位置の通知だけを購読して、ブロックの部分だけを
                      // 作り直す。
                      child: ValueListenableBuilder<Iterable<ItemPosition>>(
                        valueListenable: _itemPositionsListener.itemPositions,
                        builder: (context, _, child) {
                          final originalIndex =
                              _messageIndexById[_returnToMessageId];
                          if (originalIndex != null &&
                              _isItemFullyVisible(originalIndex)) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (mounted) {
                                setState(() => _returnToMessageId = null);
                              }
                            });
                          }
                          return child!;
                        },
                        child: Center(
                          child: _ReturnToMessageBlock(
                            uiStyle: uiStyle,
                            label: strings.chatReturnToOriginalMessage,
                            onPressed: _returnToOriginalMessage,
                            onClose: () =>
                                setState(() => _returnToMessageId = null),
                          ),
                        ),
                      ),
                    ),
                  // 最新メッセージが画面外へスクロールされている間だけ、右下に
                  // 「最新へジャンプ」ボタンを出す（2026-10-04追加）。
                  if (!_selecting && !_screenshotSelecting)
                    Positioned(
                      right: 12,
                      bottom:
                          (widget.onSend != null ? _composerAreaHeight : 0) +
                          12,
                      child: ValueListenableBuilder<bool>(
                        valueListenable: _showJumpToLatest,
                        builder: (context, show, _) => show
                            // 新着の帯が出ている間は、その分だけ上へずらす。
                            ? ValueListenableBuilder<Message?>(
                                valueListenable: _peekMessage,
                                builder: (context, peek, child) => Padding(
                                  padding: EdgeInsets.only(
                                    bottom: peek == null
                                        ? 0
                                        : kNewMessagePeekHeight,
                                  ),
                                  child: child,
                                ),
                                child: _JumpToLatestButton(
                                  uiStyle: uiStyle,
                                  onPressed: _scrollToLatestMessage,
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                  if (!_selecting && !_screenshotSelecting)
                    Positioned(
                      left: 8,
                      right: 8,
                      bottom:
                          (widget.onSend != null ? _composerAreaHeight : 0) + 4,
                      child: ValueListenableBuilder<Message?>(
                        valueListenable: _peekMessage,
                        builder: (context, message, _) => message == null
                            ? const SizedBox.shrink()
                            : _newMessagePeek(message),
                      ),
                    ),
                  if (_summary case final summary?)
                    Positioned(
                      left: 12,
                      right: 12,
                      top: 0,
                      // キーボードで本体が上へずれても、上部バーの下に残す。
                      child: Builder(
                        builder: (context) => Padding(
                          padding: EdgeInsets.only(
                            top:
                                (widget.banner == null ? topBarHeight : 0) +
                                8 +
                                KeyboardShiftScope.of(context),
                          ),
                          child: _SummaryCard(
                            key: ValueKey(_summaryRequest),
                            state: summary,
                            strings: ref.watch(appStringsProvider),
                            onClose: _closeSummary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    // 長押しメニューから開いた各種モード（削除選択・スクリーンショット選択・
    // 編集/返信中断・部分コピー）を、×ボタンに加えEscキーでも終了出来る
    // ようにする（2026-08-21追加）。`CallbackShortcuts`は自身の部分木内の
    // どこかにフォーカスがあれば発火する為、`Focus(autofocus: true)`で
    // 起点を確保する（`_confirmScreenshotSelected`のEnterキー対応と同じ
    // パターン）。
    return ChatScrollGuardScope(
      beginPopup: _beginPopupGuard,
      endPopup: _endPopupGuard,
      menuSwitcher: _menuSwitcher,
      scrollBy: _scrollByWhilePopup,
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): _handleEscapeKey,
          // 削除用に選択している間は、DeleteキーとBackspaceキーでも削除の確認へ進む
          // （2026-11-05）。入力欄にフォーカスがある時は文字の削除が先に処理される
          // （`EditableText`が先にキーを受ける為、ここまで届かない）。
          if (_selecting && _selectedMessageIds.isNotEmpty) ...{
            const SingleActivator(LogicalKeyboardKey.delete):
                _confirmDeleteSelected,
            const SingleActivator(LogicalKeyboardKey.backspace):
                _confirmDeleteSelected,
          },
        },
        // ぺったんドックが開いている間は、戻る操作でまずそれを閉じる（層として登録し、画面の
        // 「戻る」の処理が上の層として先に閉じる）。
        child: BackEntry(
          active: _stickerDockStage != StickerDockStage.closed,
          layer: true,
          // 右スワイプでは、ドックを閉じずに画面を戻す（2026-12-10）。システムの戻るは、先にドックを閉じる。
          skipOnSwipe: true,
          scope: BackScope.talks,
          onBack: () => _setStickerDockStage(StickerDockStage.closed),
          child: PopScope(
            // 戻る操作は、ぺったんドックが開いていれば先にそれを閉じる。
            canPop: _stickerDockStage == StickerDockStage.closed,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) _setStickerDockStage(StickerDockStage.closed);
            },
            child: Listener(
              // 提案パネルの外側のクリックで、パネルを閉じる（タップ自体は妨げない）。
              behavior: HitTestBehavior.translucent,
              onPointerDown: (event) {
                _dismissSuggestionsOnOutsidePointer(event);
                _dockTapPointerDown(event);
              },
              onPointerUp: _dockTapPointerUp,
              onPointerCancel: (_) => _dockTapDownPosition = null,
              child: Focus(autofocus: true, child: scaffold),
            ),
          ),
        ),
      ),
    );
  }

  /// Escキーが押された時、現在有効な選択/編集系モードのうち最も内側の
  /// ものを1つだけ終了する（複数同時には基本的にならない想定だが、念のため
  /// 優先順位を付けて判定する）。
  void _handleEscapeKey() {
    if (_selecting) {
      _exitSelectionMode();
    } else if (_screenshotSelecting) {
      _exitScreenshotSelection();
    } else if (_textCopyMessageId != null) {
      _exitTextCopyMode();
    } else if (_editingMessage != null || _replyingTo != null) {
      _cancelComposerContext();
    }
  }
}

/// 入力欄の上に表示する「返信先」「編集中」プレビューバー。閉じるボタンで
/// [onCancel]（返信・編集どちらもキャンセルして通常入力に戻す）を呼ぶ。
class _ComposerContextBar extends ConsumerWidget {
  const _ComposerContextBar({
    required this.replyingTo,
    required this.editing,
    required this.strings,
    required this.onCancel,
    this.replyingTo2,
    this.onRemoveReply,
    this.vocabulary,
    this.conversationId,
  });

  final Message? replyingTo;

  /// 返信先の呼び名を、その語らいでの呼び名で解決する為の会話id（[_SenderName.conversationId]と同じ）。
  final String? conversationId;

  /// 二重返信の2件目（2026-11-06）。あれば返信先を2行で並べる。
  final Message? replyingTo2;

  /// 返信の行の×。1件目を外すと2件目が繰り上がる（`first: false`で2件目だけ外す）。
  final void Function({required bool first})? onRemoveReply;
  final bool editing;
  final Strings strings;
  final VoidCallback onCancel;

  /// 返信先がぺったんの場合の固定文言に使う（[_MessageRow.vocabulary]と
  /// 同じ理由でnullableにしている、2026-08-13追加）。
  final Vocabulary? vocabulary;

  /// 返信先の呼び名。メッセージ内の引用（[_SenderName]）と同じ規則で、自分が付けた呼び名、
  /// その語らいでの呼び名、`@Rhing Seed`の順に解決する（2026-11-27）。以前は常に
  /// `@Rhing Seed`だった。
  String _targetLabel(WidgetRef ref, Message? target) {
    if (target == null) return '?';
    final sender = target.senderId;
    if (target.botName != null ||
        sender.startsWith(kWebhookSenderPrefix) ||
        sender.startsWith(kBotSenderPrefix)) {
      final ownerId = target.assistantOwnerId;
      if (ownerId == null) return target.botName ?? 'BOT';
      final owner = ref.watch(watchedUserProvider(ownerId)).value;
      return resolveDisplayName(
        alias: aliasOf(ref.watch(myContactAliasesProvider).value, ownerId),
        nickname: owner?.effectiveNicknameFor(conversationId)?.text,
        rhingSeed: owner?.rhingSeed ?? '?',
      );
    }
    final watched = ref.watch(watchedUserProvider(sender)).value;
    return resolveDisplayName(
      alias: aliasOf(ref.watch(myContactAliasesProvider).value, sender),
      nickname: watched?.effectiveNicknameFor(conversationId)?.text,
      rhingSeed: target.senderRhingSeed ?? watched?.rhingSeed ?? '?',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final first = replyingTo;
    final second = replyingTo2;
    return Container(
      color: colorScheme.surfaceContainerHighest,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: editing || first == null
          ? _row(
              context,
              ref,
              colorScheme,
              icon: editing ? Icons.edit : Icons.reply,
              editingLabel: editing ? strings.chatEditingLabel : null,
              target: null,
              onClose: onCancel,
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _row(
                  context,
                  ref,
                  colorScheme,
                  icon: Icons.reply,
                  target: first,
                  onClose: second == null
                      ? onCancel
                      : () => onRemoveReply?.call(first: true),
                ),
                if (second != null)
                  _row(
                    context,
                    ref,
                    colorScheme,
                    icon: Icons.reply,
                    target: second,
                    onClose: () => onRemoveReply?.call(first: false),
                  ),
              ],
            ),
    );
  }

  Widget _row(
    BuildContext context,
    WidgetRef ref,
    ColorScheme colorScheme, {
    required IconData icon,
    required VoidCallback onClose,
    Message? target,
    String? editingLabel,
  }) {
    final thumbnail = target != null
        ? _replyPreviewThumbnail(context, target)
        : null;
    return Row(
      children: [
        Icon(icon, size: 18, color: colorScheme.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(
          child: editingLabel != null
              ? Text(
                  editingLabel,
                  style: TextStyle(color: colorScheme.onSurfaceVariant),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      strings.chatReplyingToLabel(_targetLabel(ref, target)),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      target != null
                          ? _replySnippetLabel(target, vocabulary)
                          : '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colorScheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
        ),
        if (thumbnail != null) ...[const SizedBox(width: 4), thumbnail],
        IconButton(icon: const Icon(Icons.close, size: 18), onPressed: onClose),
      ],
    );
  }
}

/// メッセージ一覧の日付区切り。その日最初のメッセージの直上に、画面中央の
/// 丸みを帯びたラベルとして表示する。LINE等の「今日」「昨日」のような相対
/// 表記ではなく、常に絶対日付（yyyy/mm/dd）で表す。
class _DateSeparator extends StatelessWidget {
  const _DateSeparator({
    required this.date,
    required this.locale,
    required this.uiStyle,
  });

  final DateTime date;
  final AppLocale locale;
  final AppUiStyle uiStyle;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final text = Text(
      formatMessageDate(date, locale),
      style: TextStyle(
        fontSize: 12,
        color: _foreground(context, colorScheme),
        fontWeight: uiStyle == AppUiStyle.gekiga ? FontWeight.w900 : null,
        letterSpacing: uiStyle == AppUiStyle.gekiga ? 1.2 : null,
      ),
    );

    final pill = switch (uiStyle) {
      AppUiStyle.glass => GlassSurface(
        variant: GlassVariant.card,
        borderRadius: BorderRadius.circular(999),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: text,
      ),
      AppUiStyle.block || AppUiStyle.chalk => Padding(
        padding: const EdgeInsets.only(right: 3, bottom: 3),
        child: blockMaterialBox(
          context,
          radius: 999,
          color: colorScheme.primary,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: text,
          ),
        ),
      ),
      AppUiStyle.kinari => KinariInset(
        color: colorScheme.primary,
        radius: 999,
        depth: 2.2,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: text,
      ),
      // 劇画は、他の劇画の部品と同じギザギザの太枠の箱にする。枠の太さの基準は、
      // 小さな部品なので、文字の高さに近い固定値にして、太くなり過ぎないようにする。
      AppUiStyle.gekiga => GekigaRectBox(
        seed: date.day,
        thicknessBase: 28,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: text,
        ),
      ),
      AppUiStyle.slant => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        decoration: slantDecoration(color: colorScheme.primary),
        child: text,
      ),
      AppUiStyle.flat => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: appBoxDecoration(
          context,
          color: colorScheme.primary,
          borderRadius: BorderRadius.circular(999),
        ),
        child: text,
      ),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Center(child: pill),
    );
  }

  Color _foreground(BuildContext context, ColorScheme colorScheme) =>
      switch (uiStyle) {
        AppUiStyle.gekiga => gekigaTextColor(context),
        // 選択状態を持たないため常時同じ色にする（アクセントカラーは使わない）。
        AppUiStyle.glass => colorScheme.onSurfaceVariant,
        AppUiStyle.flat ||
        AppUiStyle.slant ||
        AppUiStyle.kinari ||
        AppUiStyle.chalk ||
        AppUiStyle.block => colorScheme.onPrimary,
      };
}

/// メッセージ1件分の表示。設定（[ChatLayoutStyle]、設定＞アプリケーションから
/// 変更可能）に応じて2つの見た目を切り替える。この設定は自分の端末での表示
/// にのみ影響し、相手の語らいの見え方には影響しない。
///
/// - [ChatLayoutStyle.sideBySide]（既定）: 自分は右寄せ・相手は左寄せ。
///   自分のアイコンは表示しない。一対（1対1）では相手のアイコン・呼び名も
///   表示しない（広場では引き続き表示する）。
/// - [ChatLayoutStyle.allLeft]: 自分・相手ともに左寄せで、常にアイコン・
///   呼び名を表示する。
///
/// どちらのスタイルでも、誰か（送信者以外）が既読にした場合は吹き出しの角に
/// チェックマークを表示する（自分のメッセージは左下、相手のメッセージは
/// 右下）。タップすると既読者一覧がポップアップで出る。
/// 返信引用プレビューのラベル文言。ぺったんは技術的な`content`
/// （スタンプ名、コードのように見える）をそのまま出さず、固定の用語
/// （[Vocabulary.sticker]）に置き換える（2026-08-13追加）。
/// [showStickerPickerPopup]のアンカー矩形を、与えられた[context]が属する
/// ウィジェットの画面上の位置・サイズから計算する（2026-08-14追加）。
/// 送信アイコン（永続的な`GlobalKey`経由）・メッセージ上のぺったんタップ
/// （タップ時点の`BuildContext`をそのまま利用）の両方から共通で使う。
Rect _anchorRectFromContext(BuildContext context) {
  final box = context.findRenderObject()! as RenderBox;
  return box.localToGlobal(Offset.zero) & box.size;
}

/// 実際に塗る背景色（[background]）の明るさから、読める文字色を判定する
/// （2026-09-26追加）。固定の`onPrimary`/`onSurface`だけに頼ると、ユーザーが
/// 選んだアクセントカラーの明暗次第ではコントラスト不足になり得る為、
/// 実際に合成される色の輝度から都度判定する。
///
/// アクセントカラーは半透明を許容する仕様（`lib/utils/color_hex.dart`の
/// `RRGGBBAA`形式、既定値`kDefaultAccentColor`自体がアルファ`0xCC`）の為、
/// [background]をそのまま`estimateBrightnessForColor`（透明度を無視しRGBの
/// 生値だけで判定する）に渡すと、実際にチャット背景[surfaceBase]へ合成された
/// 後の見た目の明るさとズレる（2026-09-26発覚: 濃いアクセントカラーの吹き
/// 出しで黒文字がかみ合わない不具合の原因）。判定直前に[surfaceBase]へ
/// 合成してから明るさを見る（[background]が不透明ならそのままの値になる）。
Color _readableTextColorOn(Color background, Color surfaceBase) =>
    readableTextColorOn(background, surfaceBase);

String _replySnippetLabel(Message target, Vocabulary? vocabulary) {
  if (target.contentType == 'sticker') {
    return vocabulary?.sticker ?? 'ぺったん';
  }
  return messageSnippetOf(target.content);
}

/// 返信引用プレビューの右隣に添える小さいサムネイル（32x32）。
/// ぺったん・画像・動画とも実際のサムネイルを表示する（動画は`_VideoThumbnail`
/// の正方形モードを流用、2026-08-14。画面内に同時に見える「動画への返信」は
/// 多くても数件程度で、`_VideoThumbnail`自体がController初期化・破棄を
/// 完結させる作りの為、本文側の動画表示と比べて追加コストは無い）。
/// それ以外のcontentTypeではnullを返す。
Widget? _replyPreviewThumbnail(BuildContext context, Message target) {
  const size = 32.0;
  switch (target.contentType) {
    case 'sticker':
      final url = target.stickerData?.stickerUrl;
      if (url == null) return null;
      return StickerImage(
        url,
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      );
    case 'image':
      final url = target.fileMetadata?.url;
      if (url == null) return null;
      return appClipRRect(
        context,
        borderRadius: BorderRadius.circular(4),
        child: StickerImage(
          url,
          coverBox: const Size.square(size),
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => const SizedBox.shrink(),
        ),
      );
    case 'video':
      final url = target.fileMetadata?.url;
      if (url == null) return null;
      // video_playerはiOS/Android/Web/macOSのみ対応（Linux/Windowsは
      // 非対応、技術仕様書5.8参照）。メッセージ本文側の動画表示
      // （`_attachmentContent`）と同じ判定式。
      final supportsInAppPlayback =
          kIsWeb || !(Platform.isWindows || Platform.isLinux);
      return VideoThumbnail(
        // 重い動画は軽い版から先頭のコマを取る（2026-11-08）。
        url: target.fileMetadata?.playbackUrl ?? url,
        canLoad: supportsInAppPlayback,
        size: size,
        thumbnailUrl: target.fileMetadata?.thumbnailUrl,
      );
    case 'multi':
      // 複数添付は先頭のメディアをサムネイルにする（2026-10-16）。
      final first = target.attachments.where((a) => a.isMedia).firstOrNull;
      if (first == null) return null;
      final thumbUrl = first.isVideo ? first.thumbnailUrl : first.url;
      if (thumbUrl == null) return null;
      return appClipRRect(
        context,
        borderRadius: BorderRadius.circular(4),
        child: StickerImage(
          thumbUrl,
          coverBox: const Size.square(size),
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => const SizedBox.shrink(),
        ),
      );
    default:
      return null;
  }
}

/// ピン留めポップアップ（[_ChatScreenState._openPinnedMessagesPopup]）の中身。
/// `showMenu`の1つの`PopupMenuItem`にまるごと収めるStatefulWidgetにして、
/// ×タップでの解除時（[_PinnedMessagesPopupContentState._handleUnpin]）に
/// ポップアップを閉じずローカルの一覧だけを更新出来るようにする（2026-08-30
/// 追加）。カード本体タップ時は`Navigator.pop(id)`で値を返し、呼び出し元
/// （`_openPinnedMessagesPopup`）が従来通り[_ChatScreenState._jumpToMessage]
/// でジャンプする。
class _PinnedMessagesPopupContent extends StatefulWidget {
  const _PinnedMessagesPopupContent({
    required this.initialEntries,
    required this.strings,
    required this.vocabulary,
    required this.timeFormat,
    required this.conversationId,
    required this.uiStyle,
    required this.onUnpinMessage,
  });

  final List<({String id, Message message})> initialEntries;
  final Strings strings;
  final Vocabulary? vocabulary;
  final MessageTimeFormat timeFormat;
  final String? conversationId;
  final AppUiStyle uiStyle;
  final void Function(String messageId)? onUnpinMessage;

  @override
  State<_PinnedMessagesPopupContent> createState() =>
      _PinnedMessagesPopupContentState();
}

class _PinnedMessagesPopupContentState
    extends State<_PinnedMessagesPopupContent> {
  late final List<({String id, Message message})> _entries = List.of(
    widget.initialEntries,
  );

  void _handleUnpin(String messageId) {
    widget.onUnpinMessage?.call(messageId);
    setState(() => _entries.removeWhere((e) => e.id == messageId));
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final foreground = popupCardForeground(context, brightness, widget.uiStyle);

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.push_pin, size: 16, color: foreground),
            const SizedBox(width: 6),
            Text(
              widget.strings.chatPinnedMessagesTooltip,
              style: TextStyle(color: foreground, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_entries.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              widget.strings.chatPinnedMessagesEmpty,
              style: TextStyle(color: foreground),
            ),
          )
        else
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 400),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final entry in _entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _PinnedMessageCard(
                        message: entry.message,
                        conversationId: widget.conversationId,
                        vocabulary: widget.vocabulary,
                        timeFormat: widget.timeFormat,
                        uiStyle: widget.uiStyle,
                        onTap: () => Navigator.of(context).pop(entry.id),
                        onClose: widget.onUnpinMessage == null
                            ? null
                            : () => _handleUnpin(entry.id),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );

    final padded = Padding(padding: const EdgeInsets.all(12), child: content);

    return SizedBox(
      width: 300,
      child: Container(
        decoration: widget.uiStyle == AppUiStyle.kinari
            // 紙肌は、へこんだ面（既読のポップアップと同じ）。
            ? popupCardDecoration(context, brightness, widget.uiStyle)
            : appBoxDecoration(
                context,
                color: popupCardBackground(brightness, widget.uiStyle),
                border: Border.all(
                  color: popupCardBorder(brightness, widget.uiStyle),
                ),
                borderRadius: BorderRadius.circular(16),
              ),
        child: padded,
      ),
    );
  }
}

/// ピン留めポップアップの1件分のカード（2026-08-30追加）。カード本体タップ
/// でジャンプ、右上の×タップでピン留め解除（`onClose`がnullなら×自体を
/// 表示しない、既存の「nullなら機能自体を出さない」規約に合わせる）。
class _PinnedMessageCard extends StatelessWidget {
  const _PinnedMessageCard({
    required this.message,
    required this.conversationId,
    required this.vocabulary,
    required this.timeFormat,
    required this.uiStyle,
    required this.onTap,
    required this.onClose,
  });

  final Message message;
  final String? conversationId;
  final Vocabulary? vocabulary;
  final MessageTimeFormat timeFormat;
  final AppUiStyle uiStyle;
  final VoidCallback onTap;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final isGlass = uiStyle == AppUiStyle.glass;
    final brightness = Theme.of(context).brightness;
    final foreground = popupCardForeground(context, brightness, uiStyle);
    final sentAt = message.sentAt?.toDate();

    final body = Padding(
      padding: EdgeInsets.fromLTRB(10, 10, onClose != null ? 32 : 10, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SenderAvatar(
            userId: message.senderId,
            rhingSeed: message.senderRhingSeed ?? message.botName,
            botIconUrl: message.botIconUrl,
            assistantOwnerId: message.assistantOwnerId,
            conversationId: conversationId,
            uiStyle: uiStyle,
            size: 32,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: _SenderName(
                        userId: message.senderId,
                        rhingSeed: message.senderRhingSeed,
                        botName: message.botName,
                        assistantOwnerId: message.assistantOwnerId,
                        conversationId: conversationId,
                        color: foreground,
                      ),
                    ),
                    if (sentAt != null) ...[
                      const SizedBox(width: 6),
                      Text(
                        formatMessageTime(sentAt, timeFormat),
                        style: TextStyle(
                          fontSize: 11,
                          color: foreground.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Flexible(
                      child: Text(
                        _replySnippetLabel(message, vocabulary),
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: foreground),
                      ),
                    ),
                    if (_replyPreviewThumbnail(context, message)
                        case final thumbnail?) ...[
                      const SizedBox(width: 8),
                      thumbnail,
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final card = isGlass
        ? GlassSurface(
            variant: GlassVariant.card,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              customBorder: appInkShape(context, BorderRadius.circular(12)),
              borderRadius: BorderRadius.circular(12),
              onTap: onTap,
              child: body,
            ),
          )
        : Material(
            color: foreground.withValues(alpha: 0.08),
            shape: appRoundShape(context, BorderRadius.circular(12)),
            child: InkWell(
              customBorder: appInkShape(context, BorderRadius.circular(12)),
              borderRadius: BorderRadius.circular(12),
              onTap: onTap,
              child: body,
            ),
          );

    if (onClose == null) return card;

    return Stack(
      children: [
        card,
        Positioned(
          top: 4,
          right: 4,
          child: InkWell(
            customBorder: appCircle(context),
            onTap: onClose,
            child: Container(
              width: 22,
              height: 22,
              decoration: appBoxDecoration(
                context,
                shape: BoxShape.circle,
                color: foreground.withValues(alpha: 0.15),
              ),
              child: Icon(Icons.close, size: 14, color: foreground),
            ),
          ),
        ),
      ],
    );
  }
}

/// 読み込み中の骨組みで並べる、決まった形のメッセージ。古い順で、値は（自分の発言か、
/// 行ごとの文字数）。中身は見えず、吹き出しの大きさを決める為だけに使う。
const _kSkeletonShapes = <(bool, List<int>)>[
  (false, [12]),
  (false, [18, 9]),
  (true, [7]),
  (false, [5]),
  (true, [16, 16, 6]),
  (true, [10]),
  (false, [14, 11]),
  (true, [4]),
];

/// 骨組みの送信者。住人ではないので、名前やアイコンを読みに行かない。
const _kSkeletonSenderId = '${kSystemSenderPrefix}skeleton';

/// 骨組みの[index]番目（新しい側が0）のメッセージと、自分の発言かどうか。
@visibleForTesting
({Message message, bool isMine}) chatSkeletonMessage(int index) {
  final (isMine, lines) =
      _kSkeletonShapes[_kSkeletonShapes.length -
          1 -
          index % _kSkeletonShapes.length];
  return (
    isMine: isMine,
    message: Message(
      messageId: 'skeleton-$index',
      conversationId: 'skeleton',
      conversationType: 'dm',
      senderId: _kSkeletonSenderId,
      botName: 'M' * 6,
      content: [for (final n in lines) 'M' * n].join('\n'),
      contentType: 'text',
    ),
  );
}

/// メッセージの読み込み中の骨組み（2026-12-25）。本物の行（[_MessageRow]）を、本物の一覧と
/// 同じ余白で下から積み、[Skeletonized]で吹き出し・アイコン・文字の位置だけを写す。
/// 読み込みが速い時にちらつかないよう、少し待ってから出す。
class _ChatMessagesSkeleton extends StatefulWidget {
  const _ChatMessagesSkeleton({
    required this.topInset,
    required this.bottomInset,
    required this.colorScheme,
    required this.floatingShadow,
    required this.uiStyle,
    required this.layoutStyle,
    required this.isDm,
    required this.forceShowSenderInfo,
    required this.timeFormat,
  });

  /// 出すまでの待ち時間。ログイン中の骨組みと同じ。
  static const delay = Duration(milliseconds: 300);

  final double topInset;
  final double bottomInset;
  final ColorScheme colorScheme;
  final List<BoxShadow> floatingShadow;
  final AppUiStyle uiStyle;
  final ChatLayoutStyle layoutStyle;
  final bool isDm;
  final bool forceShowSenderInfo;
  final MessageTimeFormat timeFormat;

  @override
  State<_ChatMessagesSkeleton> createState() => _ChatMessagesSkeletonState();
}

class _ChatMessagesSkeletonState extends State<_ChatMessagesSkeleton> {
  Timer? _timer;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(_ChatMessagesSkeleton.delay, () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Widget _row(int index) {
    final (:message, :isMine) = chatSkeletonMessage(index);
    return _MessageRow(
      message: message,
      isMe: isMine,
      currentUserId: _kSkeletonSenderId,
      timeLabel: formatMessageTime(DateTime(2000), widget.timeFormat),
      colorScheme: widget.colorScheme,
      floatingShadow: widget.floatingShadow,
      uiStyle: widget.uiStyle,
      readReceiptsEnabled: false,
      layoutStyle: widget.layoutStyle,
      isDm: widget.isDm,
      forceShowSenderInfo: widget.forceShowSenderInfo,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();
    // 画面が埋まる件数。1行の吹き出しの高さより、少なめに見積もる。
    final count = (MediaQuery.sizeOf(context).height / 48).ceil();
    final bottomInset = widget.bottomInset;
    // 上部バーの裏には、棒を出さない。
    return Padding(
      padding: EdgeInsets.only(top: widget.topInset),
      child: ClipRect(
        child: Skeletonized(
          color:
              gekigaBackgroundInk(context) ??
              Theme.of(context).colorScheme.onSurface,
          squareShapes: widget.uiStyle == AppUiStyle.gekiga,
          child: SingleChildScrollView(
            reverse: true,
            primary: false,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              12,
              12,
              12,
              12 +
                  bottomInset +
                  (bottomInset > 24 ? ChatEdgeFade.defaultBoxFade : 0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [for (var i = count - 1; i >= 0; i--) _row(i)],
            ),
          ),
        ),
      ),
    );
  }
}

class _MessageRow extends ConsumerWidget {
  const _MessageRow({
    this.customEmojis = const {},
    this.onTapCustomEmoji,
    required this.message,
    required this.isMe,
    required this.currentUserId,
    required this.timeLabel,
    required this.colorScheme,
    required this.floatingShadow,
    this.uiStyle = AppUiStyle.flat,
    required this.readReceiptsEnabled,
    this.readReceiptsCountOnly = false,
    required this.layoutStyle,
    required this.isDm,
    this.forceShowSenderInfo = false,
    this.conversationId,
    this.roomId,
    this.onSenderTap,
    this.senderNameColorResolver,
    this.mentionRoleColors = const {},
    this.mentionCandidates = const [],
    this.blurSenderInfo = false,
    this.selecting = false,
    this.selected = false,
    this.canSelect = false,
    this.onEnterSelection,
    this.onEnterScreenshotSelection,
    this.onEnterSummarySelection,
    this.textCopySelecting = false,
    this.onEnterTextCopy,
    this.partialCopyController,
    this.onCopyPartialSelection,
    this.onCopyMessage,
    this.onToggleSelected,
    this.messagesById = const {},
    this.mediaMessages = const [],
    this.onReply,
    this.onEdit,
    this.onUnsend,
    this.onSetReaction,
    this.pinnedMessageIds = const [],
    this.onPinMessage,
    this.onUnpinMessage,
    this.onJumpToReply,
    this.onSendSticker,
    this.stickerButtonKey,
    this.onOpenStickerDock,
    this.highlighted = false,
    this.timeFormat = MessageTimeFormat.h24,
    this.onDeclineAccountDeletionNotice,
    this.onDeleteAfterAccountDeletion,
    this.vocabulary,
    this.onAddToAlbum,
    this.onReportMessage,
    this.onOpenCalendarEvent,
    this.onOpenScheduleCoordination,
    this.onOpenPoll,
    this.pollConversationId,
    this.pollRoomId,
    this.onOpenNote,
    super.key,
  });

  final Message message;
  final bool isMe;
  final String currentUserId;
  final String? timeLabel;
  final ColorScheme colorScheme;
  final List<BoxShadow> floatingShadow;

  /// メッセージ画面の見た目スタイル（2026-07-29追加）。[AppUiStyle.gekiga]の
  /// 間、吹き出し・アイコンを手描き風のギザギザ表示に切り替える。
  final AppUiStyle uiStyle;
  final bool readReceiptsEnabled;
  final bool readReceiptsCountOnly;
  final ChatLayoutStyle layoutStyle;
  final bool isDm;
  final bool forceShowSenderInfo;

  /// このメッセージが属する会話（一対のdmId・広場のgroupId）。会話毎に
  /// 使うプロフィールカード（2026-07-29追加）を反映して送信者名・アイコンを
  /// 表示する為に[_SenderName]/[_SenderAvatar]へ伝播する。
  final String? conversationId;

  /// このメッセージが属する寄合（[ChatScreen.roomId]）。ノート作成通知
  /// メッセージの表示タイトルをライブ購読する際に使う
  /// （`_noteCreatedNoticeContent`参照、2026-09-07追加）。
  final String? roomId;

  final void Function(String userId)? onSenderTap;
  final Color? Function(String userId)? senderNameColorResolver;
  final Map<String, Color?> mentionRoleColors;

  /// 宛先（メンバー）のラベル→ユーザーIDの対応。宛先のロールの色のハイライトに使う
  /// （2026-11-16）。
  final List<MentionCandidate> mentionCandidates;

  /// trueなら送信者のアイコン・呼び名をぼかして表示する（2026-08-09追加）。
  /// スクリーンショット機能でオフスクリーンに組み立てる複製行専用のオプション
  /// で、通常の画面表示（オンスクリーンの一覧）では常にfalseのまま渡される。
  final bool blurSenderInfo;

  /// 削除用の複数選択モード、又はスクリーンショット用の範囲選択モード
  /// （[onEnterScreenshotSelection]参照）中かどうか（[ChatScreen.onHideMessages]
  /// が渡されている場合のみ長押しで入れる）。
  final bool selecting;
  final bool selected;
  final bool canSelect;
  final void Function(String messageId)? onEnterSelection;

  /// スクリーンショット用の範囲選択モードに入る（[onEnterSelection]とは
  /// 別モード、2026-08-09追加）。
  final void Function(String messageId)? onEnterScreenshotSelection;

  /// 要約用の範囲選択モードに入る。管理者でなければnull（2026-12-25追加）。
  final void Function(String messageId)? onEnterSummarySelection;

  /// このメッセージが部分コピー用の文言選択モード中かどうか（2026-08-09
  /// 追加）。削除・スクリーンショットと違い1件だけが対象になる。
  final bool textCopySelecting;

  /// 部分コピー用の文言選択モードに入る（長押しメニューの「部分コピー」
  /// から呼ばれる）。本文（[Message.content]）を合わせて渡し、呼び出し先で
  /// [partialCopyController]へ即座に設定出来るようにする（2026-08-24、
  /// メッセージIDのみだったシグネチャを拡張）。
  final void Function(String messageId, String content)? onEnterTextCopy;

  /// [textCopySelecting]中、本文を表示・選択させる読み取り専用`TextField`
  /// 用のコントローラ（2026-08-24、`SelectionArea`＋`GlobalKey`から変更。
  /// `TextEditingController`は通常のオブジェクトなので、入った直後の全文
  /// 選択は呼び出し元が`text`/`selection`を直接設定するだけで済む）。
  final LinkifiedEditingController? partialCopyController;

  /// 部分コピーモード中に選択済みの文字列をコピーしてモードを終了する
  /// （Ctrl+C・選択ツールバーの「コピー」双方から呼ぶ、2026-08-09追加）。
  final VoidCallback? onCopyPartialSelection;

  /// 長押しメニューの「コピー」。選択操作を挟先ず、メッセージ本文全体を
  /// 即座にクリップボードへコピーする（2026-08-09追加）。
  final void Function(Message message)? onCopyMessage;

  /// 寄合単位の共有アルバムへの登録を開始する（2026-08-30追加）。
  /// nullなら（会話種別がお知らせ画面等でroomId未確定の場合）メニュー
  /// 項目自体を出さない。
  final void Function(Message message)? onAddToAlbum;

  /// 他の住人のメッセージを通報する（2026-11-22追加）。`onAddToAlbum`と同じく、
  /// 会話が確定していない画面（お知らせ等）ではnullで、メニュー項目自体を出さない。
  final void Function(Message message)? onReportMessage;

  /// 予定追加通知メッセージ（`contentType: 'calendarEventCreated'`）をタップ
  /// した際に呼ぶ（2026-09-04追加）。`onAddToAlbum`と同じくnullなら
  /// （roomId未確定の場合）通知バブル自体のタップを無効化する。
  final void Function(Message message)? onOpenCalendarEvent;

  /// 日程調整開始通知メッセージ（`contentType: 'scheduleCoordinationCreated'`）
  /// をタップした際に呼ぶ（2026-09-05追加）。`onOpenCalendarEvent`と同じ
  /// 条件でのみ渡される。
  final void Function(Message message)? onOpenScheduleCoordination;

  /// 投票開始通知メッセージ（`contentType: 'pollCreated'`）をタップした際に
  /// 呼ぶ（2026-09-06追加）。`onOpenCalendarEvent`と同じ条件でのみ渡される。
  final void Function(Message message)? onOpenPoll;

  /// 投票の埋め込みカード（`PollMessageCard`）が投票を購読・投票するための会話id・
  /// 寄合id（2026-11-07）。どちらかがnullなら従来の通知カードだけを出す。
  final String? pollConversationId;
  final String? pollRoomId;

  /// ノート作成通知メッセージ（`contentType: 'noteCreated'`）をタップした際に
  /// 呼ぶ（2026-09-06追加）。`onOpenCalendarEvent`と同じ条件でのみ渡される。
  final void Function(Message message)? onOpenNote;
  final void Function(String messageId)? onToggleSelected;

  /// 現在ロード済みの（最新50件の）メッセージ一覧。返信先の引用プレビューを
  /// 最新の内容で表示する為のルックアップに使う（見つからない場合は
  /// [Message.replyToSnippet]等の非正規化フィールドにフォールバックする）。
  final Map<String, Message> messagesById;

  /// 現在ロード済みのメッセージのうち、画像/動画のみを古い順に並べたもの。
  /// 画像/動画の拡大表示（`_MediaViewerScreen`）で、前後スワイプ・矢印キー
  /// ナビゲーション対象の一覧として使う（`_attachmentContent`参照、
  /// 2026-08-14追加）。
  final List<Message> mediaMessages;

  final void Function(Message message)? onReply;

  /// nullなら編集メニュー自体を出さない（自分の投稿でも[ChatScreen.onEditMessage]
  /// が渡されていない、又は対象がテキストメッセージでない場合）。
  final void Function(Message message)? onEdit;

  /// nullなら送信取り消しメニュー自体を出さない。
  final void Function(String messageId)? onUnsend;

  /// nullならリアクション機能自体を出さない。
  final void Function(String messageId, List<String> emojis)? onSetReaction;

  /// この広場の絵文字（名前→パス）。リアクションの絵文字ピッカーと表示に使う（2026-12-02）。
  final Map<String, String> customEmojis;

  /// 本文の広場のカスタム絵文字をタップした時（名前・パス、2026-12-03）。ポップアップを開く。
  final void Function(String name, String path)? onTapCustomEmoji;

  /// ピン留めされたメッセージidの一覧（[ChatScreen.pinnedMessageIds]）。
  /// 長押しメニューの「ピン留め」/「ピン留め解除」表示切り替えに使う。
  final List<String> pinnedMessageIds;

  /// nullならピン留め機能自体を出さない。
  final void Function(String messageId)? onPinMessage;
  final void Function(String messageId)? onUnpinMessage;

  /// 返信を含んだメッセージをタップした時に、返信先メッセージへジャンプする。
  /// [messagesById]に返信先が無い（直近50件のロード範囲外）場合は、
  /// 呼び出し先（`_ChatScreenState._jumpToMessage`）が
  /// [ChatScreen.onFetchMessagesAround]で取得してからジャンプする。
  final void Function(String targetId, String fromMessageId)? onJumpToReply;

  /// 他人が送信済みのぺったんをタップし、自分も所持しているぺったんだった
  /// 場合にそのぺったんから選び直して送信する導線で使う（[_stickerContent]
  /// 参照、2026-08-14追加）。nullなら送信機能自体を出さない
  /// （[ChatScreen.onSendSticker]がnullの読み取り専用画面等）。
  final Future<void> Function(Sticker sticker)? onSendSticker;

  /// 送信用の専用ぺったんアイコン（`_ChatScreenState._stickerButtonKey`）の
  /// `GlobalKey`。所持ぺったんタップ時に開くポップアップの座標を、送信
  /// アイコンクリック時（[ChatScreen]の`_openStickerPicker`）と完全に
  /// 一致させる為、`_handleStickerTap`のアンカー計算にそのまま使う
  /// （2026-08-14追加）。送信アイコン自体が無い画面ではnull（その場合は
  /// ボトムシートにフォールバックする）。
  final GlobalKey? stickerButtonKey;

  /// モバイル幅で所持ぺったんをタップした時に、指定ぺったんでぺったんドックを
  /// 開く（[ChatScreen]の`_setStickerDockStage`、2026-10-29）。
  final void Function(String packId)? onOpenStickerDock;

  /// 返信先ジャンプ直後、対象メッセージだと分かるよう一瞬背景を強調する。
  final bool highlighted;

  /// contentType='call'（通話サマリー）の開始時刻表示に使う時刻表示形式。
  final MessageTimeFormat timeFormat;

  /// contentType='accountDeleted'通知への「いいえ」。DMのみ渡される。
  final Future<void> Function(String messageId)? onDeclineAccountDeletionNotice;

  /// contentType='accountDeleted'通知への「はい」（確認ダイアログの上で
  /// 呼ばれる）。DMのみ渡される。
  final Future<void> Function()? onDeleteAfterAccountDeletion;

  /// 返信引用プレビュー内のぺったん固定文言（[Vocabulary.sticker]）に使う。
  /// nullの場合は標準の用語（「ぺったん」）にフォールバックする
  /// （2026-08-13追加。テストの素朴な`ChatScreen`構築や`onSendSticker`が
  /// nullの読み取り専用画面等、`vocabularyProvider`の購読自体を避けたい
  /// 呼び出し元向けに、呼び出し元（`_ChatScreenState.build`）で計算済みの
  /// 値を渡してもらう設計にしている）。
  final Vocabulary? vocabulary;

  /// チェックマークバッジ（[badgeContext]）の真下から伸びる形でポップアップを
  /// 表示する。画面全体をグレーアウトしないよう、barrierColorは透明にする
  /// （ダイアログのような背景の暗転はしない、メニューに近い見た目）。
  /// バッジより下の余白が足りない場合（画面下の方のメッセージ）は、途中で
  /// 途切れないようバッジの上に伸びる形に切り替える。
  void _showReadReceiptPopup(
    BuildContext context,
    BuildContext badgeContext,
    List<MessageReadReceipt> readers,
    Strings strings,
  ) {
    final badgeBox = badgeContext.findRenderObject()! as RenderBox;
    final badgeRect = badgeBox.localToGlobal(Offset.zero) & badgeBox.size;
    const width = 240.0;
    const minPopupSpace = 160.0;

    showPreservedGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: '',
      barrierColor: Colors.transparent,
      transitionDuration: popSlideDuration,
      transitionBuilder: (context, animation, secondaryAnimation, child) =>
          buildDialogTransition(animation, child),
      pageBuilder: (context, animation, secondaryAnimation) {
        final screenSize = MediaQuery.sizeOf(context);
        final left = badgeRect.left.clamp(8.0, screenSize.width - width - 8.0);
        final spaceBelow = screenSize.height - badgeRect.bottom;
        final showAbove =
            spaceBelow < minPopupSpace && badgeRect.top > spaceBelow;
        final top = showAbove ? null : badgeRect.bottom + 4;
        final bottom = showAbove ? screenSize.height - badgeRect.top + 4 : null;
        final maxHeight = showAbove
            ? badgeRect.top - 24
            : screenSize.height - badgeRect.bottom - 24;
        return Stack(
          children: [
            Positioned(
              left: left,
              top: top,
              bottom: bottom,
              child: _FloatingPopupSurface(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: width,
                    maxHeight: maxHeight,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Flexible(
                        child: ListView.builder(
                          shrinkWrap: true,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount: readers.length,
                          itemBuilder: (context, index) {
                            final reader = readers[index];
                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 6,
                              ),
                              child: Row(
                                children: [
                                  // 各デザインの作りで描く（2026-12-11、ユーザー指示）。以前は
                                  // 劇画の枠だけで、版画・ガラス・紙肌・チョークは既定の円だった。
                                  // メッセージ画面の送信者アイコンと同じ`MemberAvatar`を使う。
                                  MemberAvatar(
                                    userId: reader.userId,
                                    rhingSeed: null,
                                    conversationId: conversationId,
                                    size: 48,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _SenderName(
                                      userId: reader.userId,
                                      rhingSeed: null,
                                      conversationId: conversationId,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// リアクション一覧ポップアップ。[emoji]を付けた人だけを並べる（2026-12-07変更、
  /// 以前は全ての絵文字をまとめて出していた）。チップの長押し・右クリックで開く。
  /// [_showReadReceiptPopup]と同じ位置決め・見た目のパターンを踏襲する
  /// （2026-08-05追加）。自分の行（`entry.key == currentUserId`）にのみ
  /// ゴミ箱ボタンを出し、押すと自分のリアクションを取り消してポップアップ
  /// を閉じる（一覧は静的表示の為、既読ポップアップと同様に取り消し後は
  /// 再度タップして開き直す想定）。
  void _showReactionListPopup(
    BuildContext context,
    BuildContext chipContext,
    Strings strings,
    String emoji,
  ) {
    final chipBox = chipContext.findRenderObject()! as RenderBox;
    final chipRect = chipBox.localToGlobal(Offset.zero) & chipBox.size;
    const width = 240.0;
    const minPopupSpace = 160.0;
    final reactors = reactorsOf(message.reactions, emoji);

    showPreservedGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: '',
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 150),
      pageBuilder: (context, animation, secondaryAnimation) {
        final screenSize = MediaQuery.sizeOf(context);
        final left = chipRect.left.clamp(8.0, screenSize.width - width - 8.0);
        final spaceBelow = screenSize.height - chipRect.bottom;
        final showAbove =
            spaceBelow < minPopupSpace && chipRect.top > spaceBelow;
        final top = showAbove ? null : chipRect.bottom + 4;
        final bottom = showAbove ? screenSize.height - chipRect.top + 4 : null;
        final maxHeight = showAbove
            ? chipRect.top - 24
            : screenSize.height - chipRect.bottom - 24;
        return Stack(
          children: [
            Positioned(
              left: left,
              top: top,
              bottom: bottom,
              child: Material(
                color: colorScheme.surface,
                elevation: appElevation(context, 8),
                shape: isKinariTheme(context)
                    ? KinariInsetBorder(borderRadius: BorderRadius.circular(16))
                    : appShape(context, 16),
                clipBehavior: Clip.antiAlias,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: width,
                    maxHeight: maxHeight,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                        child: Text(
                          strings.reactionListPopupTitle,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Flexible(
                        child: ListView.builder(
                          shrinkWrap: true,
                          padding: const EdgeInsets.only(bottom: 8),
                          itemCount: reactors.length,
                          itemBuilder: (context, index) {
                            final userId = reactors[index];
                            final isMine = userId == currentUserId;
                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 6,
                              ),
                              child: Row(
                                children: [
                                  _SenderAvatar(
                                    userId: userId,
                                    rhingSeed: null,
                                    conversationId: conversationId,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _SenderName(
                                      userId: userId,
                                      rhingSeed: null,
                                      conversationId: conversationId,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  _ReactionGlyph(
                                    emoji: emoji,
                                    customEmojis: customEmojis,
                                    size: 16,
                                  ),
                                  if (isMine)
                                    IconButton(
                                      icon: const Icon(Icons.close, size: 20),
                                      onPressed: () {
                                        final mine =
                                            message.reactions[currentUserId] ??
                                            [];
                                        onSetReaction?.call(
                                          message.messageId,
                                          mine
                                              .where((e) => e != emoji)
                                              .toList(),
                                        );
                                        Navigator.of(context).pop();
                                      },
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    // 同じ人が複数回記録されることがある（既読は時刻付きで追記する為、読み直す・複数の端末で
    // 開くと別の要素になる）。人ごとに1件にして、最初の既読を残す（2026-11-16）。
    final recordedReaders = <MessageReadReceipt>[
      for (final entry in {
        for (final r in message.readBy.reversed)
          if (r.userId != message.senderId) r.userId: r,
      }.values.toList().reversed)
        entry,
    ];
    // 削除済みのアカウントは、既読の人数にも一覧にも出さない（2026-11-24）。住人の情報が
    // 無いと確定した人だけを外す。読み込み中の人は残す（✓の点滅を避ける）。
    final readers = withoutDeletedReaders(recordedReaders, (id) {
      final watched = ref.watch(watchedUserProvider(id));
      return watched.hasValue && watched.value == null;
    });
    // 一対（1対1）では、相手のメッセージに付く既読マークは「自分が相手の
    // メッセージを読んだか」を示すだけで意味が無いため非表示にする
    // （読み取り・記録自体はやめない。既読の記録をやめると、自分の
    // メッセージを相手が読んだかの追跡もできなくなってしまうため）。
    // 自分のメッセージには引き続き既読マークを表示し、相手が読んだかを
    // 追跡出来るようにする。広場（グループ）はこれまで通り両方に表示する。
    final showReadMark =
        readReceiptsEnabled && readers.isNotEmpty && !(isDm && !isMe);
    // 一対の自分のメッセージは、相手（1人しかいない）が読んだかどうかの
    // 有無だけ分かれば十分で、人数や「誰が読んだか」の一覧は意味を持たない
    // ため、✓のみを表示しタップしても何も起きないようにする。
    final isSimpleDmReadMark = isDm && isMe;
    // 広場の「人数のみ」表示は、✓と人数は出すが既読者の一覧は開かない（2026-11-14）。
    final isCountOnlyMark = readReceiptsCountOnly && !isDm;
    // sideBySideで自分のメッセージの時だけ右寄せ。それ以外
    // （sideBySideで相手、又はallLeftで自分・相手いずれも）は左寄せ。
    final alignRight = layoutStyle == ChatLayoutStyle.sideBySide && isMe;

    final isGekiga = uiStyle == AppUiStyle.gekiga;
    // 劇画スタイルはモノクロで白黒反転して自分/相手を描き分ける
    // （自分は白地に黒文字、相手は黒地に白文字、2026-07-29修正）。文字色は固定の
    // `onPrimary`/`onSurface`ではなく、実際に塗る色の輝度から[_readableTextColorOn]で
    // 都度判定する。
    // 2026-11-27: 背景から離した色にし、自分の塗りにはアクセントカラーを混ぜる
    // （[chatBubbleFill]）。以前は、自分も相手も固定の灰色で、背景とほとんど同じ色に
    // なる組み合わせが有り、吹き出しが見えにくく、自他の区別も付きにくかった。
    // 紙肌は、へこんだ面なので、離し具合を小さくする。劇画は、白黒の反転で描く。
    // 色は、テーマの色の役割（[AppearanceRoles]）から読む。無い時（劇画、テスト）だけ、
    // 背景色から作る。
    final bubbleStrength = uiStyle == AppUiStyle.kinari ? 0.5 : 1.0;
    final rolesPalette = AppearanceRoles.paletteOf(context);
    final bubbleFill = rolesPalette != null
        ? rolesPalette.bubbleFill(
            isMe: isMe,
            accent: colorScheme.primary,
            strength: bubbleStrength,
          )
        : chatBubbleFill(
            background: Theme.of(context).opaqueScaffoldBackground,
            accent: colorScheme.primary,
            isMe: isMe,
            strength: bubbleStrength,
          );
    // 吹き出し本体の枠線はアクセントカラーを自分/相手共通で使う（2026-09-26、
    // 塗りを自他共通にした代わりに枠で「DaiDaiらしさ」を出す）。カレンダー・
    // 予定調整・投票・ノート通知カード・画像/動画プレビュー・ファイル添付等、
    // 吹き出し本体以外のカードの枠線も、各カードのbuildメソッド側で同じ
    // アクセントカラーを使うよう揃えている（ガラスUIの`GlassSurface`縁の
    // 光彩と統一する為）。
    final bubbleAccentBorderColor = colorScheme.primary;
    // 自分の吹き出しは、アクセントそのもので塗るので、文字は、設定の「アクセント上の文字色」
    // （`colorScheme.onPrimary`）にする（2026-12-10）。相手は、塗りとの対比で黒か白を選ぶ。
    final onBubbleColor = switch (uiStyle) {
      AppUiStyle.gekiga => isMe ? Colors.black : Colors.white,
      _ =>
        isMe
            ? colorScheme.onPrimary
            : _readableTextColorOn(bubbleFill, colorScheme.surface),
    };
    // `@`メンション先の強調（2026-10-11）。個人宛・`@everyone`は全て同じ
    // 見た目にする（誰宛かで濃さを変えない）。フラット/ガラスはアクセント
    // カラーを背景の塗りに使い、文字色は背景の明るさから[_readableTextColorOn]
    // で決める（アクセントカラーを文字色には使わない方針）。劇画はモノクロの
    // 濃淡のみ。ロール宛（[mentionRoleColors]に含まれる`@…`）はハイライトを
    // 入れず、ロール自身の色を文字色にするだけ。
    Color? mentionBackground;
    Color? mentionColor;
    // 宛先ごとのハイライト（2026-11-16）。宛先のロールの色がある時だけ、そのメンションを
    // ロールの色で塗る（無ければ、下の見る人のアクセント）。劇画はモノクロのまま。
    final mentionLabelHighlights = <String, (Color, Color)>{};
    if (message.mentionLabels.isNotEmpty) {
      if (isGekiga) {
        mentionColor = isMe ? Colors.black : Colors.white;
        mentionBackground = mentionColor.withValues(alpha: 0.25);
      } else {
        // 語らい一覧の選択ブロック・通知カード（`talks_tab.dart`のガラス分岐）と
        // 同じ見た目にする。あれらはアクセントの不透明度45%を、ガラスの面
        // （`colorScheme.surface`をcardTintAlphaで画面背景に重ねたもの）の
        // 上に重ねて見えている。吹き出しの灰色の塗りに同じ半透明を直接
        // 重ねると下地が違って灰茶色に濁るので、一覧と同じ下地を見積もって
        // 先に合成した色を、メンション部分だけに塗る（1件あたり色の合成が
        // 2回だけで、描画の負担にはならない）。
        final pageBackground = Theme.of(context).opaqueScaffoldBackground;
        final tintAlpha = _isGlassStyle
            ? (Theme.of(context).extension<GlassThemeExtras>()?.cardTintAlpha ??
                  0.6)
            : 1.0;
        // 下地は、テーマの色の役割から読む（無い時だけ、背景色から作る）。
        final rolesPalette = AppearanceRoles.paletteOf(context);
        final listBase =
            rolesPalette?.listBase(
              glass: _isGlassStyle,
              glassTintAlpha: tintAlpha,
            ) ??
            (_isGlassStyle
                ? Color.alphaBlend(
                    colorScheme.surface.withValues(alpha: tintAlpha),
                    pageBackground,
                  )
                : pageBackground);
        // ガラスの一覧ブロックはアクセントの不透明度45%、フラットの一覧
        // ブロックはアクセント本来の色（`primary`そのまま、既定は約80%の
        // 半透明）を塗っているので、それぞれに合わせる（2026-10-11、フラット
        // にもガラスの45%を使っていて暗く見えた誤りを修正）。
        (Color, Color) highlightOf(Color base) {
          final background = Color.alphaBlend(
            _isGlassStyle ? base.withValues(alpha: 0.45) : base,
            listBase,
          );
          return (background, _readableTextColorOn(background, listBase));
        }

        // 自分の吹き出しは、アクセントそのもので塗るので、アクセントの強調では埋もれる。
        // 文字色の薄い重ねで、塗りと区別する（2026-12-10）。
        final accent = isMe
            ? (
                Color.alphaBlend(
                  onBubbleColor.withValues(alpha: 0.22),
                  bubbleFill,
                ),
                onBubbleColor,
              )
            : highlightOf(colorScheme.primary);
        mentionBackground = accent.$1;
        mentionColor = accent.$2;
        final resolveColor = senderNameColorResolver;
        if (resolveColor != null && message.mentionedUserIds.isNotEmpty) {
          for (final candidate in mentionCandidates) {
            final label = candidate.insertText;
            if (candidate.kind != MentionKind.user ||
                !message.mentionLabels.contains(label) ||
                !message.mentionedUserIds.contains(candidate.id) ||
                mentionLabelHighlights.containsKey(label)) {
              continue;
            }
            final roleColor = resolveColor(candidate.id);
            if (roleColor != null) {
              mentionLabelHighlights[label] = highlightOf(roleColor);
            }
          }
        }
      }
    }
    final mentionLabelColors = {
      for (final label in message.mentionLabels)
        if (mentionRoleColors.containsKey(label))
          label: mentionRoleColors[label],
    };

    // 返信元の引用プレビュー。ロード済み（最新50件）の範囲に返信元の実物が
    // あればそちらを優先して表示し（編集済みなら最新内容を反映出来る）、
    // 無ければ送信時点の非正規化フィールドにフォールバックする
    // （送信取り消しされた場合はunsendMessage/unsendRoomMessageがこれらの
    // フィールドをまとめてクリアする為、その場合は引用プレビュー自体が
    // 表示されなくなる）。
    Widget? buildReplyQuote({
      required String? targetId,
      required String? storedSenderId,
      required String? storedSeed,
      required String? storedSnippet,
      double bottomGap = 6,
    }) {
      if (targetId == null) return null;
      final target = messagesById[targetId];
      final replySenderId = target?.senderId ?? storedSenderId;
      final replySenderRhingSeed = target?.senderRhingSeed ?? storedSeed;
      final snippet = target != null
          ? _replySnippetLabel(target, vocabulary)
          : (storedSnippet ?? '');
      final thumbnail = target != null
          ? _replyPreviewThumbnail(context, target)
          : null;
      if (replySenderId == null) return null;
      final quoteBox = Container(
        margin: EdgeInsets.only(bottom: bottomGap),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: appBoxDecoration(
          context,
          color: onBubbleColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        // mainAxisSize: MainAxisSize.min（既定のmaxのままだと、送信者名や
        // スニペットが短くても親から渡された最大幅いっぱいに引き伸ばされ、
        // サムネイル導入時に横幅が不必要に広く見える不具合があった、
        // 2026-08-14対応）。テキスト列もExpandedではなくFlexibleにして、
        // 短い内容ならボックス自体が縮むようにする（長い内容は既存の
        // maxLines: 1 + ellipsisで従来通り省略表示される）。
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SenderName(
                    userId: replySenderId,
                    rhingSeed: replySenderRhingSeed,
                    // 引用元がAI連携の投稿なら、AIの名前ではなく持ち主の呼び名を出す
                    // （返信元の実物がロード済みの時。無ければ保存済みの名前のまま）。
                    botName: target?.botName,
                    assistantOwnerId: target?.assistantOwnerId,
                    conversationId: conversationId,
                    color: onBubbleColor,
                  ),
                  Text(
                    snippet,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: onBubbleColor),
                  ),
                ],
              ),
            ),
            if (thumbnail != null) ...[const SizedBox(width: 4), thumbnail],
          ],
        ),
      );
      // 返信先へのジャンプは、この引用プレビュー自体にだけタップを
      // 割り当てる（2026-08-12変更）。以前は吹き出し全体
      // （_MessageBubbleTapArea）にタップを割り当てていたが、画像/動画
      // 本体（タップでフルスクリーン表示）やURLリンク（LinkifiedTextの
      // TapGestureRecognizer）と吹き出し内でジェスチャーの取り合いになり、
      // 最も内側の認識者が優先されるFlutterの仕様上、ジャンプが発火しない
      // ことがあった（タップ位置次第で結果が変わって見えていた不具合の
      // 主因）。
      return onJumpToReply != null
          ? InkWell(
              customBorder: appInkShape(context, BorderRadius.circular(8)),
              onTap: () => onJumpToReply!(targetId, message.messageId),
              borderRadius: BorderRadius.circular(8),
              child: quoteBox,
            )
          : quoteBox;
    }

    // 二重返信（2026-11-06）は、1件目・2件目の順に同じ見た目で縦に並べる。
    // [bottomGap]は、引用の箱の下の隙間（引用だけを入れた吹き出しでは0）。
    Widget? buildReplyPreview({double bottomGap = 6}) {
      final replyQuotes = [
        buildReplyQuote(
          targetId: message.replyToMessageId,
          storedSenderId: message.replyToSenderId,
          storedSeed: message.replyToSenderRhingSeed,
          storedSnippet: message.replyToSnippet,
          bottomGap: bottomGap,
        ),
        buildReplyQuote(
          targetId: message.replyTo2MessageId,
          storedSenderId: message.replyTo2SenderId,
          storedSeed: message.replyTo2SenderRhingSeed,
          storedSnippet: message.replyTo2Snippet,
          bottomGap: bottomGap,
        ),
      ].nonNulls.toList();
      return replyQuotes.isEmpty
          ? null
          : replyQuotes.length == 1
          ? replyQuotes.first
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: replyQuotes,
            );
    }

    final Widget? replyPreview = buildReplyPreview();
    final isCallSummary = message.contentType == 'call';
    final isBotNotice =
        message.contentType == 'botAdded' ||
        message.contentType == 'botRemoved';
    final isAccountDeletedNotice = message.contentType == 'accountDeleted';
    final isCalendarEventNotice = message.contentType == 'calendarEventCreated';
    final isScheduleCoordinationNotice =
        message.contentType == 'scheduleCoordinationCreated';
    final isPollNotice = message.contentType == 'pollCreated';
    final isNoteNotice = message.contentType == 'noteCreated';
    final isSticker = message.contentType == 'sticker';
    // 絵文字1個だけの文字メッセージは、ぺったんのように、枠なしで大きく出す（2026-12-01）。
    // 本文は変えない。メンション付き・部分コピー中は、通常の吹き出しのまま。
    final noMentions =
        message.mentionedUserIds.isEmpty &&
        message.mentionedRoleIds.isEmpty &&
        !message.mentionEveryone;
    // 本文が、カスタム絵文字（`:名前:`）1個だけの時も、同じく大きく出す。
    final singleCustomEmoji =
        message.contentType == 'text' && noMentions && !textCopySelecting
        ? singleCustomEmojiPath(message.content, message.customEmojis)
        : null;
    final isEmojiOnly =
        singleCustomEmoji != null ||
        (message.contentType == 'text' &&
            noMentions &&
            !textCopySelecting &&
            isSingleEmoji(message.content));
    final isAttachment =
        message.contentType == 'file' ||
        message.contentType == 'image' ||
        message.contentType == 'video' ||
        message.contentType == 'multi';
    // マークダウンプレビューカード（`_FileAttachmentBlock`）は自前の枠
    // （`GekigaStraightMonochromeBox`）を持つため、`_GekigaBubble`側の枠は
    // 二重表示になる（2026-08-10、ユーザー指摘により画像と同じ扱いにした）。
    // 保存期限で添付が消えたメッセージは、添付を読み込まず、文字の吹き出しで「期限切れ」と
    // 出す（2026-11-28）。添付の種類に応じた表示（枠なしの画像・複数の吹き出し・プレビュー）は
    // 全て使わない。
    final isExpiredAttachment = isAttachment && message.attachmentsExpired;
    final isMarkdownPreview =
        !isExpiredAttachment &&
        message.contentType == 'file' &&
        message.fileMetadata != null &&
        _FileAttachmentBlock.isPreviewableTextFile(message.fileMetadata!);

    // プレビュー付きのPDFは、ファイル名の行とプレビューをそれぞれ独立した枠で
    // 囲む（`_FileAttachmentBlock._buildPdfBlock`）ため、吹き出しの枠は付けない
    // （2026-10-30、ユーザー指示）。
    final isPdfPreview =
        !isExpiredAttachment &&
        message.contentType == 'file' &&
        message.fileMetadata != null &&
        isPreviewablePdf(message.fileMetadata!) &&
        message.fileMetadata!.sizeBytes <= kMaxPdfThumbnailBytes;

    // 複数添付は、種類ごとに吹き出しを分けて表示する（文字・URLのプレビュー・画像と動画
    // （この2つだけは1つにまとめる）・音声・その他のファイル、2026-11-10、ユーザー指示）。
    // 外側には吹き出しを付けず、各グループが自分の枠（吹き出し）を持つ。
    final isMultiSplit = !isExpiredAttachment && message.contentType == 'multi';
    final isMultiMediaOnly =
        !isExpiredAttachment &&
        message.contentType == 'multi' &&
        message.attachments.isNotEmpty &&
        message.attachments.every((a) => a.isMedia);

    // 文字と一緒に送った音声は、文字とは別の吹き出しで表示する（1つのメッセージのまま、
    // 2026-11-10、ユーザー指示）。
    final isAudioWithCaption =
        isAttachment &&
        !isExpiredAttachment &&
        (message.caption?.isNotEmpty ?? false) &&
        message.contentType == 'file' &&
        message.fileMetadata != null &&
        _FileAttachmentBlock.isPlayableAudio(message.fileMetadata!);

    final skipBubbleFrame =
        (!isExpiredAttachment &&
            (message.contentType == 'image' ||
                message.contentType == 'video')) ||
        isMultiMediaOnly ||
        isMultiSplit ||
        isAudioWithCaption ||
        isMarkdownPreview ||
        isPdfPreview ||
        isSticker ||
        isEmojiOnly ||
        isCalendarEventNotice ||
        isScheduleCoordinationNotice ||
        isPollNotice ||
        isNoteNotice;

    // 引用が付いた、吹き出しの枠を持たないメッセージ（画像・動画・ぺったん・ファイルの
    // カード・複数添付など）は、引用を添付と同じ箱に入れず、文字と添付と同じく別の箱にする
    // （2026-11-27）。文字が有れば、引用は、その文字の吹き出しの中に入れる。文字が無ければ、
    // 引用だけを入れた吹き出しを、添付の上に置く。文字だけのメッセージは、今までどおり、
    // 引用と文字が1つの吹き出し。
    // 吹き出しの枠（劇画・フラット・版画・ガラスで意匠が違う）。
    Widget wrapInBubble(
      Widget child, {
      double gekigaPadding = 30,
      double gekigaTopExtra = 0,
    }) => SkeletonShape(
      // 読み込み中の骨組みでは、吹き出し1つを1つの塊として写す。
      radius: 20,
      child: switch (uiStyle) {
        AppUiStyle.gekiga => _GekigaBubble(
          seed: message.messageId.hashCode,
          isMe: isMe,
          alignRight: alignRight,
          horizontalPadding: gekigaPadding,
          extraTopPadding: gekigaTopExtra,
          child: child,
        ),
        AppUiStyle.kinari => KinariInset(
          color: bubbleFill,
          radius: 20,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: child,
        ),
        AppUiStyle.slant => Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: ShapeDecoration(
            color: bubbleFill,
            shape: slantBubbleShape(),
          ),
          child: child,
        ),
        AppUiStyle.flat || AppUiStyle.chalk || AppUiStyle.block => Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: framedCardDecoration(
            context,
            color: bubbleFill,
            borderRadius: BorderRadius.circular(20),
          ),
          child: child,
        ),
        AppUiStyle.glass => GlassSurface(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          fillColorOverride: bubbleFill,
          child: child,
        ),
      },
    );
    // 劇画スタイルでは、ジグザグ枠にはせず色だけモノクロ（黒地白文字）に
    // 変える（2026-08-04追加。`colorScheme.surface`は劇画テーマだと背景と
    // 同じ赤になっており、そのままでは背景に溶け込んでほぼ見えなかった）。
    final readBadgeFg = switch (uiStyle) {
      AppUiStyle.gekiga => gekigaTextColor(context),
      AppUiStyle.flat ||
      AppUiStyle.slant ||
      AppUiStyle.kinari ||
      AppUiStyle.chalk ||
      AppUiStyle.block => colorScheme.onSurface,
      AppUiStyle.glass => colorScheme.onSurface,
    };
    final badgeContent = isSimpleDmReadMark
        ? Icon(Icons.done, size: 12, color: readBadgeFg)
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.done, size: 12, color: readBadgeFg),
              const SizedBox(width: 2),
              Text(
                '${readers.length}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: readBadgeFg,
                ),
              ),
            ],
          );
    // 紙肌: 既読の✓は、浮かさず、へこませる（2026-11-27、ユーザー指示）。
    final badge = uiStyle == AppUiStyle.kinari
        ? KinariInset(
            color: colorScheme.surface,
            radius: 12,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            child: badgeContent,
          )
        : Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: appBoxDecoration(
              context,
              color: switch (uiStyle) {
                AppUiStyle.gekiga => GekigaColors.panel,
                AppUiStyle.flat ||
                AppUiStyle.slant ||
                AppUiStyle.kinari ||
                AppUiStyle.chalk ||
                AppUiStyle.block => colorScheme.surface,
                AppUiStyle.glass => colorScheme.surface.withValues(alpha: 0.72),
              },
              borderRadius: BorderRadius.circular(999),
              boxShadow: floatingShadow,
            ),
            child: badgeContent,
          );

    final readBadge = showReadMark
        ? (isSimpleDmReadMark || isCountOnlyMark
              ? badge
              : Builder(
                  builder: (badgeContext) => GestureDetector(
                    onTap: () => _showReadReceiptPopup(
                      context,
                      badgeContext,
                      readers,
                      strings,
                    ),
                    child: badge,
                  ),
                ))
        : null;

    // 外枠の無い添付（複数添付・画像・音声付きの文字など）は、幅の違う吹き出しが縦に並ぶ。
    // 既読の✓を全体の脇に付けると、一番幅の広い要素の端に出て、一番下の吹き出しと
    // 位置が合わず紛らわしい。そのため、一番下の要素を包んで、その斜め下に付ける
    // （2026-11-28、ユーザー指示）。外枠の有る吹き出しは、今までどおり全体の脇。
    final badgeBesideLast =
        readBadge != null && isAttachment && skipBubbleFrame;
    // 添付と一緒に送った文字（キャプション）のURLのプレビューは、文字の直下（添付の上）に
    // 出す（`_attachmentWithCaption`）ため、ここ（吹き出しの下）には出さない（2026-11-01）。
    final hasAttachmentCaption =
        isAttachment && (message.caption?.isNotEmpty ?? false);
    final previewUrls = hasAttachmentCaption
        ? const <String>[]
        : urlsIn(message.content);
    // URLのプレビューが吹き出しの下に付く時は、一番下のプレビューの斜め下に付ける
    // （2026-11-28、ユーザー指示）。
    final badgeBesideUrl =
        readBadge != null && !badgeBesideLast && previewUrls.isNotEmpty;
    final badgeMovedOut = badgeBesideLast || badgeBesideUrl;
    Widget rowWithBadge(Widget last) {
      final badgeWidget = readBadge;
      if (badgeWidget == null) return last;
      return Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (alignRight) ...[badgeWidget, const SizedBox(width: 6)],
          Flexible(child: last),
          if (!alignRight) ...[const SizedBox(width: 6), badgeWidget],
        ],
      );
    }

    Widget withTrailingBadge(Widget last) =>
        badgeBesideLast ? rowWithBadge(last) : last;

    final hasCaption = message.caption?.isNotEmpty ?? false;
    final quoteOutsideFrame = replyPreview != null && skipBubbleFrame;
    final quoteInCaptionBubble =
        quoteOutsideFrame && hasCaption && isAttachment;
    final Widget? loneQuoteBubble = quoteOutsideFrame && !quoteInCaptionBubble
        ? wrapInBubble(buildReplyPreview(bottomGap: 0)!)
        : null;

    final bubbleContent = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: quoteOutsideFrame && alignRight
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        if (!quoteOutsideFrame) ?replyPreview,
        if (loneQuoteBubble != null) ...[
          loneQuoteBubble,
          SizedBox(height: isGekiga ? 20 : 6),
        ],
        if (isCallSummary)
          _callSummaryContent(onBubbleColor, strings)
        else if (isBotNotice)
          Text(
            message.contentType == 'botAdded'
                ? strings.chatBotAddedNotice(message.content)
                : strings.chatBotRemovedNotice(message.content),
            style: TextStyle(color: onBubbleColor),
          )
        else if (isAccountDeletedNotice)
          _accountDeletedContent(context, ref, strings, onBubbleColor, isGekiga)
        else if (isCalendarEventNotice)
          _withNoticeTarget(
            NoticeTargetKind.calendarEvent,
            message.calendarEventId,
            (deleted) => _calendarEventNoticeContent(
              context,
              strings,
              isGekiga,
              deleted: deleted,
            ),
          )
        else if (isScheduleCoordinationNotice)
          _withNoticeTarget(
            NoticeTargetKind.scheduleCoordination,
            message.scheduleCoordinationId,
            (deleted) => _scheduleCoordinationNoticeContent(
              context,
              strings,
              isGekiga,
              deleted: deleted,
            ),
          )
        else if (isPollNotice)
          _withNoticeTarget(
            NoticeTargetKind.poll,
            message.pollId,
            (deleted) => _pollCreatedNoticeContent(
              context,
              strings,
              isGekiga,
              deleted: deleted,
            ),
          )
        else if (isNoteNotice)
          _withNoticeTarget(
            NoticeTargetKind.note,
            message.noteId,
            (deleted) => _noteCreatedNoticeContent(
              context,
              ref,
              strings,
              isGekiga,
              deleted: deleted,
            ),
          )
        else if (isExpiredAttachment)
          _expiredAttachmentContent(onBubbleColor, strings)
        else if (isAttachment)
          () {
            final attachmentBody = _attachmentContent(
              context,
              onBubbleColor,
              isGekiga,
              onForward: canForwardMessage(message)
                  ? () => _forward(context, ref, strings)
                  : null,
              // 複数添付の音声・その他のファイルは、それぞれ自分の吹き出しで包む。
              wrapFileGroup: isMultiSplit
                  ? (child, isAudio) =>
                        wrapInBubble(child, gekigaPadding: isAudio ? 46 : 30)
                  : null,
              groupGap: isGekiga ? 20 : 8,
              wrapLast: isMultiSplit ? withTrailingBadge : null,
            );
            return _attachmentWithCaption(
              context,
              message,
              body: isAudioWithCaption
                  ? wrapInBubble(attachmentBody, gekigaPadding: 46)
                  : attachmentBody,
              // 複数添付は、中の一番下の要素に付け済み。
              wrapLast: isMultiSplit ? null : withTrailingBadge,
              alignRight: alignRight,
              // 劇画の吹き出しは枠が傾き・ぶれるので、文字の吹き出しと重ならないよう、音声の
              // 吹き出しをさらに下げる。
              captionGap: (isAudioWithCaption || isMultiSplit) && isGekiga
                  ? 20
                  : (isMultiSplit ? 8 : 6),
              preview: (message.caption?.isNotEmpty ?? false)
                  ? _captionPreview(message, isGekiga: isGekiga, isMe: isMe)
                  : null,
              // 画像・動画・メディアだけの複数・音声は吹き出しの枠が本体側に無い為、文字だけを
              // 吹き出しで包む。ファイルを含むものは全体が吹き出しの中なので文字だけ
              // （2026-11-01）。
              captionBuilder: (caption) {
                // URLはリンクとして出す（通常のテキストメッセージと同じ、2026-11-01）。
                final text = LinkifiedText(
                  caption,
                  style: TextStyle(
                    color: onBubbleColor,
                    fontWeight: isGekiga ? FontWeight.w600 : null,
                  ),
                  linkColor: isGekiga
                      ? (isMe ? Colors.black : Colors.white)
                      : onBubbleColor,
                  // 添付に添えた文字の絵文字も、本文と同じく絵文字で出す。
                  customEmojis: message.customEmojis,
                  onTapCustomEmoji: onTapCustomEmoji,
                );
                final mediaOnly =
                    message.contentType == 'image' ||
                    message.contentType == 'video' ||
                    isMultiMediaOnly ||
                    isMultiSplit ||
                    isMarkdownPreview ||
                    isPdfPreview ||
                    isAudioWithCaption;
                if (!mediaOnly) return text;
                // 添えた文字が絵文字1個だけなら、吹き出しで囲まず、大きく出す（文字だけの
                // メッセージと同じ）。引用が付く時は、今までどおり吹き出し。
                if (noMentions && !quoteInCaptionBubble) {
                  final customPath = singleCustomEmojiPath(
                    caption,
                    message.customEmojis,
                  );
                  if (customPath != null || isSingleEmoji(caption)) {
                    return _bigEmojiContent(
                      context,
                      onBubbleColor,
                      customPath: customPath,
                      text: caption,
                    );
                  }
                }
                return wrapInBubble(
                  quoteInCaptionBubble
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [replyPreview, text],
                        )
                      : text,
                );
              },
            );
          }()
        else if (isSticker)
          // ぺったんは、吹き出しで囲まず、枠なしの透過画像のまま置く。囲むと、絵の魅力が
          // 削がれる（2026-11-27、一度囲んでから戻した）。引用が有る時は、引用だけの
          // 吹き出し（[loneQuoteBubble]）が上に付く。左右は、吹き出しの枠を持たない
          // 他の添付と同じく余白無し、上下は文字のメッセージと同じ間隔。
          _stickerContent(context, ref, onBubbleColor)
        else if (isEmojiOnly)
          _bigEmojiContent(
            context,
            onBubbleColor,
            customPath: singleCustomEmoji,
          )
        else
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: textCopySelecting
                    ? Actions(
                        actions: <Type, Action<Intent>>{
                          CopySelectionTextIntent:
                              CallbackAction<CopySelectionTextIntent>(
                                onInvoke: (intent) {
                                  onCopyPartialSelection?.call();
                                  return null;
                                },
                              ),
                        },
                        // 部分コピーモード中だと一目で分かるよう、選択された
                        // テキストの背後に青いハイライトを敷く
                        // （2026-08-24、`TextSelectionTheme`で`TextField`の
                        // 選択色を直接指定する）。バブル所有者・テーマに
                        // 関わらず常に同じ青にする（`colorScheme.primary`
                        // 由来にすると劇画テーマでは白にremapされてしまい
                        // 「青いハイライト」にならない為、2026-08-24
                        // 固定色に変更）。
                        //
                        // `TextField`は`Text`と異なり、緩い制約下では既定で
                        // 利用可能な最大幅まで広がろうとし、吹き出しの形が
                        // 崩れる（劇画UIのジグザグ枠は特に顕著）ため
                        // `IntrinsicWidth`で本文の幅にシュリンクラップさせる。
                        child: TextSelectionTheme(
                          data: TextSelectionThemeData(
                            selectionColor: Colors.blue.withValues(alpha: 0.4),
                          ),
                          // `CopySelectionTextIntent`用の`CallbackAction`
                          // （上の`Actions`）は仕組みとしてはFlutterが正式に
                          // サポートする上書き手段だが、Web環境では実際には
                          // Ctrl+Cを検知出来ず`onCopyPartialSelection`が
                          // 呼ばれない不具合が確認された（2026-08-24）。
                          // その為、生のキー入力を直接監視する`Focus`を
                          // 追加し、そちらを実質的なコピー検知の主体とする
                          // （既存の`CallbackAction`はデスクトップ/モバイル
                          // 環境向けの保険としてそのまま残す）。
                          // イベントは`ignored`のまま返し、通常のコピー処理
                          // 自体は妨げない。
                          child: Focus(
                            canRequestFocus: false,
                            skipTraversal: true,
                            onKeyEvent: (node, event) {
                              if (event is KeyDownEvent &&
                                  (event.logicalKey ==
                                          LogicalKeyboardKey.keyC ||
                                      event.logicalKey ==
                                          LogicalKeyboardKey.keyX) &&
                                  (HardwareKeyboard.instance.isControlPressed ||
                                      HardwareKeyboard
                                          .instance
                                          .isMetaPressed)) {
                                onCopyPartialSelection?.call();
                              }
                              return KeyEventResult.ignored;
                            },
                            child: IntrinsicWidth(
                              child: TextField(
                                controller: partialCopyController
                                  ?..linkColor = isGekiga
                                      ? (isMe ? Colors.black : Colors.white)
                                      : onBubbleColor
                                  ..mentionLabels = message.mentionLabels,
                                readOnly: true,
                                showCursor: false,
                                maxLines: null,
                                style: TextStyle(
                                  color: onBubbleColor,
                                  fontWeight: isGekiga ? FontWeight.w600 : null,
                                ),
                                // `InputDecoration.collapsed`は`filled`が
                                // 既定で`false`の為、劇画テーマの
                                // `inputDecorationTheme`（黒塗り、
                                // `gekiga_theme.dart`参照）を継承しない。
                                // 通常デコレーションが持つ最小タップ高さ・
                                // 内部パディングも持たない為、`Text`
                                // 表示時に近いサイズになる。
                                decoration: const InputDecoration.collapsed(
                                  hintText: null,
                                  border: InputBorder.none,
                                ),
                                contextMenuBuilder:
                                    (context, editableTextState) =>
                                        AppTextSelectionToolbar(
                                          anchors: editableTextState
                                              .contextMenuAnchors,
                                          buttonItems: [
                                            ContextMenuButtonItem(
                                              type: ContextMenuButtonType.copy,
                                              onPressed: onCopyPartialSelection,
                                            ),
                                          ],
                                        ),
                              ),
                            ),
                          ),
                        ),
                      )
                    : LinkifiedText(
                        message.content,
                        style: TextStyle(
                          color: onBubbleColor,
                          fontWeight: isGekiga ? FontWeight.w600 : null,
                        ),
                        linkColor: isGekiga
                            ? (isMe ? Colors.black : Colors.white)
                            : onBubbleColor,
                        mentionLabels: message.mentionLabels,
                        mentionColor: mentionColor,
                        mentionBackground: mentionBackground,
                        mentionLabelColors: mentionLabelColors,
                        mentionLabelHighlights: mentionLabelHighlights,
                        customEmojis: message.customEmojis,
                        onTapCustomEmoji: onTapCustomEmoji,
                      ),
              ),
              if (message.silent) ...[
                const SizedBox(width: 4),
                Icon(
                  Icons.notifications_off,
                  size: 14,
                  color: onBubbleColor.withValues(alpha: 0.7),
                ),
              ],
              if (message.editedAt != null) ...[
                const SizedBox(width: 4),
                Text(
                  strings.chatEditedLabel,
                  style: TextStyle(
                    fontSize: 10,
                    fontStyle: FontStyle.italic,
                    color: onBubbleColor.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ],
          ),
      ],
    );

    // 画像・動画・マークダウンプレビュー・参加確認カードは、コンテンツ
    // 本体側（`_attachmentContent`/`_FileAttachmentBlock`/
    // `_calendarEventNoticeContent`）で実サイズに密着した枠線を個別に
    // 持つため、吹き出し自体の枠（フラット/ガラスの`Border`/縁の光彩、
    // 劇画の`GekigaStraightMonochromeBox`と重なる`_GekigaBubble`枠）を
    // 重ねると二重表示になる。スタンプは透過画像のため元々枠を付けない
    // （2026-09-04、コンテンツ側密着枠線の導入に伴い元の単一フラグに統合）。
    // 自分/相手とも同じ固定グレーで塗り、枠線のアクセントカラーで
    // 「DaiDaiらしさ」を出す（2026-09-26。以前は自分の吹き出しだけ選んだ
    // アクセントカラーそのままで塗っていたが、明暗次第で文字コントラストが
    // 破綻するケースが解消しきれず、ユーザー判断でこの方式に一本化した）。
    // ガラスUIは`accentColorOverride`を自分/相手とも未指定にし、
    // `GlassSurface`既定の環境アクセントカラーをそのまま縁の光彩に使う。
    // 枠を持たない添付（画像・動画・ファイルのカード等）は、中身が自前の枠を持つ。左右の
    // 余白を残すと、文字の吹き出しの端より内側にずれるため、左右の余白は付けない
    // （2026-11-26、ユーザー指示。上下の余白は行の間隔を保つため残す）。
    final bubblePadding = EdgeInsets.symmetric(
      horizontal: skipBubbleFrame ? 0 : 16,
      vertical: 10,
    );
    // 読み込み中の骨組みでは、吹き出し1つを1つの塊として写す。
    final bubble = SkeletonShape(
      radius: 20,
      child: switch (uiStyle) {
        AppUiStyle.gekiga => _GekigaBubble(
          seed: message.messageId.hashCode,
          isMe: isMe,
          alignRight: alignRight,
          skipFrame: skipBubbleFrame,
          child: bubbleContent,
        ),
        AppUiStyle.block => Container(
          padding: bubblePadding,
          decoration: appBoxDecoration(
            context,
            color: skipBubbleFrame ? null : bubbleFill,
            // ブロック: 太い枠線とぼかしの無い硬い影（このスタイルだけの例外）。
            border: skipBubbleFrame
                ? null
                : Border.all(
                    color: BlockTheme.lineColor(Theme.of(context).brightness),
                    width: BlockTheme.borderWidth,
                  ),
            borderRadius: BorderRadius.circular(BlockTheme.radius + 4),
            boxShadow: skipBubbleFrame
                ? null
                : BlockTheme.shadow(
                    colorScheme.primary,
                    Theme.of(context).brightness,
                  ),
          ),
          child: bubbleContent,
        ),
        AppUiStyle.chalk => Container(
          padding: bubblePadding,
          // チョーク: 塗りの上に、チョークで引いた縁を描く。
          decoration: skipBubbleFrame
              ? null
              : ChalkBoxDecoration(
                  color: bubbleFill,
                  borderRadius: BorderRadius.circular(20),
                  // 自分のメッセージの縁はアクセントカラー、相手のは中立色（ユーザー指示）。
                  lineColor: isMe ? colorScheme.primary : colorScheme.onSurface,
                ),
          child: bubbleContent,
        ),
        // 紙肌: 自分も相手も、へこんだ面（自分は、アクセントカラーを少し混ぜた紙色）。
        AppUiStyle.kinari =>
          skipBubbleFrame
              ? Padding(padding: bubblePadding, child: bubbleContent)
              : KinariInset(
                  color: bubbleFill,
                  radius: 20,
                  padding: bubblePadding,
                  child: bubbleContent,
                ),
        AppUiStyle.slant => Container(
          padding: bubblePadding,
          decoration: skipBubbleFrame
              ? null
              : ShapeDecoration(color: bubbleFill, shape: slantBubbleShape()),
          child: bubbleContent,
        ),
        AppUiStyle.flat => Container(
          padding: bubblePadding,
          decoration: appBoxDecoration(
            context,
            // ブロックメッセージ（`skipBubbleFrame`）は自前の独立したカード
            // 見た目を持つため、外枠の塗りも無効化する。以前は`colorScheme.
            // surface`（チャット背景と同色）だったため見えない余白として
            // 気づかれずに済んでいたが、`bubbleFill`（固定グレー）に差し替えた
            // 際にこの無効化を付け忘れ、カードの外側に灰色の枠が可視化されて
            // しまっていた（2026-09-26発覚）。
            color: skipBubbleFrame ? null : bubbleFill,
            border: skipBubbleFrame
                ? null
                : Border.all(color: bubbleAccentBorderColor),
            borderRadius: BorderRadius.circular(20),
          ),
          child: bubbleContent,
        ),
        AppUiStyle.glass => GlassSurface(
          padding: bubblePadding,
          enableEdgeStroke: !skipBubbleFrame,
          fillColorOverride: skipBubbleFrame ? null : bubbleFill,
          child: bubbleContent,
        ),
      },
    );

    // 既読バッジは吹き出しの横（バブルが右寄せの時は左横、左寄せの時は
    // 右横）に、吹き出しの下端を下限として並べる（2026-08-05変更）。
    // 以前はStack+Positionedで吹き出しの外へ重ねていたが、Positionedの
    // オーバーフロー分はStack自身のサイズに含まれず、(1)ListView側の
    // 行の高さに反映されない（次のメッセージと重なる）、(2)吹き出しの
    // サイズを超えた領域はヒットテストが届かずタップが効かない、という
    // 2つの不具合があった為、Rowで実際に横並びにするレイアウトへ
    // 変更した（bubbleをFlexibleにしてバッジ分の幅を確保する）。
    // テキストメッセージの自分の投稿のみ編集可能（画像等contentType='text'
    // 以外は将来実装時もまず本文編集の対象外という方針、Planでの検討通り）。
    // AIエージェント連携の投稿（`senderId`が`bot:`）は本文の編集をルールが許さない為、
    // 編集は実際の送信者本人のみ（取り消しは`assistantOwnerId`でも可能、2026-11-09）。
    final canEdit =
        isMe &&
        message.senderId == currentUserId &&
        message.contentType == 'text' &&
        onEdit != null;

    final hasReactions = message.reactions.values.any(
      (emojis) => emojis.isNotEmpty,
    );

    // 長押し/右クリックでリアクション・返信・編集等のメニューを開く判定は
    // 吹き出し本体だけに絞る（2026-07-29変更）。以前は行全体（余白込み）が
    // 対象だったが、余白部分の長押しは自動スクロール（[_MessageInteractions]
    // 参照）に割り当てた為、両者が同じ操作を奪い合わないよう分離した。
    // 長押し/右クリックのメニュー付きで包む。吹き出しと、その下のURLプレビューで同じ
    // メニュー（返信・リアクション・コピー等）を出す（2026-11-05、プレビューの長押し対応）。
    Widget withMessageMenu(Widget child) => _MessageBubbleTapArea(
      canSelect: canSelect,
      strings: strings,
      onReply: () => onReply?.call(message),
      onEdit: canEdit ? () => onEdit?.call(message) : null,
      onUnsend: (isMe && onUnsend != null)
          ? () => _confirmUnsend(context, ref, strings)
          : null,
      onReact: onSetReaction == null ? null : _toggleMyReaction,
      customEmojis: customEmojis,
      isPinned: pinnedMessageIds.contains(message.messageId),
      onTogglePin: (onPinMessage == null && onUnpinMessage == null)
          ? null
          : () => pinnedMessageIds.contains(message.messageId)
                ? onUnpinMessage?.call(message.messageId)
                : onPinMessage?.call(message.messageId),
      onCopySelect: () => onCopyMessage?.call(message),
      onPartialCopySelect: () =>
          onEnterTextCopy?.call(message.messageId, message.content),
      onSelect: canSelect
          ? () => onEnterSelection?.call(message.messageId)
          : null,
      onScreenshotSelect: canSelect
          ? () => onEnterScreenshotSelection?.call(message.messageId)
          : null,
      onSummarySelect: (canSelect && onEnterSummarySelection != null)
          ? () => onEnterSummarySelection!(message.messageId)
          : null,
      onAddToAlbum:
          (onAddToAlbum != null &&
              !message.attachmentsExpired &&
              (message.contentType == 'image' ||
                  message.contentType == 'video' ||
                  message.attachments.any((a) => a.isMedia)))
          ? () => onAddToAlbum!(message)
          : null,
      // 添付が無い本文だけのメッセージも共有出来る（2026-11-05、本文を共有シートへ）。
      onShare: shareableMessage(message)
          ? () => runWithShareProgress(
              context,
              label: strings.sharePreparing,
              task: (onProgress) =>
                  shareMessageAttachments(message, onProgress: onProgress),
            )
          : null,
      onForward: canForwardMessage(message)
          ? () => _forward(context, ref, strings)
          : null,
      // 自分のメッセージと、運営・システムが送ったものは通報できない。
      onReport:
          (!isMe &&
              onReportMessage != null &&
              !message.senderId.startsWith('system:'))
          ? () => onReportMessage!(message)
          : null,
      child: child,
    );

    final bubbleWithReadMark = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: alignRight
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          // 既読バッジは吹き出しの下端を下限として横に並べる
          // （バッジの方が低いものは無いが、万一同じ高さでも吹き出し側の
          // 下端に揃う）。
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (alignRight && readBadge != null && !badgeMovedOut) ...[
              readBadge,
              const SizedBox(width: 6),
            ],
            Flexible(
              // 部分コピーモード中は、`bubbleContent`内部（本文部分のみ）で
              // ドラッグでの範囲選択・Ctrl+Cコピーを直接処理する為、
              // タップ/長押しを奪う_MessageBubbleTapAreaは介さない
              // （ジェスチャー競合回避、2026-08-09追加）。明示的な×ボタンは
              // 廃止し、コピー操作（Ctrl+C・選択ツールバーの「コピー」）や
              // Escキーを検知して自動でモードを終了する。
              child: textCopySelecting ? bubble : withMessageMenu(bubble),
            ),
            if (!alignRight && readBadge != null && !badgeMovedOut) ...[
              const SizedBox(width: 6),
              readBadge,
            ],
          ],
        ),
        // リアクションは吹き出しの真下に配置する（2026-08-05変更）。以前は
        // Stack+Positionedで吹き出しの外へ重ねていたが、Positionedの
        // オーバーフロー分は親のColumn/ListViewの高さ計算に含まれず
        // 次のメッセージと重なる上、吹き出し本体のヒットテスト範囲外に
        // なるためタップも一切効かなかった（＋ボタン・リアクション
        // チップともに無反応になっていた）。Column内の実際の子要素として
        // 配置することで、両方を解消する。
        if (hasReactions)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: _reactionBar(context, strings, alignRight),
          ),
      ],
    );

    // allLeftでは自分・相手とも常にアイコン・呼び名を表示する。sideBySideでは
    // 自分のメッセージには表示せず、相手のメッセージも一対では表示しない
    // （広場では引き続き表示する）。但し便り等、送信元を明示すべき一対
    // （[forceShowSenderInfo]）では、sideBySideでも常に表示する
    // （2026-08-29追加）。
    final showAvatarAndName = forceShowSenderInfo
        ? true
        : layoutStyle == ChatLayoutStyle.allLeft
        ? true
        : (!isMe && !isDm);

    final timeText = timeLabel == null
        ? null
        : Text(
            timeLabel!,
            style: TextStyle(
              fontSize: 11,
              color: isGekiga
                  ? gekigaBackgroundInk(context)?.withValues(alpha: 0.7)
                  : resolveTertiaryTextColor(
                      context,
                      isGlass: uiStyle == AppUiStyle.glass,
                    ),
            ),
          );

    Widget previewWithBadge(String url, bool isLast) {
      final card = textCopySelecting
          ? LinkPreviewCard(url: url, isGekiga: isGekiga, isMe: isMe)
          : withMessageMenu(
              LinkPreviewCard(url: url, isGekiga: isGekiga, isMe: isMe),
            );
      return isLast && badgeBesideUrl ? rowWithBadge(card) : card;
    }

    final Widget content;
    if (alignRight) {
      content = Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Align(
          alignment: Alignment.centerRight,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // 自分のAIの投稿は右側の自分の吹き出しに出る（名前の行が無い）ため、
              // 時刻の横に「AI」ラベルを付けて、自分の発言と見分けられるようにする。
              if (message.assistantOwnerId != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _BotBadge(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      label: strings.aiBadgeLabel,
                    ),
                    if (timeText != null) ...[
                      const SizedBox(width: 6),
                      timeText,
                    ],
                  ],
                )
              else
                ?timeText,
              const SizedBox(height: 2),
              bubbleWithReadMark,
              for (var i = 0; i < previewUrls.length; i++)
                previewWithBadge(previewUrls[i], i == previewUrls.length - 1),
            ],
          ),
        ),
      );
    } else {
      // 自分のアイコン・呼び名も、相手と同じようにタップでプロフィールカードを開く
      // （2026-10-31）。
      final canTapSender = onSenderTap != null;
      // AI連携の投稿は、アイコン・名前のタップで持ち主のプロフィールカードを開く
      // （`senderId`は`bot:`で`users`が無いため、持ち主のidを渡す、2026-11-09）。
      final tapTargetId = message.assistantOwnerId ?? message.senderId;
      Widget senderAvatar = SkeletonShape(
        child: _SenderAvatar(
          userId: message.senderId,
          rhingSeed: message.senderRhingSeed ?? message.botName,
          botIconUrl: message.botIconUrl,
          assistantOwnerId: message.assistantOwnerId,
          conversationId: conversationId,
          uiStyle: uiStyle,
        ),
      );
      Widget senderName = _SenderName(
        userId: message.senderId,
        rhingSeed: message.senderRhingSeed,
        botName: message.botName,
        assistantOwnerId: message.assistantOwnerId,
        conversationId: conversationId,
        // AI連携の投稿は`senderId`が`bot:`でロールを持たないため、持ち主のロールの色を使う。
        color:
            senderNameColorResolver?.call(tapTargetId) ??
            gekigaBackgroundInk(context),
      );
      if (blurSenderInfo) {
        // プライバシー配慮のスクリーンショット用（[blurSenderInfo]参照）。
        // アイコン・呼び名の見た目そのものをぼかすことで、写真でも初見の
        // 相手でも判読出来ないようにする。
        final blur = ui.ImageFilter.blur(sigmaX: 6, sigmaY: 6);
        senderAvatar = ImageFiltered(imageFilter: blur, child: senderAvatar);
        senderName = ImageFiltered(imageFilter: blur, child: senderName);
      }

      content = Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showAvatarAndName) ...[
                canTapSender
                    ? GestureDetector(
                        onTap: () => onSenderTap!(tapTargetId),
                        child: senderAvatar,
                      )
                    : senderAvatar,
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (showAvatarAndName)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Flexible(
                            child: canTapSender
                                ? GestureDetector(
                                    onTap: () => onSenderTap!(tapTargetId),
                                    child: senderName,
                                  )
                                : senderName,
                          ),
                          if (timeText != null) ...[
                            const SizedBox(width: 6),
                            timeText,
                          ],
                        ],
                      )
                    else
                      ?timeText,
                    const SizedBox(height: 2),
                    bubbleWithReadMark,
                    for (var i = 0; i < previewUrls.length; i++)
                      previewWithBadge(
                        previewUrls[i],
                        i == previewUrls.length - 1,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    Widget body;
    if (selecting) {
      // 範囲選択削除モード: タップで選択のオン/オフを切り替える。
      // 選択中はチェックボックスと薄い塗りで示す（開始自体は下記の
      // コンテキストメニューの「選択」項目から行う）。
      body = GestureDetector(
        // contentはAlignで寄せられている為、指定なし（既定の
        // deferToChild）だと吹き出し左右の余白（何も描画されていない
        // 領域）でタップが反応しなかった。opaqueにして行全体で反応する
        // ようにする（2026-08-09修正）。
        behavior: HitTestBehavior.opaque,
        onTap: () => onToggleSelected?.call(message.messageId),
        child: Container(
          color: selected ? colorScheme.primary.withValues(alpha: 0.12) : null,
          child: Row(
            children: [
              AppCheckbox(
                value: selected,
                onChanged: (_) => onToggleSelected?.call(message.messageId),
              ),
              Expanded(child: content),
            ],
          ),
        ),
      );
    } else {
      body = _MessageInteractions(
        canEdit: canEdit,
        onReply: () => onReply?.call(message),
        onEdit: canEdit ? () => onEdit?.call(message) : null,
        child: content,
      );
    }

    return _JumpHighlightShake(trigger: highlighted, child: body);
  }

  /// 通話履歴メッセージ（contentType='call'）の表示。「通話が終了しました」
  /// の下に、開始時刻と通話時間を添える（例: 「14:32から5分32秒」）。
  Widget _callSummaryContent(Color onBubbleColor, Strings strings) {
    final startedAt = message.callStartedAt?.toDate();
    final durationSeconds = message.callDurationSeconds;
    final isVideoCall = message.callIsVideo ?? false;
    final cancelled = message.isCancelledCall;
    final missed = message.isMissedCall || cancelled;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          cancelled
              ? Icons.call_missed_outgoing
              : missed
              ? Icons.call_missed
              : (isVideoCall ? Icons.videocam_outlined : Icons.call_outlined),
          size: 18,
          color: onBubbleColor,
        ),
        const SizedBox(width: 8),
        // Columnをそのまま非flexの子要素にすると、Row内で幅の制約を受けず
        // 中のTextが折り返されずあふれる（2026-11-23修正。iPadの3ペイン表示で
        // メッセージ領域が狭くなった際にピクセルオーバーフローが発生した）。
        // テキストメッセージの折り返し（本ファイルのFlexible、L6028付近）と
        // 同じ考え方でFlexibleに包み、吹き出し幅に合わせて折り返させる。
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                cancelled
                    ? strings.callCancelledLabel
                    : (missed ? strings.callMissedLabel : message.content),
                style: TextStyle(color: onBubbleColor),
              ),
              if (!missed && startedAt != null && durationSeconds != null)
                Text(
                  strings.callSummaryStartedAtTemplate(
                    formatMessageTime(startedAt, timeFormat),
                    _formatCallDuration(strings, durationSeconds),
                  ),
                  style: TextStyle(
                    fontSize: 12,
                    color: onBubbleColor.withValues(alpha: 0.7),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// contentType='calendarEventCreated'（予定追加通知）の表示（2026-09-04
  /// 追加、同日カード化）。予定タイトルは[message.content]をそのまま使う。
  /// LINEのスケジュール共有カードのような、上部に色ブロック＋アイコン・
  /// 下部にタイトルと全幅ボタンを持つ縦長の自前カードとして表示する
  /// （吹き出しの地色（[onBubbleColor]）には依存しない独立配色の為、
  /// `skipBubbleFrame`の対象に加えている）。カード全体をタップ可能にしつつ、
  /// 内側のボタンも同じ処理を呼ぶ（ボタン領域はボタン自身のジェスチャーが
  /// 優先されるだけで競合しない。外側の`_MessageBubbleTapArea`の長押し
  /// メニューとも別ジェスチャーのため共存出来る、`_stickerContent`と同じ
  /// 考え方）。劇画スタイルのみ、他のカード群とは別配色にする。画像/動画
  /// 添付・マークダウン/URLプレビューカードと同じ`GekigaStraightMonochromeBox`
  /// （白枠→黒枠→地色→中身、`isMe`で白黒反転）を使い、通常の吹き出しの
  /// 歪んだ平行四辺形枠ではなく完全な直角の矩形にする（2026-09-04、ユーザー
  /// 指摘により修正）。
  bool get _isGlassStyle => uiStyle == AppUiStyle.glass;

  /// 通知カードの対象が削除済みかを購読して[builder]へ渡す（2026-11-02）。id・会話・寄合が
  /// 分からない時、データを読み込むまでの間は、削除済みとは扱わない。
  Widget _withNoticeTarget(
    NoticeTargetKind kind,
    String? targetId,
    Widget Function(bool deleted) builder,
  ) {
    final conversation = conversationId;
    final room = roomId;
    if (targetId == null || conversation == null || room == null) {
      return builder(false);
    }
    return Consumer(
      builder: (context, ref, _) {
        final ids = ref
            .watch(noticeTargetIdsProvider((kind, isDm, conversation, room)))
            .value;
        return builder(ids != null && !ids.contains(targetId));
      },
    );
  }

  String _noticeLabel(Strings strings, String label, bool deleted) =>
      deleted ? '$label · ${strings.noticeTargetDeletedLabel}' : label;

  /// 投票・予定・日程調整・ノートの通知カードの配色（2026-10-11、ガラスUI
  /// のみ）。フラットはアクセントカラーのベタ塗りのヘッダー帯・ボタンだが、
  /// ガラスでは語らい一覧の選択中ブロック（`talks_tab.dart`のガラス分岐、
  /// `Material(color: primary.withValues(alpha: 0.45))`＋文字は
  /// `onSurfaceVariant`のまま）と全く同じ塗り・文字色にする。アクセントの
  /// 色味を保ったまま背景が透け、ベタ塗りより目に優しい。
  Color _noticeHeaderColor(ColorScheme colorScheme) => _isGlassStyle
      ? colorScheme.primary.withValues(alpha: 0.45)
      : colorScheme.primary;

  Color _noticeHeaderIconColor(ColorScheme colorScheme) =>
      colorScheme.onPrimary;

  ButtonStyle? _noticeButtonStyle(ColorScheme colorScheme) => _isGlassStyle
      ? FilledButton.styleFrom(
          backgroundColor: colorScheme.primary.withValues(alpha: 0.45),
          foregroundColor: colorScheme.onPrimary,
        )
      : null;

  Widget _calendarEventNoticeContent(
    BuildContext context,
    Strings strings,
    bool isGekiga, {
    bool deleted = false,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final label = _noticeLabel(
      strings,
      strings.calendarEventCreatedMessageLabel,
      deleted,
    );
    final title = message.content;
    final confirmLabel = strings.calendarEventCreatedMessageConfirmAction;
    final VoidCallback? onTap = deleted
        ? null
        : () => onOpenCalendarEvent?.call(message);

    final gekigaFg = isMe ? GekigaColors.panel : gekigaTextColor(context);

    final content = isGekiga
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.event_outlined, size: 32, color: gekigaFg),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: gekigaFg.withValues(alpha: 0.75),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: gekigaFg,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: onTap,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: gekigaFg,
                    side: BorderSide(color: gekigaFg),
                  ),
                  child: Text(confirmLabel),
                ),
              ),
            ],
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                height: 88,
                color: _noticeHeaderColor(colorScheme),
                alignment: Alignment.center,
                child: Icon(
                  Icons.event_outlined,
                  size: 36,
                  color: _noticeHeaderIconColor(colorScheme),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: onTap,
                        style: _noticeButtonStyle(colorScheme),
                        child: Text(confirmLabel),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );

    if (isGekiga) {
      return GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 224,
          child: GekigaStraightMonochromeBox(
            isMe: isMe,
            padding: const EdgeInsets.all(12),
            child: content,
          ),
        ),
      );
    }

    // カードの実サイズ（幅224px）に密着した枠線を持たせる（2026-09-04
    // 追加、以前は吹き出し本体側の枠を流用しており密着していなかった
    // 不具合の修正）。
    final cardRadius = BorderRadius.circular(16);
    final card = uiStyle == AppUiStyle.glass
        ? GlassSurface(
            borderRadius: cardRadius,
            child: SizedBox(width: 224, child: content),
          )
        : Container(
            width: 224,
            decoration: framedCardDecoration(
              context,
              color: colorScheme.surface,
              borderRadius: cardRadius,
            ),
            clipBehavior: Clip.antiAlias,
            child: content,
          );
    return GestureDetector(onTap: onTap, child: card);
  }

  /// contentType='scheduleCoordinationCreated'（日程調整開始通知、
  /// 2026-09-05追加）の表示。`_calendarEventNoticeContent`と全く同じ構造・
  /// 配色ルールで、アイコンと文言だけを日程調整向けに差し替えたもの。
  Widget _scheduleCoordinationNoticeContent(
    BuildContext context,
    Strings strings,
    bool isGekiga, {
    bool deleted = false,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final label = _noticeLabel(
      strings,
      strings.scheduleCoordinationCreatedMessageLabel,
      deleted,
    );
    final title = message.content;
    final confirmLabel =
        strings.scheduleCoordinationCreatedMessageConfirmAction;
    final VoidCallback? onTap = deleted
        ? null
        : () => onOpenScheduleCoordination?.call(message);

    final gekigaFg = isMe ? GekigaColors.panel : gekigaTextColor(context);

    final content = isGekiga
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.event_available_outlined, size: 32, color: gekigaFg),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: gekigaFg.withValues(alpha: 0.75),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: gekigaFg,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: onTap,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: gekigaFg,
                    side: BorderSide(color: gekigaFg),
                  ),
                  child: Text(confirmLabel),
                ),
              ),
            ],
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                height: 88,
                color: _noticeHeaderColor(colorScheme),
                alignment: Alignment.center,
                child: Icon(
                  Icons.event_available_outlined,
                  size: 36,
                  color: _noticeHeaderIconColor(colorScheme),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: onTap,
                        style: _noticeButtonStyle(colorScheme),
                        child: Text(confirmLabel),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );

    if (isGekiga) {
      return GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 224,
          child: GekigaStraightMonochromeBox(
            isMe: isMe,
            padding: const EdgeInsets.all(12),
            child: content,
          ),
        ),
      );
    }

    final cardRadius = BorderRadius.circular(16);
    final card = uiStyle == AppUiStyle.glass
        ? GlassSurface(
            borderRadius: cardRadius,
            child: SizedBox(width: 224, child: content),
          )
        : Container(
            width: 224,
            decoration: framedCardDecoration(
              context,
              color: colorScheme.surface,
              borderRadius: cardRadius,
            ),
            clipBehavior: Clip.antiAlias,
            child: content,
          );
    return GestureDetector(onTap: onTap, child: card);
  }

  /// contentType='pollCreated'（投票開始通知、2026-09-06追加）の表示。
  /// `_scheduleCoordinationNoticeContent`と全く同じ構造・配色ルールで、
  /// アイコンと文言だけを投票向けに差し替えたもの。
  Widget _pollCreatedNoticeContent(
    BuildContext context,
    Strings strings,
    bool isGekiga, {
    bool deleted = false,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final label = _noticeLabel(
      strings,
      strings.pollCreatedMessageLabel,
      deleted,
    );
    final title = message.content;
    final confirmLabel = strings.pollCreatedMessageConfirmAction;
    final VoidCallback? onTap = deleted
        ? null
        : () => onOpenPoll?.call(message);

    final gekigaFg = isMe ? GekigaColors.panel : gekigaTextColor(context);

    final content = isGekiga
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.how_to_vote_outlined, size: 32, color: gekigaFg),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: gekigaFg.withValues(alpha: 0.75),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: gekigaFg,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: onTap,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: gekigaFg,
                    side: BorderSide(color: gekigaFg),
                  ),
                  child: Text(confirmLabel),
                ),
              ),
            ],
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                height: 88,
                color: _noticeHeaderColor(colorScheme),
                alignment: Alignment.center,
                child: Icon(
                  Icons.how_to_vote_outlined,
                  size: 36,
                  color: _noticeHeaderIconColor(colorScheme),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: onTap,
                        style: _noticeButtonStyle(colorScheme),
                        child: Text(confirmLabel),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );

    // 通知カードと同じ枠（幅[width]）で[inner]を包む。埋め込みカードも同じ枠を使う。
    Widget framed(Widget inner, {required double width}) {
      if (isGekiga) {
        return SizedBox(
          width: width,
          child: GekigaStraightMonochromeBox(
            isMe: isMe,
            padding: const EdgeInsets.all(12),
            child: inner,
          ),
        );
      }
      final cardRadius = BorderRadius.circular(16);
      return uiStyle == AppUiStyle.glass
          ? GlassSurface(
              borderRadius: cardRadius,
              child: SizedBox(width: width, child: inner),
            )
          : Container(
              width: width,
              decoration: framedCardDecoration(
                context,
                color: colorScheme.surface,
                borderRadius: cardRadius,
              ),
              clipBehavior: Clip.antiAlias,
              child: inner,
            );
    }

    final notice = GestureDetector(
      onTap: onTap,
      child: framed(content, width: 224),
    );
    final conversationId = pollConversationId;
    final roomId = pollRoomId;
    final pollId = message.pollId;
    if (deleted || conversationId == null || roomId == null || pollId == null) {
      return notice;
    }
    // 選択肢が少なく画像も無い投票は、メッセージ内でそのまま投票できる
    // 埋め込みカードにする（それ以外は従来の通知カードに折りたたむ、2026-11-07）。
    return PollMessageCard(
      isDm: isDm,
      conversationId: conversationId,
      roomId: roomId,
      pollId: pollId,
      currentUserId: currentUserId,
      foreground: isGekiga ? gekigaFg : colorScheme.onSurface,
      fallback: notice,
      // 通知カードの本文は自前で余白を持つが、埋め込みは持たないため、劇画以外は
      // 枠の内側に余白を足す（劇画の箱は元から12の余白がある）。
      frame: (inner) => framed(
        isGekiga
            ? inner
            : Padding(padding: const EdgeInsets.all(14), child: inner),
        width: 360,
      ),
      onOpen: () => onOpenPoll?.call(message),
    );
  }

  /// contentType='noteCreated'（ノート作成通知、2026-09-06追加）の表示。
  /// タイトルはノートドキュメントをライブ購読して表示する（2026-09-07
  /// 追加）。作成直後は常にタイトルが空（`note_popup_content.dart`の
  /// 「＋」ボタンはタイトルを渡さず即座に作成する為）で、それをそのまま
  /// `Message.content`に固定値として書き込んでいた旧実装では、後から
  /// タイトルを編集してもチャット上の表示が永久に「無題のノート」の
  /// ままになってしまっていた。ノートの現在の状態から都度タイトルを
  /// 計算するだけで「作成完了」という特別な瞬間を仮定しない為、将来の
  /// 共同編集（複数人が随時編集し続ける状態）とも矛盾しない。
  Widget _noteCreatedNoticeContent(
    BuildContext context,
    WidgetRef ref,
    Strings strings,
    bool isGekiga, {
    bool deleted = false,
  }) {
    final noteId = message.noteId;
    final noteConversationId = conversationId;
    final noteRoomId = roomId;
    final cacheKey = '$noteConversationId/$noteRoomId/$noteId';
    final noteStream =
        noteId != null && noteConversationId != null && noteRoomId != null
        ? ref
              .read(noteRepositoryProvider)
              .watchNote(
                isDm: isDm,
                conversationId: noteConversationId,
                roomId: noteRoomId,
                noteId: noteId,
              )
              .map((note) {
                if (note != null) _noteNoticeCache[cacheKey] = note;
                return note;
              })
        : null;

    return StreamBuilder<Note?>(
      stream: noteStream,
      // 開き直した時、購読の最初の値が届くまで「無題のノート」を出してから本来の名前に
      // 替わって見えた為、前回の値を最初のフレームから使う（2026-11-08）。
      initialData: _noteNoticeCache[cacheKey],
      builder: (context, snapshot) {
        final note = snapshot.data;
        // ノートがまだ届いていない間（その端末で初めて見る時）は、本当に無題かどうか
        // 分からないので「無題のノート」とは出さず、1行ぶんの空白にしておく（高さは
        // 保つ）。届いてから本来の名前（無題なら「無題のノート」）を出す。
        final loading =
            note == null &&
            message.content.isEmpty &&
            snapshot.connectionState == ConnectionState.waiting;
        final title = note != null
            ? resolveNoteDisplayTitle(note, fallback: strings.noteUntitledLabel)
            : (loading
                  ? '\u200B'
                  : (message.content.isEmpty
                        ? strings.noteUntitledLabel
                        : message.content));
        return _noteCreatedNoticeCard(
          context,
          strings,
          isGekiga,
          title,
          deleted: deleted,
        );
      },
    );
  }

  Widget _noteCreatedNoticeCard(
    BuildContext context,
    Strings strings,
    bool isGekiga,
    String title, {
    bool deleted = false,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final label = _noticeLabel(
      strings,
      strings.noteCreatedMessageLabel,
      deleted,
    );
    final confirmLabel = strings.noteCreatedMessageOpenAction;
    final VoidCallback? onTap = deleted
        ? null
        : () => onOpenNote?.call(message);

    final gekigaFg = isMe ? GekigaColors.panel : gekigaTextColor(context);

    final content = isGekiga
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.note_alt_outlined, size: 32, color: gekigaFg),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: gekigaFg.withValues(alpha: 0.75),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: gekigaFg,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: onTap,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: gekigaFg,
                    side: BorderSide(color: gekigaFg),
                  ),
                  child: Text(confirmLabel),
                ),
              ),
            ],
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                height: 88,
                color: _noticeHeaderColor(colorScheme),
                alignment: Alignment.center,
                child: Icon(
                  Icons.note_alt_outlined,
                  size: 36,
                  color: _noticeHeaderIconColor(colorScheme),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: onTap,
                        style: _noticeButtonStyle(colorScheme),
                        child: Text(confirmLabel),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );

    if (isGekiga) {
      return GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 224,
          child: GekigaStraightMonochromeBox(
            isMe: isMe,
            padding: const EdgeInsets.all(12),
            child: content,
          ),
        ),
      );
    }

    final cardRadius = BorderRadius.circular(16);
    final card = uiStyle == AppUiStyle.glass
        ? GlassSurface(
            borderRadius: cardRadius,
            child: SizedBox(width: 224, child: content),
          )
        : Container(
            width: 224,
            decoration: framedCardDecoration(
              context,
              color: colorScheme.surface,
              borderRadius: cardRadius,
            ),
            clipBehavior: Clip.antiAlias,
            child: content,
          );
    return GestureDetector(onTap: onTap, child: card);
  }

  /// contentType='file'|'image'|'video'（添付メッセージ）の表示
  /// （技術仕様書5.2・5.6・5.8参照、2026-08-10追加、2026-08-11に動画の
  /// アプリ内再生を追加）。画像・動画はサムネイル/プレースホルダーを直接
  /// 表示しタップで全画面表示、ファイルはアイコン+ファイル名+サイズを
  /// 表示しタップでブラウザ等の外部アプリで開く。
  /// ぺったん（スタンプ）メッセージの表示。LINE/Discord等の一般的な
  /// 見せ方に合わせ、吹き出し枠・劇画モノクロ枠（[skipFrame]参照）を
  /// 付けずに単体の画像として表示する（技術仕様書7.4参照、2026-08-11追加）。
  /// タップすると、自分が所持しているぺったんの画像ならそのぺったんに
  /// 絞り込んだ送信ピッカーを開き、未所持ならdaidai横丁のストアページを
  /// ブラウザの別タブで開く（daidai横丁自体はアプリ内に持たない方針の
  /// ため、Apple/Google手数料回避と軽量化を兼ねる、2026-08-14追加）。
  /// 自分が送信したぺったんも同じ経路で開ける（所持ぺったんからしか送信
  /// 出来ない仕様上、常に「所持している」分岐に入る）。
  Widget _stickerContent(
    BuildContext context,
    WidgetRef ref,
    Color onBubbleColor,
  ) {
    final stickerData = message.stickerData;
    if (stickerData == null) {
      return Text(message.content, style: TextStyle(color: onBubbleColor));
    }
    // 画像の中の文字が読めるよう大きく出す（2026-11-17、以前は120固定）。画面幅の6割を、
    // 160〜260に収める（スマホは約230、広い画面は260）。
    final size = (MediaQuery.sizeOf(context).width * 0.6).clamp(160.0, 260.0);
    return GestureDetector(
      onTap: () => _handleStickerTap(context, ref, stickerData),
      child: StickerImage(
        stickerData.stickerUrl,
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) =>
            Icon(Icons.broken_image_outlined, color: onBubbleColor),
      ),
    );
  }

  /// 絵文字1個だけのメッセージ（2026-12-01）。枠なしで大きく出す。絵文字のフォントは
  /// [emojiSpans]に任せる（日本語フォントの白黒の字形にならないように）。
  Widget _bigEmojiContent(
    BuildContext context,
    Color onBubbleColor, {
    String? customPath,
    String? text,
  }) {
    final source = text ?? message.content;
    // ぺったんと同じ大きさ（[_stickerContent]）。画面幅の6割を、160〜260に収める。
    final size = (MediaQuery.sizeOf(context).width * 0.6).clamp(160.0, 260.0);
    if (customPath != null) {
      final image = CustomEmojiImage(path: customPath, size: size);
      final tap = onTapCustomEmoji;
      if (tap == null || isBuiltinEmojiPath(customPath)) return image;
      // 本文は`:名前:`だけ（[singleCustomEmojiPath]）。名前を取り出して、ポップアップへ渡す。
      final name = source.trim().replaceAll(':', '');
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => tap(name, customPath),
        child: image,
      );
    }
    return Text.rich(
      TextSpan(
        children: emojiSpans(
          source.trim(),
          TextStyle(color: onBubbleColor, fontSize: size * 0.7, height: 1.1),
        ),
      ),
    );
  }

  Future<void> _handleStickerTap(
    BuildContext context,
    WidgetRef ref,
    MessageStickerData stickerData,
  ) async {
    final strings = ref.read(appStringsProvider);
    final stickerRepository = ref.read(stickerRepositoryProvider);
    final packId = await stickerRepository.findPackIdForSticker(
      stickerData.stickerId,
      userId: currentUserId,
    );
    if (!context.mounted) return;
    if (packId == null) {
      showAutoDismissBanner(
        context,
        message: strings.stickerPackNotFoundMessage,
      );
      return;
    }

    final owned = await stickerRepository.ownsPack(currentUserId, packId);
    if (!context.mounted) return;

    if (owned) {
      final onSendStickerCallback = onSendSticker;
      if (onSendStickerCallback == null) return;
      // 送信用の専用ぺったんアイコン（`_openStickerPicker`）と同じ幅分岐・
      // 同じアンカー座標を使う（`stickerButtonKey`＝`_stickerButtonKey`を
      // そのまま参照する為、表示位置が送信アイコンクリック時と完全に
      // 一致する。デスクトップ幅はそのアイコン付近のポップアップ、
      // モバイル幅はボトムシート、2026-08-14）。
      final isWide = MediaQuery.sizeOf(context).width >= kTalksSplitBreakpoint;
      final anchorContext = stickerButtonKey?.currentContext;
      if (!isWide || anchorContext == null) {
        onOpenStickerDock?.call(packId);
        return;
      }
      final sticker = await showStickerPickerPopup(
        context,
        anchorRect: _anchorRectFromContext(anchorContext),
        initialPackId: packId,
      );
      if (sticker == null) return;
      await onSendStickerCallback(sticker);
      return;
    }

    // ストア版（App Store・Google Play）は外部購入への誘導にストアのプログラム
    // 登録・IAP併設が要るため、横丁へは飛ばず案内だけ出す（2026-11-13）。
    if (!yokochoLinksAllowed()) {
      showAutoDismissBanner(context, message: strings.stickerNotOwnedMessage);
      return;
    }

    // Apple/Googleからのアクセスのみ手数料上乗せ価格を表示する想定
    // （実際の値付け・表示ロジックはdaidai横丁のストアページ側＝この
    // リポジトリ外で実装、technical spec参照）。既存の動画再生対応判定
    // （3184行目付近）と同じ書き方でプラットフォームを判定する。
    final platform = kIsWeb
        ? 'web'
        : Platform.isIOS
        ? 'ios'
        : Platform.isAndroid
        ? 'android'
        : 'other';
    final storeUri = yokochoUri(packId: packId, platform: platform);
    await launchUrl(storeUri, mode: LaunchMode.externalApplication);
  }

  /// 画像・動画プレビューの実サイズに密着した枠線。フラット/ガラスのみ
  /// 適用し、劇画は`mediaPreviewFrame()`が既に自前の白黒枠
  /// （`GekigaStraightMonochromeBox`）を持つため素通しする。padding無しで
  /// `frame`（`mediaPreviewFrame()`の戻り値）を直接包むことで、以前
  /// 吹き出し本体側のpadding込みの枠を流用していた際に生じていた「画像の
  /// 縁と枠線の間に隙間が出来る」不具合を解消する（2026-09-04追加）。
  Widget _borderedMediaFrame(
    BuildContext context,
    bool isGekiga,
    Widget frame,
  ) {
    if (isGekiga) return frame;
    final radius = BorderRadius.circular(mediaPreviewContentRadius);
    if (uiStyle == AppUiStyle.glass) {
      return GlassSurface(borderRadius: radius, child: frame);
    }
    if (uiStyle == AppUiStyle.kinari) {
      // 紙肌: 画像・動画を、へこんだ面にはめ込む（紙の台座。他のスタイルの枠線の代わり、
      // 2026-11-27）。
      return KinariInset(
        color: Theme.of(context).colorScheme.surface,
        radius: mediaPreviewContentRadius + 4,
        padding: const EdgeInsets.all(4),
        child: frame,
      );
    }
    return Container(
      decoration: framedCardDecoration(context, borderRadius: radius),
      clipBehavior: Clip.antiAlias,
      child: frame,
    );
  }

  /// 複数添付（`contentType: 'multi'`）の表示（2026-10-16追加）。画像・動画は
  /// 1つの枠にグリッドで並べ、タップで会話全体のメディアを巡るビューアを開く。
  /// ファイルはその下に1件ずつの行（[_FileAttachmentBlock]）で並べる。
  Widget _multiAttachmentContent(
    BuildContext context,
    Color onBubbleColor,
    bool isGekiga, {
    Widget Function(Widget child, bool isAudio)? wrapFileGroup,
    double groupGap = 6,
    Widget Function(Widget last)? wrapLast,
  }) {
    const gridWidth = 280.0;
    final media = [
      for (var i = 0; i < message.attachments.length; i++)
        if (message.attachments[i].isMedia) i,
    ];
    final files = [
      for (var i = 0; i < message.attachments.length; i++)
        if (!message.attachments[i].isMedia) i,
    ];
    // 枚数に応じて、全体が整った正方形・長方形になる配置にする（1枚目を全幅に
    // 拡大する構成を含む、`multiAttachmentLayout`参照）。
    final layout = multiAttachmentLayout(media.length, gridWidth);

    Widget mediaCell(int index, Rect tile) {
      final item = message.attachments[index];
      Widget content;
      if (item.isVideo) {
        // サムネイル画像（Cloud Functionsが後から生成）があればそれを、無ければ
        // 先頭フレームを`VideoThumbnail`で表示する。長方形のタイルいっぱいに
        // 収まるよう、正方形の`VideoThumbnail`を`cover`で拡大して切り抜く。
        final thumb = item.thumbnailUrl;
        final side = math.max(tile.width, tile.height);
        content = Stack(
          fit: StackFit.expand,
          children: [
            if (thumb != null)
              Image(
                image: cachedNetworkImage(thumb),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    const ColoredBox(color: Colors.black87),
              )
            else
              FittedBox(
                fit: BoxFit.cover,
                clipBehavior: Clip.hardEdge,
                child: SizedBox(
                  width: side,
                  height: side,
                  child: VideoThumbnail(
                    url: item.playbackUrl ?? item.url,
                    canLoad: videoPlaybackSupported,
                    size: side,
                    showPlayIcon: false,
                  ),
                ),
              ),
            // 単一の動画メッセージと同じ大きさの再生アイコン（拡大されない）。
            const VideoPlayBadge(),
          ],
        );
      } else {
        content = StickerImage(
          item.url,
          fit: BoxFit.cover,
          coverBox: tile.size,
          errorBuilder: (_, _, _) => ColoredBox(
            color: Colors.black26,
            child: Icon(Icons.broken_image_outlined, color: onBubbleColor),
          ),
        );
      }
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          final items = mediaViewerItemsOf(mediaMessages);
          openMediaViewer(
            context,
            items: items,
            initialIndex: items.indexWhere(
              (it) => it.id == '${message.messageId}#$index',
            ),
          );
        },
        // 1枚ずつ角丸にする（劇画は外側の枠＋タイルの角丸）。
        child: appClipRRect(
          context,
          borderRadius: BorderRadius.circular(mediaPreviewContentRadius),
          child: content,
        ),
      );
    }

    final children = <Widget>[];
    if (media.isNotEmpty) {
      final grid = SizedBox(
        width: gridWidth,
        height: layout.height,
        child: Stack(
          children: [
            for (var k = 0; k < media.length; k++)
              Positioned.fromRect(
                rect: layout.tiles[k],
                child: mediaCell(media[k], layout.tiles[k]),
              ),
          ],
        ),
      );
      // 全体を単一の画像・動画と同じ枠で囲む（劇画は白黒の枠、ガラスはすりガラス、
      // 版画は太枠と硬い影、フラットは細い線）。
      children.add(
        _borderedMediaFrame(
          context,
          isGekiga,
          mediaPreviewFrame(
            context: context,
            isGekiga: isGekiga,
            isMe: isMe,
            child: grid,
          ),
        ),
      );
    }
    Widget fileBlock(int index) => _FileAttachmentBlock(
      metadata: message.attachments[index],
      messageId: '${message.messageId}#$index',
      onBubbleColor: onBubbleColor,
      isGekiga: isGekiga,
      isGlass: uiStyle == AppUiStyle.glass,
      isMe: isMe,
    );
    if (wrapFileGroup == null) {
      // 従来の並び（全体が1つの吹き出しの中）。
      for (final index in files) {
        if (children.isNotEmpty) children.add(const SizedBox(height: 6));
        children.add(fileBlock(index));
      }
    } else {
      // 音声とその他のファイルを、それぞれ別の吹き出しにする。
      final audio = [
        for (final i in files)
          if (_FileAttachmentBlock.isPlayableAudio(message.attachments[i])) i,
      ];
      // マークダウンのプレビューカードも自前の枠を持つため、PDFと同じく外側に吹き出しを
      // 付けない（付けると枠が二重になる）。
      bool isPdfCard(int i) =>
          _FileAttachmentBlock.isPreviewableTextFile(message.attachments[i]) ||
          (isPreviewablePdf(message.attachments[i]) &&
              message.attachments[i].sizeBytes <= kMaxPdfThumbnailBytes);
      // プレビュー付きのPDFは、ファイル名の行とプレビューがそれぞれ自分の枠を持つため、
      // 外側に吹き出しを付けない（単独送信と同じ見た目）。
      final pdfs = [
        for (final i in files)
          if (isPdfCard(i)) i,
      ];
      final others = [
        for (final i in files)
          if (!_FileAttachmentBlock.isPlayableAudio(message.attachments[i]) &&
              !isPdfCard(i))
            i,
      ];
      for (final i in pdfs) {
        if (children.isNotEmpty) children.add(SizedBox(height: groupGap));
        children.add(fileBlock(i));
      }
      for (final group in [(audio, true), (others, false)]) {
        if (group.$1.isEmpty) continue;
        if (children.isNotEmpty) children.add(SizedBox(height: groupGap));
        children.add(
          wrapFileGroup(
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var k = 0; k < group.$1.length; k++) ...[
                  if (k > 0) const SizedBox(height: 6),
                  fileBlock(group.$1[k]),
                ],
              ],
            ),
            group.$2,
          ),
        );
      }
    }
    // 既読の✓は、一番下の要素の斜め下に付ける。
    if (wrapLast != null && children.isNotEmpty) {
      children.add(wrapLast(children.removeLast()));
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }

  /// 添付の文字（[Message.caption]）のURLのリンクプレビュー（最大[kMaxLinkPreviews]件）。
  /// URLが無ければnull。
  Widget? _captionPreview(
    Message message, {
    required bool isGekiga,
    required bool isMe,
  }) {
    final urls = urlsIn(message.caption ?? '');
    if (urls.isEmpty) return null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final url in urls)
          LinkPreviewCard(url: url, isGekiga: isGekiga, isMe: isMe),
      ],
    );
  }

  /// 添付メッセージの文字（[Message.caption]）を、添付の上に出す（2026-11-01）。
  /// 文字が無ければ添付だけ。
  Widget _attachmentWithCaption(
    BuildContext context,
    Message message, {
    required Widget body,
    required Widget Function(String caption) captionBuilder,
    required bool alignRight,
    Widget? preview,
    double captionGap = 6,
    Widget Function(Widget last)? wrapLast,
  }) {
    final caption = message.caption;
    final last = wrapLast == null ? body : wrapLast(body);
    if (caption == null || caption.isEmpty) return last;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: alignRight
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(bottom: captionGap),
          child: captionBuilder(caption),
        ),
        // 文字のURLのプレビューは、文字の直下（画像の上）に出す（2026-11-01）。
        if (preview != null)
          Padding(padding: const EdgeInsets.only(bottom: 6), child: preview),
        last,
      ],
    );
  }

  /// 保存期限で添付のファイルが消えたメッセージの表示（2026-11-28）。添付は読み込まず、
  /// 一緒に送った文字（あれば）と、期限切れの案内だけを出す。
  Widget _expiredAttachmentContent(Color onBubbleColor, Strings strings) {
    final caption = message.caption;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (caption != null && caption.isNotEmpty) ...[
          Text(caption, style: TextStyle(color: onBubbleColor)),
          const SizedBox(height: 6),
        ],
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.hide_image_outlined,
              size: 16,
              color: onBubbleColor.withValues(alpha: 0.7),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                strings.chatAttachmentExpired,
                style: TextStyle(
                  color: onBubbleColor.withValues(alpha: 0.7),
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _attachmentContent(
    BuildContext context,
    Color onBubbleColor,
    bool isGekiga, {
    VoidCallback? onForward,
    Widget Function(Widget child, bool isAudio)? wrapFileGroup,
    double groupGap = 6,
    Widget Function(Widget last)? wrapLast,
  }) {
    if (message.contentType == 'multi') {
      return _multiAttachmentContent(
        context,
        onBubbleColor,
        isGekiga,
        wrapFileGroup: wrapFileGroup,
        groupGap: groupGap,
        wrapLast: wrapLast,
      );
    }
    final metadata = message.fileMetadata;
    if (metadata == null) {
      return Text(message.content, style: TextStyle(color: onBubbleColor));
    }

    if (message.contentType == 'image') {
      final image = StickerImage(
        metadata.url,
        width: 280,
        fit: BoxFit.cover,
        coverBox: const Size(280, 0),
        errorBuilder: (_, _, _) =>
            Icon(Icons.broken_image_outlined, color: onBubbleColor),
      );
      return _borderedMediaFrame(
        context,
        isGekiga,
        GestureDetector(
          onTap: () => openMediaViewer(
            context,
            items: mediaViewerItemsOf(mediaMessages),
            initialIndex: mediaViewerItemsOf(
              mediaMessages,
            ).indexWhere((item) => item.id == message.messageId),
          ),
          child: mediaPreviewFrame(
            context: context,
            isGekiga: isGekiga,
            isMe: isMe,
            child: image,
          ),
        ),
      );
    }

    if (message.contentType == 'video') {
      return _borderedMediaFrame(
        context,
        isGekiga,
        mediaPreviewFrame(
          context: context,
          isGekiga: isGekiga,
          isMe: isMe,
          // サムネイル（動画再生Web実装ではプラットフォームビュー＝実HTML
          // 要素になりうる）に直接`GestureDetector`を被せるだけだと、
          // Flutter既定の`HitTestBehavior.deferToChild`が子の描画内容に
          // 依存し、プラットフォームビュー部分でタップが素通りしうる
          // （再生アイコンの位置だけ反応する不具合、2026-09-04発覚）。
          // 常に最前面へ来る透明な当たり判定専用レイヤーを`Stack`で重ねて
          // 確実に領域全体をタップ可能にする。`fit: StackFit.expand`は
          // メッセージ一覧内（縦方向が無限制約になりうる）でStack自身の
          // レイアウトに失敗し、動画メッセージ自体が描画されなくなる不具合
          // を引き起こしたため使わない（2026-09-04発覚・修正）。
          // `VideoThumbnail`自身が確定したサイズ（`SizedBox`）を持つため、
          // 既定の`StackFit.loose`のままでも`Positioned.fill`は正しく
          // そのサイズ全体を覆う。
          child: Stack(
            children: [
              VideoThumbnail(
                url: metadata.playbackUrl ?? metadata.url,
                canLoad: videoPlaybackSupported,
                thumbnailUrl: metadata.thumbnailUrl,
              ),
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => openMediaViewer(
                    context,
                    items: mediaViewerItemsOf(mediaMessages),
                    initialIndex: mediaViewerItemsOf(
                      mediaMessages,
                    ).indexWhere((item) => item.id == message.messageId),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return _FileAttachmentBlock(
      metadata: metadata,
      messageId: message.messageId,
      onBubbleColor: onBubbleColor,
      isGekiga: isGekiga,
      isGlass: uiStyle == AppUiStyle.glass,
      isMe: isMe,
      onForward: onForward,
    );
  }

  static String _formatFileSize(int bytes) {
    const units = ['B', 'KB', 'MB', 'GB'];
    var size = bytes.toDouble();
    var unitIndex = 0;
    while (size >= 1024 && unitIndex < units.length - 1) {
      size /= 1024;
      unitIndex++;
    }
    return '${size.toStringAsFixed(size >= 10 || unitIndex == 0 ? 0 : 1)}${units[unitIndex]}';
  }

  /// contentType='accountDeleted'（アカウント削除通知）の表示。DMのみ、
  /// 未応答（[Message.accountDeletionResponse]がnull）の場合に「語らいを
  /// 削除しますか？」+ はい/いいえボタンを追加で出す。広場では常に通知文言
  /// のみ（[onDeclineAccountDeletionNotice]/[onDeleteAfterAccountDeletion]は
  /// 一対からしか渡されない）。
  Widget _accountDeletedContent(
    BuildContext context,
    WidgetRef ref,
    Strings strings,
    Color onBubbleColor,
    bool isGekiga,
  ) {
    final label = message.senderRhingSeed != null
        ? '@${message.senderRhingSeed}'
        : message.senderId;
    final showPrompt =
        isDm &&
        message.accountDeletionResponse == null &&
        (onDeclineAccountDeletionNotice != null ||
            onDeleteAfterAccountDeletion != null);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          strings.chatAccountDeletedNotice(label),
          style: TextStyle(color: onBubbleColor),
        ),
        if (showPrompt) ...[
          const SizedBox(height: 4),
          Text(
            strings.chatAccountDeletedDeleteConversationPrompt,
            style: TextStyle(color: onBubbleColor),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextButton(
                onPressed: () =>
                    onDeclineAccountDeletionNotice?.call(message.messageId),
                child: Text(strings.chatAccountDeletedNoButton),
              ),
              FilledButton(
                // colorScheme.errorはダークテーマ下ではMaterial3の仕様上
                // 明るめのサーモンピンクに近い色になり、白文字が読みにくく
                // なるため使わない（CLAUDE.mdのボタン配色ルール参照、
                // 2026-08-12）。
                style: isGekiga
                    ? FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                        side: const BorderSide(color: Colors.black, width: 2),
                      )
                    : FilledButton.styleFrom(
                        backgroundColor: Colors.red.shade700,
                        foregroundColor: Colors.white,
                      ),
                onPressed: () =>
                    _confirmDeleteConversation(context, ref, strings),
                child: Text(strings.chatAccountDeletedYesButton),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Future<void> _confirmDeleteConversation(
    BuildContext context,
    WidgetRef ref,
    Strings strings,
  ) async {
    final isGlass = ref.read(appUiStyleProvider) == AppUiStyle.glass;
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (context) {
        final title = Text(strings.chatAccountDeletedConfirmTitle);
        final actions = [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            // group_delete_dialog.dart等、他の削除確認ダイアログと同じ
            // 固定の濃い赤に揃える（colorScheme.errorはダークテーマ下では
            // 明るいサーモンピンクになり白文字が読みにくいため使わない、
            // CLAUDE.mdのボタン配色ルール参照、2026-08-12）。
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(strings.chatAccountDeletedConfirmButton),
          ),
        ];
        return isGlass
            ? GlassAlertDialog(title: title, actions: actions)
            : KeyboardAlertDialog(title: title, actions: actions);
      },
    );
    if (confirmed == true) await onDeleteAfterAccountDeletion?.call();
  }

  static String _formatCallDuration(Strings strings, int totalSeconds) {
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    if (hours > 0) {
      return minutes > 0
          ? strings.callDurationHoursMinutesTemplate(hours, minutes)
          : strings.callDurationHoursTemplate(hours);
    }
    if (minutes > 0) {
      return seconds > 0
          ? strings.callDurationMinutesSecondsTemplate(minutes, seconds)
          : strings.callDurationMinutesTemplate(minutes);
    }
    return strings.callDurationSecondsTemplate(seconds);
  }

  /// 自分のこのメッセージへのリアクションを、[emoji]について付け外しする
  /// （既に付けていれば外す、付けていなければ追加する。他の絵文字には
  /// 影響しない。2026-08-05追加、複数の異なる絵文字を同時に付けられる
  /// ようになったことに伴うトグルヘルパー）。長押しメニューからの
  /// リアクション・リアクション行の＋ボタン、両方から使う。
  void _toggleMyReaction(String emoji) {
    final mine = message.reactions[currentUserId] ?? [];
    final next = mine.contains(emoji)
        ? (mine.toSet()..remove(emoji))
        : (mine.toSet()..add(emoji));
    onSetReaction?.call(message.messageId, next.toList());
  }

  /// リアクション（絵文字毎の重複無しチップ）の一覧＋末尾の＋ボタン。
  /// 吹き出しの真下の`Positioned`内で`Wrap`に並べて表示する
  /// （2026-08-05変更）。[alignRight]が真の時（自分のメッセージが右寄せの
  /// 時）は`Directionality`で列全体を反転し、＋ボタンが左端に来るように
  /// する（絵文字チップ自体の中身はミラーされない）。
  ///
  /// チップのクリック・タップは、その絵文字の自分のリアクションを付け外しする。
  /// 長押し・右クリックは、[_showReactionListPopup]で付けた人の一覧を開く
  /// （2026-12-07変更、以前はタップで一覧を開いていた）。人数は2人以上の時だけ出す。
  Widget _reactionBar(BuildContext context, Strings strings, bool alignRight) {
    final emojis = message.reactions.values.expand((e) => e).toSet();
    final myReactions = message.reactions[currentUserId] ?? [];
    // 劇画スタイルでは、ジグザグ枠にはせず色だけモノクロにする
    // （2026-08-04追加）。自分が付けた分は、付け外しの結果が分かるよう
    // 白地黒文字に反転する（2026-12-07）。
    final isGekiga = uiStyle == AppUiStyle.gekiga;
    // 絵文字のチップと＋ボタンは、同じ高さと最小の幅にする（2026-12-08）。
    // 中身に合わせると、＋ボタンだけが小さくなる。文字を大きくする設定では一緒に伸びる。
    final buttonHeight = MediaQuery.textScalerOf(
      context,
    ).scale(_kReactionButtonHeight);

    return Directionality(
      textDirection: alignRight ? TextDirection.rtl : TextDirection.ltr,
      child: Wrap(
        spacing: 4,
        children: [
          for (final emoji in emojis)
            Builder(
              // 人数の出入りの動きが、別の絵文字やメッセージへ移らないようにする。
              key: ValueKey('${message.messageId}/$emoji'),
              builder: (chipContext) {
                final isMine = myReactions.contains(emoji);
                final count = reactorsOf(message.reactions, emoji).length;
                final gekigaForeground = isMine
                    ? GekigaColors.panel
                    : gekigaTextColor(context);
                void showList() => _showReactionListPopup(
                  context,
                  chipContext,
                  strings,
                  emoji,
                );
                return GestureDetector(
                  onTap: onSetReaction == null
                      ? showList
                      : () => _toggleMyReaction(emoji),
                  onLongPress: showList,
                  onSecondaryTapDown: (_) => showList(),
                  child: Container(
                    key: ValueKey('reaction-chip-$emoji'),
                    height: buttonHeight,
                    constraints: const BoxConstraints(
                      minWidth: _kReactionButtonMinWidth,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    // 紙肌は、へこませる。
                    foregroundDecoration: isKinariTheme(context)
                        ? KinariInsetBoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                          )
                        : null,
                    decoration: appBoxDecoration(
                      context,
                      color: isGekiga
                          ? (isMine ? GekigaColors.onPanel : GekigaColors.panel)
                          : (isMine
                                ? colorScheme.primaryContainer
                                : colorScheme.surfaceContainerHighest),
                      borderRadius: BorderRadius.circular(999),
                      border: !isGekiga && isMine
                          ? Border.all(color: colorScheme.primary)
                          : null,
                    ),
                    // 右寄せの行は列全体が右から左になる為、チップの中身は
                    // 左から右に固定し、人数が絵文字の左へ回らないようにする。
                    child: Center(
                      widthFactor: 1,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        textDirection: TextDirection.ltr,
                        children: [
                          _ReactionGlyph(
                            emoji: emoji,
                            customEmojis: customEmojis,
                            color: isGekiga ? gekigaForeground : null,
                          ),
                          _SlidingReactionCount(
                            count: count,
                            style: TextStyle(
                              fontSize: 12,
                              color: isGekiga
                                  ? gekigaForeground
                                  : colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          if (emojis.isNotEmpty)
            Builder(
              builder: (addContext) => GestureDetector(
                onTapDown: (details) async {
                  final emoji = await _pickReactionEmoji(
                    addContext,
                    details.globalPosition,
                    customEmojis,
                  );
                  if (emoji != null) _toggleMyReaction(emoji);
                },
                child: Container(
                  key: const ValueKey('reaction-add'),
                  height: buttonHeight,
                  constraints: const BoxConstraints(
                    minWidth: _kReactionButtonMinWidth,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  // 紙肌は、へこませる。
                  foregroundDecoration: isKinariTheme(context)
                      ? KinariInsetBoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                        )
                      : null,
                  decoration: appBoxDecoration(
                    context,
                    color: isGekiga
                        ? GekigaColors.panel
                        : colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Center(
                    widthFactor: 1,
                    child: Icon(
                      Icons.add_reaction_outlined,
                      size: 14,
                      color: isGekiga ? gekigaTextColor(context) : null,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// 転送先を選び、このメッセージを新しいメッセージとして送る（2026-11-05）。
  Future<void> _forward(
    BuildContext context,
    WidgetRef ref,
    Strings strings,
  ) async {
    final target = await showForwardTargetDialog(
      context,
      currentUserId: currentUserId,
      preview: forwardPreviewOf(message),
    );
    if (target == null || !context.mounted) return;
    showAutoDismissBanner(
      context,
      message: strings.forwardSending,
      kind: BannerKind.success,
    );
    try {
      final me = await ref.read(userRepositoryProvider).getUser(currentUserId);
      await forwardMessage(
        ref: ref,
        message: message,
        target: target,
        senderId: currentUserId,
        senderRhingSeed: me?.rhingSeed ?? '',
      );
      if (context.mounted) {
        showAutoDismissBanner(
          context,
          message: strings.forwardDone,
          kind: BannerKind.success,
        );
      }
    } catch (e, st) {
      debugPrint('転送に失敗: $e\n$st');
      if (context.mounted) {
        showAutoDismissBanner(context, message: strings.forwardFailed);
      }
    }
  }

  Future<void> _confirmUnsend(
    BuildContext context,
    WidgetRef ref,
    Strings strings,
  ) async {
    final isGlass = ref.read(appUiStyleProvider) == AppUiStyle.glass;
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (context) {
        final title = Text(strings.chatUnsendConfirmTitle);
        final content = Text(strings.chatUnsendConfirmMessage);
        final actions = [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            // colorScheme.errorはダークテーマ下では明るいサーモンピンクに
            // 近い色になり白文字が読みにくい為、固定の濃い赤に変更する
            // （2026-08-21、`_confirmDeleteSelected`と同じ対応）。
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(strings.chatUnsendConfirmButton),
          ),
        ];
        // 横幅いっぱいに広がって縦に詰まって見えないよう幅を制限する
        // （2026-08-21、`_confirmDeleteSelected`と同じパターン）。
        return isGlass
            ? ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: GlassAlertDialog(
                  title: title,
                  content: content,
                  actions: actions,
                ),
              )
            : KeyboardAlertDialog(
                constraints: const BoxConstraints(maxWidth: 400),
                title: title,
                content: content,
                actions: actions,
              );
      },
    );
    if (confirmed == true) onUnsend?.call(message.messageId);
  }
}

enum _MessageMenuAction {
  reply,
  edit,
  unsend,
  react,
  pin,
  copy,
  partialCopy,
  select,
  screenshot,
  summarise,
  addToAlbum,
  share,
  forward,
  report,
}

/// 長押し/右クリック位置に開く各種メニューの位置決め（[_MessageBubbleTapArea]・
/// [_MessageRow]の＋ボタン双方から使う共通ロジック、2026-08-05切り出し）。
/// リアクション絵文字ピッカー。絵文字のポップアップと同じ部品（検索・区分のレール・最近使った・
/// 広場の絵文字）で1つ選ぶ（2026-12-02、以前は固定の6種だけのメニュー）。返すのは保存形式
/// （[reactionKeyFor]。標準は絵文字の文字、広場の絵文字は`:名前:`）。選ばれなければnull。
/// 長押しメニューの「リアクション」と、リアクション行の＋ボタン双方から使う。
Future<String?> _pickReactionEmoji(
  BuildContext context,
  Offset globalPosition,
  Map<String, String> customEmojis,
) async {
  String? key;
  await showStickerPickerPopup(
    context,
    anchorRect: Rect.fromPoints(globalPosition, globalPosition),
    customEmojis: customEmojis,
    emojiOnly: true,
    onEmojiSelected: (name) => key = reactionKeyFor(name, customEmojis),
  );
  return key;
}

/// 吹き出しの下のリアクションのボタンの大きさ。
const _kReactionButtonHeight = 24.0;
const _kReactionButtonMinWidth = 36.0;

/// リアクションの人数。2人以上の時だけ出し、出入りは絵文字の陰から横へ滑らせて、
/// チップの幅も一緒に伸び縮みする（2026-12-08）。最初に描く時は動かさない。
class _SlidingReactionCount extends StatefulWidget {
  const _SlidingReactionCount({required this.count, required this.style});

  final int count;
  final TextStyle style;

  @override
  State<_SlidingReactionCount> createState() => _SlidingReactionCountState();
}

class _SlidingReactionCountState extends State<_SlidingReactionCount> {
  /// 消える間も出しておく、最後に表示した人数。
  late int _shown = widget.count;

  @override
  void didUpdateWidget(covariant _SlidingReactionCount oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.count >= 2) _shown = widget.count;
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: widget.count >= 2 ? 1 : 0),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => t == 0
          ? const SizedBox.shrink()
          : ClipRect(
              child: Align(
                alignment: Alignment.centerRight,
                widthFactor: t,
                heightFactor: 1,
                child: child,
              ),
            ),
      child: Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Text('$_shown', style: widget.style),
      ),
    );
  }
}

/// リアクションの絵。広場の絵文字（`:名前:`）は画像、それ以外は文字。
class _ReactionGlyph extends StatelessWidget {
  const _ReactionGlyph({
    required this.emoji,
    required this.customEmojis,
    this.size = 12,
    this.color,
  });

  final String emoji;
  final Map<String, String> customEmojis;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final name = customReactionName(emoji);
    final path = name == null ? null : customEmojis[name];
    if (path != null) {
      return CustomEmojiImage(path: path, size: size + 4);
    }
    return Text(
      emoji,
      style: TextStyle(fontSize: size, color: color),
    );
  }
}

/// 返信先ジャンプ/ピン留めジャンプの着地先だと分かるよう、一瞬だけ左右に
/// 揺れる（2026-09-26変更、以前はアクセントカラーで背景を光らせる演出
/// だったが、LINEのような揺れる演出に置き換えた）。[trigger]が
/// false→trueに変わった瞬間だけ振動を再生する。
class _JumpHighlightShake extends StatefulWidget {
  const _JumpHighlightShake({required this.trigger, required this.child});

  final bool trigger;
  final Widget child;

  @override
  State<_JumpHighlightShake> createState() => _JumpHighlightShakeState();
}

class _JumpHighlightShakeState extends State<_JumpHighlightShake>
    with SingleTickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 500);
  static const _cycles = 2.5; // 左右に2.5往復（sin(2.5*2π)=0で中央に戻り着地）
  static const _maxOffset = 8.0; // 最初の振れ幅（px）

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _duration,
  );

  @override
  void initState() {
    super.initState();
    if (widget.trigger) _controller.forward(from: 0);
  }

  @override
  void didUpdateWidget(covariant _JumpHighlightShake oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger && !oldWidget.trigger) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = _controller.value;
        final decay = 1.0 - t;
        final dx = math.sin(t * _cycles * 2 * math.pi) * decay * _maxOffset;
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
    );
  }
}

/// 吹き出し本体だけに絞った当たり判定。長押し/右クリックでリアクション・
/// 返信・編集等のコンテキストメニューを開く（2026-07-29変更: 以前は行全体
/// （余白込み）が対象だったが、余白部分の長押しを自動スクロール
/// （[_MessageInteractions]参照）に割り当てた為、両者が同じ操作を
/// 奪い合わないよう吹き出し本体だけに絞った）。
///
/// 右クリック（[onSecondaryTapDown]）は従来通り`showMenu`でクリック選択の
/// メニューを開くが、長押しは指を離さずメニュー上をスライドし、離した項目が
/// そのまま実行される「ドラッグ選択」方式にしている（2026-08-09変更、
/// ジェスチャーの生存期間をまたいで`OverlayEntry`・ハイライト状態を保持する
/// 必要があるため`StatefulWidget`化した）。
class _MessageBubbleTapArea extends StatefulWidget {
  const _MessageBubbleTapArea({
    this.customEmojis = const {},
    required this.child,
    required this.canSelect,
    required this.strings,
    required this.onReply,
    this.onEdit,
    this.onUnsend,
    this.onReact,
    this.isPinned = false,
    this.onTogglePin,
    this.onCopySelect,
    this.onPartialCopySelect,
    this.onSelect,
    this.onScreenshotSelect,
    this.onSummarySelect,
    this.onAddToAlbum,
    this.onShare,
    this.onForward,
    this.onReport,
  });

  final Widget child;
  final bool canSelect;
  final Strings strings;
  final VoidCallback onReply;
  final VoidCallback? onEdit;
  final VoidCallback? onUnsend;
  final void Function(String emoji)? onReact;
  final Map<String, String> customEmojis;

  /// このメッセージが現在ピン留めされているかどうか。長押しメニューの
  /// 「ピン留め」/「ピン留め解除」表示切り替えに使う（2026-08-30追加）。
  final bool isPinned;

  /// ピン留め/解除を切り替える。nullならメニュー自体に項目を出さない。
  final VoidCallback? onTogglePin;

  /// メッセージ本文全体を即座にクリップボードへコピーする（削除権限の
  /// 有無と無関係の為、[canSelect]と関係なく常に出す、2026-08-09追加、
  /// 選択操作を挟まない即時実行）。
  final VoidCallback? onCopySelect;

  /// 部分コピー用の文言選択モードに入る（[onCopySelect]の即時コピーとは
  /// 別のアクション、2026-08-09追加）。全文選択済みの状態から始まり、
  /// カーソルでコピーしたい範囲だけに絞り込める。
  final VoidCallback? onPartialCopySelect;

  /// 「メッセージを削除」用の複数選択モードに入る。
  final VoidCallback? onSelect;

  /// スクリーンショット用の範囲選択モードに入る（[onSelect]とは別モード、
  /// 2026-08-09追加）。
  final VoidCallback? onScreenshotSelect;

  /// 要約用の範囲選択モードに入る（管理者だけ）。
  final VoidCallback? onSummarySelect;

  /// 寄合単位の共有アルバムへの登録（2026-08-30追加）。画像・動画
  /// メッセージのみ呼び出し元がコールバックを渡し、それ以外の
  /// contentTypeではnullのままメニュー項目自体を出さない。
  final VoidCallback? onAddToAlbum;

  /// 添付付きのメッセージだけ渡される、添付の共有（2026-10-31追加）。
  final VoidCallback? onShare;
  final VoidCallback? onForward;

  /// 他の住人のメッセージの通報（2026-11-22追加）。自分のメッセージ等ではnull。
  final VoidCallback? onReport;

  @override
  State<_MessageBubbleTapArea> createState() => _MessageBubbleTapAreaState();
}

class _MessageBubbleTapAreaState extends State<_MessageBubbleTapArea> {
  final _highlightIndex = ValueNotifier<int>(-1);
  TransitionedOverlayHandle? _overlay;
  DragMenuGeometry? _dragMenuGeometry;
  Offset? _pressStart;

  /// 動き無しで開いたメニューか。閉じる時も、動き無しで直ちに外す（2026-12-14）。
  bool _overlayInstant = false;
  List<({_MessageMenuAction action, String label, IconData icon})>
  _dragMenuItems = const [];

  @override
  void dispose() {
    _removeOverlay(immediate: true);
    _highlightIndex.dispose();
    super.dispose();
  }

  /// 長押しメニューを閉じる。閉じる動き（アプリの画面遷移の設定に従う、2026-11-21）を
  /// 再生してから取り除く。`dispose`の中など、動きを待てない時は[immediate]で直ちに外す。
  void _removeOverlay({bool immediate = false}) {
    _dragMenuGeometry = null;
    if (immediate || _overlayInstant) {
      // 動き中のメニューが、破棄した強調の通知を触らないよう、直ちに外す。
      _overlay?.removeNow();
      _overlay = null;
    } else {
      // 閉じ始めても参照は保つ（動きの間に破棄された時、直ちに外す為）。
      _overlay?.close();
    }
  }

  /// メニュー項目の並び（`onReact`/`onEdit`/`onUnsend`のnull有無・
  /// [_MessageBubbleTapArea.canSelect]によるガードを含む）。右クリックの
  /// `showMenu`・長押しのドラッグメニュー両方で共有する（2026-08-09切り出し）。
  List<({_MessageMenuAction action, String label, IconData icon})>
  _buildMenuItems() {
    final strings = widget.strings;
    return [
      (
        action: _MessageMenuAction.reply,
        label: strings.chatReplyAction,
        icon: Icons.reply_outlined,
      ),
      if (widget.onReact != null)
        (
          action: _MessageMenuAction.react,
          label: strings.chatReactAction,
          icon: Icons.add_reaction_outlined,
        ),
      if (widget.onEdit != null)
        (
          action: _MessageMenuAction.edit,
          label: strings.chatEditAction,
          icon: Icons.edit_outlined,
        ),
      if (widget.onUnsend != null)
        (
          action: _MessageMenuAction.unsend,
          label: strings.chatUnsendAction,
          icon: Icons.undo,
        ),
      if (widget.onTogglePin != null)
        (
          action: _MessageMenuAction.pin,
          label: widget.isPinned
              ? strings.chatUnpinAction
              : strings.chatPinAction,
          icon: Icons.push_pin_outlined,
        ),
      (
        action: _MessageMenuAction.copy,
        label: strings.chatCopyAction,
        icon: Icons.copy_outlined,
      ),
      (
        action: _MessageMenuAction.partialCopy,
        label: strings.chatPartialCopyAction,
        icon: Icons.highlight_alt_outlined,
      ),
      if (widget.canSelect) ...[
        (
          action: _MessageMenuAction.select,
          label: strings.chatSelectAction,
          icon: Icons.checklist,
        ),
        (
          action: _MessageMenuAction.screenshot,
          label: strings.chatScreenshotAction,
          icon: Icons.screenshot_outlined,
        ),
      ],
      if (widget.onSummarySelect != null)
        (
          action: _MessageMenuAction.summarise,
          label: strings.chatSummaryAction,
          icon: Icons.summarize_outlined,
        ),
      if (widget.onAddToAlbum != null)
        (
          action: _MessageMenuAction.addToAlbum,
          label: strings.chatAddToAlbumAction,
          icon: Icons.photo_album_outlined,
        ),
      if (widget.onShare != null)
        (
          action: _MessageMenuAction.share,
          label: strings.mediaShareTooltip,
          icon: Icons.share_outlined,
        ),
      if (widget.onForward != null)
        (
          action: _MessageMenuAction.forward,
          label: strings.mediaForwardTooltip,
          icon: kForwardIcon,
        ),
      if (widget.onReport != null)
        (
          action: _MessageMenuAction.report,
          label: strings.reportAction,
          icon: Icons.flag_outlined,
        ),
    ];
  }

  /// 右クリック・ドラッグメニュー双方から呼ばれるアクションの実行本体
  /// （2026-08-09切り出し）。
  Future<void> _handleAction(
    BuildContext context,
    _MessageMenuAction? action,
    Offset globalPosition,
  ) async {
    if (!context.mounted) return;
    switch (action) {
      case _MessageMenuAction.reply:
        widget.onReply();
      case _MessageMenuAction.edit:
        widget.onEdit?.call();
      case _MessageMenuAction.unsend:
        widget.onUnsend?.call();
      case _MessageMenuAction.react:
        // 長押しメニューは吹き出しの上に出るため、離した位置（メニュー項目の上）を基準にすると
        // 吹き出しから離れすぎる。吹き出しのすぐ下に出す（2026-11-14）。
        final emoji = await _pickReactionEmoji(
          context,
          _reactionAnchorBelowBubble(context) ?? globalPosition,
          widget.customEmojis,
        );
        if (emoji != null) widget.onReact?.call(emoji);
      case _MessageMenuAction.pin:
        widget.onTogglePin?.call();
      case _MessageMenuAction.copy:
        widget.onCopySelect?.call();
      case _MessageMenuAction.partialCopy:
        widget.onPartialCopySelect?.call();
      case _MessageMenuAction.select:
        widget.onSelect?.call();
      case _MessageMenuAction.screenshot:
        widget.onScreenshotSelect?.call();
      case _MessageMenuAction.summarise:
        widget.onSummarySelect?.call();
      case _MessageMenuAction.addToAlbum:
        widget.onAddToAlbum?.call();
      case _MessageMenuAction.share:
        widget.onShare?.call();
      case _MessageMenuAction.forward:
        widget.onForward?.call();
      case _MessageMenuAction.report:
        widget.onReport?.call();
      case null:
        break;
    }
  }

  /// この吹き出しの左下（すぐ下）の位置。取れなければnull。
  Offset? _reactionAnchorBelowBubble(BuildContext context) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached) return null;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    return Offset(rect.left, rect.bottom + 4);
  }

  /// 長押し・右クリックのメニューを開く。「プルダウン」と同じ操作（2026-12-02）: 押したまま項目へ
  /// なぞって離すと選べる。ほとんど動かさずに離した時、項目の外で離した時は開いたままになり、
  /// 項目をタップして選ぶ。外側をタップすると閉じる。右クリックは、カーソルの位置から下へ開く。
  void _openDragMenu(
    BuildContext context,
    Offset globalPosition, {
    bool atPointer = false,
    bool instant = false,
  }) {
    _pressStart = globalPosition;
    _overlayInstant = instant;
    final items = _buildMenuItems();
    final brightness = Theme.of(context).brightness;
    // 他のポップアップ（アルバム・＋ボタン・語らいの長押しメニュー）と同じ、UIスタイルに
    // 沿った見た目にする（2026-11-14）。
    final uiStyle = ProviderScope.containerOf(context).read(appUiStyleProvider);
    final foreground = popupCardForeground(context, brightness, uiStyle);
    final accent = Theme.of(context).colorScheme.primary;
    final border = uiStyle == AppUiStyle.block ? BlockTheme.borderWidth : 1.0;
    const hPad = 8.0;
    const vPad = 4.0;
    final inset = border + hPad;
    final overlayBox =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final screenSize = overlayBox.size;
    final textStyle = Theme.of(context).textTheme.bodyLarge!;
    final textScaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);

    var maxLabelWidth = 0.0;
    for (final item in items) {
      final painter = TextPainter(
        text: TextSpan(text: item.label, style: textStyle),
        textDirection: direction,
        textScaler: textScaler,
      )..layout();
      if (painter.width > maxLabelWidth) maxLabelWidth = painter.width;
    }
    // アイコン（24）・間隔（12）・項目の左右の余白（4×2）・カードの内側の余白の分を足す。
    final menuWidth = (maxLabelWidth + 24 + 12 + 8 + inset * 2 + 8).clamp(
      160.0,
      300.0,
    );
    final menuHeight = kDragMenuItemHeight * items.length + (border + vPad) * 2;

    // 長押し座標そのものにメニューの左上を合わせると指がメニューに重なって
    // 選びにくい為、＋ボタンの添付ポップアップ（AttachmentPopupButton.
    // _onPointerDown）と同じく、押した座標より少し上に離して表示する
    // （2026-08-11変更）。
    const screenPad = 8.0;
    final left = globalPosition.dx.clamp(
      screenPad,
      screenSize.width - menuWidth - screenPad,
    );
    final top =
        (atPointer ? globalPosition.dy : globalPosition.dy - menuHeight - 8)
            .clamp(screenPad, screenSize.height - menuHeight - screenPad);

    // 当たり判定は、項目が並ぶ内側の領域だけで取る。
    final geometry = DragMenuGeometry(
      left: left + inset,
      top: top + border + vPad,
      width: menuWidth - inset * 2,
      itemCount: items.length,
    );
    _dragMenuItems = items;
    _dragMenuGeometry = geometry;
    _highlightIndex.value = -1;

    // 右クリックで開く時は、出現の動きを付けない（2026-12-14）。押したまま項目へなぞる
    // 操作では、動きの間、項目が拡大・半透明で、当たり判定は有効なのに見えず、ポインターも
    // 指の形にならない（ポップで約0.2秒）。長押しは約0.5秒待つ間に動きが終わっているので、
    // 動きを残す。
    _overlay = showTransitionedOverlayHandle(
      Overlay.of(context),
      transitionBuilder: instant ? (animation, child) => child : null,
      builder: (_, _) => Stack(
        children: [
          // メニュー表示中、下のメッセージ一覧が誤って反応しないようにする
          // バリア（showMenuのルートが持つ効果に近づける）。
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _removeOverlay,
              child: const ColoredBox(color: Colors.transparent),
            ),
          ),
          Positioned(
            left: left,
            top: top,
            width: menuWidth,
            child: Container(
              decoration: popupCardDecoration(context, brightness, uiStyle),
              padding: const EdgeInsets.symmetric(
                horizontal: hPad,
                vertical: vPad,
              ),
              child: Material(
                color: Colors.transparent,
                child: ValueListenableBuilder<int>(
                  valueListenable: _highlightIndex,
                  builder: (_, highlighted, _) => Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < items.length; i++)
                        // 押したまま項目へなぞる間も、指の形にする（2026-12-14）。
                        MouseRegion(
                          cursor: SystemMouseCursors.click,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              _removeOverlay(immediate: true);
                              _handleAction(
                                context,
                                items[i].action,
                                globalPosition,
                              );
                            },
                            child: Container(
                              height: kDragMenuItemHeight,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              decoration: appBoxDecoration(
                                context,
                                borderRadius: BorderRadius.circular(8),
                                color: i == highlighted
                                    ? accent.withValues(alpha: 0.18)
                                    : Colors.transparent,
                              ),
                              child: Row(
                                children: [
                                  Icon(items[i].icon, color: foreground),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      items[i].label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textStyle.copyWith(
                                        color: foreground,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _onLongPressMoveUpdate(LongPressMoveUpdateDetails details) {
    final geometry = _dragMenuGeometry;
    if (geometry == null) return;
    _highlightIndex.value = geometry.hitTest(details.globalPosition);
  }

  void _onLongPressEnd(BuildContext context, LongPressEndDetails details) =>
      _finishDragMenu(context, details.globalPosition);

  /// 指（またはマウスのボタン）を離した位置で、項目を選ぶか、開いたままにするかを決める。
  /// 長押しと右クリックの押したまま選択で共通。
  void _finishDragMenu(BuildContext context, Offset position) {
    final geometry = _dragMenuGeometry;
    final items = _dragMenuItems;
    if (geometry == null) return;
    final start = _pressStart;
    // ほとんど動かさずに離した時は、開いたままにして、項目のタップを待つ。
    if (start != null && (position - start).distance < 12) {
      _highlightIndex.value = -1;
      return;
    }
    final index = geometry.hitTest(position);
    _highlightIndex.value = -1;
    // 項目の外で離した時も、開いたままにする。
    if (index < 0) return;
    _removeOverlay(immediate: true);
    _handleAction(context, items[index].action, position);
  }

  /// 右ボタンを押している間（2026-12-14）。長押しと同じく、押したまま項目へなぞって
  /// 離すと選べる。ほとんど動かさずに離した時は開いたままで、項目をクリックして選ぶ。
  /// 長押しのジェスチャーは右ボタンを扱えないので、ポインターを直接見る。
  bool _secondaryHeld = false;

  void _onPointerDown(BuildContext context, PointerDownEvent event) {
    if (event.buttons != kSecondaryButton) return;
    _secondaryHeld = true;
    _openDragMenu(context, event.position, atPointer: true, instant: true);
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (!_secondaryHeld) return;
    final geometry = _dragMenuGeometry;
    if (geometry == null) return;
    _highlightIndex.value = geometry.hitTest(event.position);
  }

  void _onPointerUp(BuildContext context, PointerUpEvent event) {
    if (!_secondaryHeld) return;
    _secondaryHeld = false;
    _finishDragMenu(context, event.position);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (event) => _onPointerDown(context, event),
      onPointerMove: _onPointerMove,
      onPointerUp: (event) => _onPointerUp(context, event),
      onPointerCancel: (_) => _secondaryHeld = false,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onLongPressStart: (details) =>
            _openDragMenu(context, details.globalPosition, atPointer: true),
        onLongPressMoveUpdate: _onLongPressMoveUpdate,
        onLongPressEnd: (details) => _onLongPressEnd(context, details),
        onLongPressCancel: _removeOverlay,
        child: widget.child,
      ),
    );
  }
}

/// 左スワイプ（軽く=返信、最後まで=編集。編集は[canEdit]がtrueの時のみ）を
/// 扱う。メニューを開く長押し/右クリックは吹き出し本体
/// （[_MessageBubbleTapArea]）側に分離済み（2026-07-29変更）。吹き出し横の
/// 余白の長押しによる自動スクロールは2026-08-12に、ミドルクリックによる
/// 自動スクロールは2026-08-20に、それぞれ廃止した。
/// 選択モード中（[ChatScreen]の範囲選択削除）は使わない（_MessageRow.build参照）。
class _MessageInteractions extends StatefulWidget {
  const _MessageInteractions({
    required this.child,
    required this.canEdit,
    required this.onReply,
    this.onEdit,
  });

  final Widget child;
  final bool canEdit;
  final VoidCallback onReply;
  final VoidCallback? onEdit;

  @override
  State<_MessageInteractions> createState() => _MessageInteractionsState();
}

class _MessageInteractionsState extends State<_MessageInteractions> {
  /// クランプ前の生の累積ドラッグ量。負値（左方向）は返信/編集用の
  /// [_dragExtent]、正値（右方向）は[InteractiveSwipeBackScope]への中継に
  /// それぞれ使う。往復ドラッグでも同じ生データから矛盾なく導出出来るよう、
  /// あえて2つの値に分けずこれ1つで管理する（2026-09-07変更）。
  double _rawDx = 0;

  static const _replyThreshold = -48.0;
  static const _editThreshold = -120.0;

  double get _minDrag => widget.canEdit ? _editThreshold : _replyThreshold;

  double get _dragExtent => _rawDx.clamp(_minDrag, 0.0);

  /// このドラッグで中継を開始した[InteractiveSwipeBackController]。終了・
  /// キャンセル・破棄のどれでも必ず手放す（開始だけで終了されないと、中継先が
  /// Navigatorへ通知する設定の場合に全画面がタッチ不能になる、2026-10-07）。
  InteractiveSwipeBackController? _relaying;

  @override
  void dispose() {
    _relaying?.abandonExternalDrag();
    _relaying = null;
    super.dispose();
  }

  void _onDragStart(DragStartDetails details) {
    final swipeBack = InteractiveSwipeBackScope.maybeOf(context);
    final relay = swipeBack != null && (swipeBack.relayEnabled?.call() ?? true);
    _rawDx = relay ? swipeBack.progress.value : 0;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    setState(() {
      _rawDx += details.delta.dx;
    });
    final swipeBack = InteractiveSwipeBackScope.maybeOf(context);
    if (swipeBack != null &&
        (swipeBack.isGestureActive ||
            (_rawDx > 0 && (swipeBack.relayEnabled?.call() ?? true)))) {
      // 吹き出しの上は返信/編集用の左スワイプをこのGestureDetector自身が
      // 無条件に受理してしまい、外側の背景ジェスチャー（吹き出しの無い
      // 余白では機能する）にジェスチャーアリーナ上伝播しない為、右方向の
      // ドラッグをここから直接[InteractiveSwipeBackScope]へ中継する
      // （2026-08-06追加、2026-09-07にリアルタイム追従へ変更、2026-09-14に
      // 自分のメッセージ（右寄せ表示）だけ除外していた仕様を撤廃）。
      _relaying = swipeBack;
      swipeBack.syncFromExternalDrag(
        context,
        _rawDx.clamp(0.0, double.infinity),
      );
    }
  }

  void _onDragCancel() {
    setState(() => _rawDx = 0);
    _relaying?.cancelExternalDrag();
    _relaying = null;
  }

  void _onDragEnd(DragEndDetails details) {
    final reachedEdit = widget.canEdit && _dragExtent <= _editThreshold;
    final reachedReply = !reachedEdit && _dragExtent <= _replyThreshold;
    setState(() => _rawDx = 0);
    final relaying = _relaying;
    _relaying = null;
    if (reachedEdit || reachedReply) {
      // 右へ引いてから左へ戻して返信/編集に達した場合も、開始済みの中継は
      // 必ず終了させる（以前はここで終了を呼ばず、Navigatorへの通知が残って
      // アプリ全体がタッチ不能になっていた、2026-10-07）。
      relaying?.cancelExternalDrag();
      if (reachedEdit) {
        widget.onEdit?.call();
      } else {
        widget.onReply();
      }
    } else {
      relaying?.endExternalDrag(context, details.primaryVelocity);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      // 吹き出しの余白（アイコン側の空きスペース等）も同じ行なら反応するよう、
      // 実際に何か描画されている領域だけでなくAlign/Padding込みの行全体を
      // ヒットテスト対象にする（既定のdeferToChildだと、余白部分は下の
      // レンダーオブジェクトが自身を消費しないため反応しない）。
      behavior: HitTestBehavior.opaque,
      onHorizontalDragStart: _onDragStart,
      onHorizontalDragUpdate: _onDragUpdate,
      onHorizontalDragEnd: _onDragEnd,
      onHorizontalDragCancel: _onDragCancel,
      child: Stack(
        children: [
          if (_dragExtent < 0)
            Positioned.fill(
              child: Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Icon(
                    widget.canEdit && _dragExtent <= _editThreshold
                        ? Icons.edit
                        : Icons.reply,
                    size: 20,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          AnimatedContainer(
            duration: _dragExtent == 0
                ? const Duration(milliseconds: 150)
                : Duration.zero,
            curve: Curves.easeOut,
            transform: Matrix4.translationValues(_dragExtent, 0, 0),
            child: widget.child,
          ),
        ],
      ),
    );
  }
}

/// 送信者の呼び名。[AppUser.effectiveNickname]（適用中の工房カードがあれば
/// そちらを優先）があればそれを表示し、未設定ならRhing Seedにフォールバックする。
class _SenderName extends ConsumerWidget {
  const _SenderName({
    required this.userId,
    required this.rhingSeed,
    this.botName,
    this.assistantOwnerId,
    this.conversationId,
    this.color,
  });

  final String userId;
  final String? rhingSeed;

  /// AIエージェント連携の投稿の持ち主（`Message.assistantOwnerId`、2026-11-09）。非nullなら
  /// 「名前（その語らいでの持ち主の呼び名）」と表示する。
  final String? assistantOwnerId;

  /// 受信Webhook由来の投稿のBOT名（`Message.botName`、2026-10-10追加）。
  /// 非null、又は[userId]が`webhook:`で始まる場合は、`users`を引かず
  /// 名前と「BOT」バッジで表示する。
  final String? botName;

  /// この送信者が使っている会話毎のプロフィールカード（2026-07-29追加）を
  /// 反映する為の会話id（一対のdmId・広場のgroupId）。nullなら標準の
  /// カードで表示する。
  final String? conversationId;

  /// 広場のカスタムロールで指定された色（`ChatScreen.senderNameColorResolver`
  /// 参照）。nullなら既定色のまま。
  final Color? color;

  /// BOTの表示名。AI連携の投稿は**持ち主の呼び名だけ**（AIの名前は出さない、2026-11-09）。
  /// 呼び名は人間の送信者と同じ規則（自分が付けた呼び名 > その語らいでの呼び名 >
  /// `@Rhing Seed`）で解決する。AIかどうかは名前の横の「AI」ラベルで示す。
  String _botLabel(WidgetRef ref) {
    final name = botName ?? 'BOT';
    final ownerId = assistantOwnerId;
    if (ownerId == null) return name;
    final owner = ref.watch(watchedUserProvider(ownerId)).value;
    return resolveDisplayName(
      alias: aliasOf(ref.watch(myContactAliasesProvider).value, ownerId),
      nickname: owner?.effectiveNicknameFor(conversationId)?.text,
      rhingSeed: owner?.rhingSeed ?? '?',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (botName != null ||
        userId.startsWith(kWebhookSenderPrefix) ||
        userId.startsWith(kBotSenderPrefix)) {
      // お便り（`system:`）は住人でもBOTでも無い運営の発信元の為、
      // 名前だけを出し「BOT」バッジは付けない（2026-10-10）。
      final isSystem = userId.startsWith(kSystemSenderPrefix);
      final style = TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: color ?? Theme.of(context).colorScheme.onSurfaceVariant,
      );
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              _botLabel(ref),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
          if (!isSystem) ...[
            const SizedBox(width: 4),
            _BotBadge(
              color: style.color!,
              label: assistantOwnerId != null
                  ? ref.watch(appStringsProvider).aiBadgeLabel
                  : 'BOT',
            ),
          ],
        ],
      );
    }
    final watched = ref.watch(watchedUserProvider(userId)).value;
    final nickname = watched?.effectiveNicknameFor(conversationId)?.text;
    // 自分が指定した呼び名があれば優先する（2026-11-06）。Rhing Seedが渡されていない場合
    // （既読の一覧など）は、住人の情報から補う（以前は「@?」になっていた、2026-11-16）。
    final label = resolveDisplayName(
      alias: aliasOf(ref.watch(myContactAliasesProvider).value, userId),
      nickname: nickname,
      rhingSeed: rhingSeed ?? watched?.rhingSeed ?? '?',
    );
    return Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: color ?? Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}

/// 受信Webhook由来の投稿の`senderId`の接頭辞（`webhook:{webhookId}`、
/// `functions/src/webhook.ts`の`webhookSenderId`と同じ、2026-10-10追加）。
const kWebhookSenderPrefix = 'webhook:';

/// bot API由来の投稿の`senderId`の接頭辞（`bot:{botId}`、
/// `functions/src/botApi.ts`の`botSenderId`と同じ、2026-11-09追加）。
const kBotSenderPrefix = 'bot:';

/// お便り（運営の発信元）の`senderId`の接頭辞（`system:official`、
/// `OfficialProfile.senderId`、2026-10-10追加）。住人（`users`）ではないため
/// 送信者の名前・アイコンは`users`を引かず、`Message.botName`・`botIconUrl`で表示する。
const kSystemSenderPrefix = 'system:';

/// 送信者名の横に出す小さな「BOT」バッジ。AI連携の投稿は[label]を「AI」にする。
class _BotBadge extends StatelessWidget {
  const _BotBadge({required this.color, this.label = 'BOT', this.fontSize = 9});

  final Color color;
  final String label;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: appBoxDecoration(
        context,
        border: Border.all(color: color.withValues(alpha: 0.7)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

/// 送信者のアイコン。蔵で設定した実際のアイコン（[AppUser.effectiveIcon]）が
/// あればそれを表示し、未設定ならRhing Seedから生成する色分けイニシャルに
/// フォールバックする。
class _SenderAvatar extends ConsumerWidget {
  const _SenderAvatar({
    required this.userId,
    required this.rhingSeed,
    this.conversationId,
    this.uiStyle = AppUiStyle.flat,
    this.size = 48,
    this.botIconUrl,
    this.assistantOwnerId,
    this.listFrame = false,
  });

  final String userId;
  final String? rhingSeed;

  /// trueで、劇画の時だけ、語らい一覧のアイコン（`FocalCircleAvatar`の`gekigaFrameColor`）と
  /// 同じ、角が尖った四角の枠で描く（既読のポップアップ、2026-12-04）。他のデザインは変えない。
  final bool listFrame;

  /// AIエージェント連携の投稿の持ち主（`Message.assistantOwnerId`、2026-11-09）。
  /// 非nullなら、アイコンは持ち主のその語らいでのアイコンを流用し、右下に小さな
  /// 「AI」マークを重ねて人間の発言と見分ける。
  final String? assistantOwnerId;

  /// お便り（`system:`）の発信元アイコンURL（`Message.botIconUrl`）。
  /// nullなら頭文字のフォールバック表示。
  final String? botIconUrl;

  /// [_SenderName.conversationId]と同じ。
  final String? conversationId;

  final AppUiStyle uiStyle;

  /// アイコンの直径（2026-08-30、ピン留めポップアップのカード用に既定48pxより
  /// 小さいサイズを指定出来るよう追加）。
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final avatar = _avatar(context, ref);
    if (assistantOwnerId == null) return avatar;
    // AI連携の投稿は、右下に小さな「AI」マークを重ねる（丸の外へ少しはみ出す）。
    final markSize = (size * 0.24).clamp(7.0, 11.0);
    // 劇画は背景を黒・文字を白にする（2026-11-09）。他は面の色に文字をのせる。
    final isGekiga = uiStyle == AppUiStyle.gekiga;
    final markBackground = isGekiga
        ? Colors.black
        : Theme.of(context).colorScheme.surface;
    final markForeground = isGekiga
        ? Colors.white
        : Theme.of(context).colorScheme.onSurface;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          avatar,
          Positioned(
            right: -size * 0.12,
            bottom: -size * 0.08,
            child: DecoratedBox(
              decoration: appBoxDecoration(
                context,
                color: markBackground,
                borderRadius: BorderRadius.circular(4),
              ),
              child: _BotBadge(
                color: markForeground,
                label: ref.watch(appStringsProvider).aiBadgeLabel,
                fontSize: markSize,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatar(BuildContext context, WidgetRef ref) {
    final ownerId = assistantOwnerId;
    final user = ownerId != null
        ? ref.watch(watchedUserProvider(ownerId)).value
        : (userId.startsWith(kWebhookSenderPrefix) ||
              userId.startsWith(kBotSenderPrefix) ||
              userId.startsWith(kSystemSenderPrefix))
        ? null
        : ref.watch(watchedUserProvider(userId)).value;
    final iconUrl = ownerId != null
        ? user?.effectiveIconFor(conversationId)?.url
        : botIconUrl ?? user?.effectiveIconFor(conversationId)?.url;
    // BOT・Webhook由来のアイコンには焦点が無い（住人のカードの構図のみ反映）。
    final iconFocal = (ownerId == null && botIconUrl != null)
        ? null
        : user?.effectiveIconFocalFor(conversationId);
    final seed = ownerId != null
        ? user?.rhingSeed
        : (rhingSeed ?? user?.rhingSeed);
    final id = (seed == null || seed.isEmpty) ? '?' : seed;
    final palette = ref.watch(avatarPaletteProvider);
    final color = palette[id.hashCode.abs() % palette.length];
    final fontSize = size / 48 * 13;
    if (listFrame && ref.watch(appUiStyleProvider) == AppUiStyle.gekiga) {
      return SizedBox(
        width: size,
        height: size,
        child: FocalCircleAvatar(
          radius: size / 2,
          gekigaFrameColor: GekigaColors.onPanel,
          url: iconUrl,
          focal: iconFocal,
          foregroundColor: gekigaTextColor(context),
          fallback: Text(
            id[0].toUpperCase(),
            style: TextStyle(
              color: gekigaTextColor(context),
              fontSize: fontSize,
            ),
          ),
        ),
      );
    }
    if (uiStyle == AppUiStyle.gekiga) {
      return GekigaPhotoFrame(
        size: size,
        focal: iconFocal,
        image: iconUrl != null ? cachedNetworkImage(iconUrl) : null,
        fallback: iconUrl != null
            ? null
            : ColoredBox(
                color: color,
                child: Center(
                  child: Text(
                    id[0].toUpperCase(),
                    style: TextStyle(color: Colors.white, fontSize: fontSize),
                  ),
                ),
              ),
      );
    }
    if (uiStyle == AppUiStyle.glass) {
      // ガラス版は背景の塗りをアクセントカラーの縁の光彩のみで表現する
      // 設計のため（`GlassSurface`参照）、フラット/劇画版のような色分け
      // 背景（`ColoredBox(color: color, ...)`）は使わず、頭文字だけを
      // `GlassAvatar`の上に乗せる（2026-09-16追加）。
      return GlassAvatar(
        size: size,
        focal: iconFocal,
        image: iconUrl != null ? cachedNetworkImage(iconUrl) : null,
        fallback: iconUrl != null
            ? null
            : Text(
                id[0].toUpperCase(),
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontSize: fontSize,
                ),
              ),
      );
    }
    if (uiStyle == AppUiStyle.block) {
      // 版画: 丸ではなく角丸の四角に、黒の太枠と硬い影（影は右・下へ少しはみ出す）。
      final theme = Theme.of(context);
      final radius = BorderRadius.circular(BlockTheme.radius);
      final inner = BorderRadius.circular(
        (BlockTheme.radius - BlockTheme.borderWidth).clamp(0.0, 100.0),
      );
      return Container(
        width: size,
        height: size,
        decoration: appBoxDecoration(
          context,
          // 透過部分に影（アクセントカラー）が透けないよう外観の面色を敷く。
          color: theme.colorScheme.surface,
          borderRadius: radius,
          border: Border.all(
            color: BlockTheme.lineColor(theme.brightness),
            width: BlockTheme.borderWidth,
          ),
          boxShadow:
              BlockTheme.shadow(theme.colorScheme.primary, theme.brightness)
                  .map(
                    (b) =>
                        BoxShadow(color: b.color, offset: const Offset(3, 3)),
                  )
                  .toList(),
        ),
        child: appClipRRect(
          context,
          borderRadius: inner,
          child: ColoredBox(
            color: iconUrl != null
                ? avatarBackdropColor(context, iconFocal)
                : Colors.transparent,
            child: iconUrl != null && iconFocal != null && !iconFocal.isDefault
                ? FocalImage(url: iconUrl, focal: iconFocal)
                : iconUrl != null
                ? AlwaysAnimatedImage(
                    child: Image(
                      image: cachedNetworkImage(iconUrl),
                      fit: BoxFit.cover,
                    ),
                  )
                : ColoredBox(
                    color: color,
                    child: Center(
                      child: Text(
                        id[0].toUpperCase(),
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: fontSize,
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      );
    }
    // 紙肌・チョークは、フラットと同じ円のまま、縁の作りだけを、それぞれのデザインにする
    // （2026-12-06、ユーザー指示）。中身（画像・頭文字）は、フラットと同じ。
    if (uiStyle == AppUiStyle.kinari || uiStyle == AppUiStyle.chalk) {
      final content = ColoredBox(
        color: iconUrl != null
            ? avatarBackdropColor(context, iconFocal)
            : Colors.transparent,
        child: iconUrl != null && iconFocal != null && !iconFocal.isDefault
            ? FocalImage(url: iconUrl, focal: iconFocal)
            : iconUrl != null
            ? AlwaysAnimatedImage(
                child: Image(
                  image: cachedNetworkImage(iconUrl),
                  fit: BoxFit.cover,
                ),
              )
            : ColoredBox(
                color: color,
                child: Center(
                  child: Text(
                    id[0].toUpperCase(),
                    style: TextStyle(color: Colors.white, fontSize: fontSize),
                  ),
                ),
              ),
      );
      if (uiStyle == AppUiStyle.chalk) {
        // チョーク: 縁を、チョークで引いた線の円にする（他の箱と同じ`blockMaterialBox`）。
        return SizedBox(
          width: size,
          height: size,
          child: blockMaterialBox(
            context,
            radius: size / 2,
            color: Colors.transparent,
            child: content,
          ),
        );
      }
      // 紙肌: 紙のへこんだ丸の窪みに、画像が嵌まる（メニューチップの帯・一覧の行と同じへこみ）。
      return SizedBox(
        width: size,
        height: size,
        child: KinariInset(
          color: Theme.of(context).colorScheme.surface,
          radius: size / 2,
          padding: const EdgeInsets.all(3),
          child: appClipOval(context, child: content),
        ),
      );
    }
    // フラットも紙に墨で書いたような細い枠付きの円にする（旧デッサン
    // スタイルの`DessinPhotoFrame`を統合、2026-08-27）。
    return Container(
      width: size,
      height: size,
      decoration: appBoxDecoration(
        context,
        shape: BoxShape.circle,
        border: Border.all(color: Theme.of(context).colorScheme.outline),
      ),
      child: appClipOval(
        context,
        child: ColoredBox(
          color: iconUrl != null
              ? avatarBackdropColor(context, iconFocal)
              : Colors.transparent,
          child: iconUrl != null && iconFocal != null && !iconFocal.isDefault
              ? FocalImage(url: iconUrl, focal: iconFocal)
              : iconUrl != null
              ? AlwaysAnimatedImage(
                  child: Image(
                    image: cachedNetworkImage(iconUrl),
                    fit: BoxFit.cover,
                  ),
                )
              : ColoredBox(
                  color: color,
                  child: Center(
                    child: Text(
                      id[0].toUpperCase(),
                      style: TextStyle(color: Colors.white, fontSize: fontSize),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

/// ファイル・動画添付メッセージの表示（[_MessageRow._attachmentContent]
/// 参照、2026-08-10改修）。以前はブロック全体のタップで即座に
/// `launchUrl`（ダウンロード相当）していたが、ポインターを乗せた時
/// （モバイルは常時）だけ右上にダウンロードボタンを出す方式に変更した。
/// Markdown（.md/.markdown）ファイルはさらに、本文をプレビュー表示出来る
/// カードにする（初期状態は高さを制限した省略表示、シェブロンで全文表示に
/// 展開、右下に常時ダウンロードボタンを表示）。
class _FileAttachmentBlock extends ConsumerStatefulWidget {
  const _FileAttachmentBlock({
    required this.metadata,
    required this.messageId,
    required this.onBubbleColor,
    required this.isGekiga,
    required this.isGlass,
    required this.isMe,
    this.onForward,
  });

  /// マークダウンのプレビューカードの転送ボタン。nullなら出さない（複数添付の中の1件は
  /// メッセージ全体の転送になってしまうため渡さない）。
  final VoidCallback? onForward;

  final MessageFileMetadata metadata;
  final String messageId;
  final Color onBubbleColor;
  final bool isGekiga;
  final bool isGlass;
  final bool isMe;

  /// Markdownプレビューを提供する上限サイズ。これを超える場合は取得・
  /// レンダリングのコストを避け、通常のファイル行にフォールバックする。
  static const _maxPreviewBytes = 1024 * 1024;

  /// マークダウンカードの横幅上限。以前は340だったが、狭さゆえに全表示時
  /// 折り返しが増えて縦に長大化する不具合が報告された（2026-08-10）ため
  /// 拡大した。
  static const _markdownCardMaxWidth = 480.0;

  /// この添付がプレビュー可能なMarkdownファイルかどうか。`_MessageRow`が
  /// `_GekigaBubble`の枠を纏わせるかどうかの判定（`_FileAttachmentBlock`
  /// が自前の枠＝`GekigaStraightMonochromeBox`を持つため、外側の枠は
  /// 二重表示になる）にも使うため、`State`内の判定ロジックと共有出来るようstaticに
  /// 切り出す（2026-08-10追加）。動画は`_attachmentContent`で別分岐に
  /// なり`_FileAttachmentBlock`自体に到達しなくなった為、`isVideo`引数は
  /// 2026-08-11に削除した。
  ///
  /// `.txt`も、同じカードで本文をプレビューする（2026-12-04、ユーザー指示）。Markdownとして
  /// 解釈せず、そのままの文字で出す（[isPlainTextFile]）。
  static bool isPreviewableTextFile(MessageFileMetadata metadata) =>
      (metadata.extension == 'md' ||
          metadata.extension == 'markdown' ||
          metadata.extension == 'txt') &&
      metadata.sizeBytes <= _maxPreviewBytes;

  /// プレビューする`.txt`（Markdownの記法を解釈しない）。
  static bool isPlainTextFile(MessageFileMetadata metadata) =>
      metadata.extension == 'txt';

  /// この添付がインライン再生プレビューを提供する音声ファイルかどうか
  /// （2026-09-12追加）。`kAllowedSoundExtensions`は着信音アップロード用に
  /// 定義された拡張子集合だが、機能に閉じたものではない汎用の値のため
  /// そのまま流用する。
  static bool isPlayableAudio(MessageFileMetadata metadata) =>
      kPlayableAudioExtensions.contains(metadata.extension) ||
      metadata.mimeType.startsWith('audio/');

  @override
  ConsumerState<_FileAttachmentBlock> createState() =>
      _FileAttachmentBlockState();
}

class _FileAttachmentBlockState extends ConsumerState<_FileAttachmentBlock>
    with AutomaticKeepAliveClientMixin {
  bool _hovering = false;
  bool _expanded = false;
  Future<String?>? _markdownFuture;

  /// URLをキーにしたMarkdown本文の取得結果キャッシュ（クラス全体で共有）。
  /// メッセージ一覧は`ScrollablePositionedList`（内部的にSliverList相当）だが、
  /// 画面外に出た`_FileAttachmentBlockState`は破棄され、再度画面内に
  /// 入ると`initState()`が再実行されて`http.get`が毎回走ってしまって
  /// いた（画像は`Image.network`のImageCacheで自動的にキャッシュされる
  /// ため、この問題が起きない）。`AutomaticKeepAliveClientMixin`（下記
  /// `wantKeepAlive`）で画面外でもStateごと保持されるようにするのが
  /// 主対応だが、同じファイルを参照する別インスタンスが現れた場合の保険
  /// として、取得結果自体もURLキーでキャッシュする（2026-08-12追加）。
  /// Markdownファイルの内容は不変前提の為、明示的な失効処理は設けない。
  static final Map<String, Future<String?>> _markdownCache = {};

  bool get _isMarkdown =>
      _FileAttachmentBlock.isPreviewableTextFile(widget.metadata);

  bool get _isAudio => _FileAttachmentBlock.isPlayableAudio(widget.metadata);

  bool get _isPdf => isPreviewablePdf(widget.metadata);

  @override
  // プレビュー付きPDFも、スクロールで画面外に出ても作り直さない（描画済みの
  // ページを捨てて白くならないように）。
  bool get wantKeepAlive =>
      _isMarkdown ||
      (_isPdf && widget.metadata.sizeBytes <= kMaxPdfThumbnailBytes);

  // --- 音声プレビュー再生（2026-09-12追加） ---

  /// 再生はアプリ全体で1つ（`audioPlaybackProvider`）が持つ。この行が破棄されても
  /// 再生は止まらない。自分のメッセージが再生中の時だけ、その状態を表示する。
  AudioPlaybackState get _playback {
    final current = ref.watch(audioPlaybackProvider);
    return current.messageId == widget.messageId
        ? current
        : AudioPlaybackState.idle;
  }

  /// ホバーの概念が無いモバイルでは、ダウンロードボタンを常時表示する
  /// （Web版もモバイルブラウザなら`defaultTargetPlatform`がこの判定になる）。
  bool get _alwaysShowDownload =>
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void initState() {
    super.initState();
    if (_isMarkdown) {
      _markdownFuture = _markdownCache.putIfAbsent(
        widget.metadata.url,
        _fetchMarkdown,
      );
    }
  }

  Future<void> _toggleAudioPlayback() => ref
      .read(audioPlaybackProvider.notifier)
      .toggle(
        messageId: widget.messageId,
        url: widget.metadata.url,
        title: widget.metadata.fileName,
      );

  Future<void> _seekAudio(Duration position) =>
      ref.read(audioPlaybackProvider.notifier).seek(position);

  static String _formatAudioDuration(Duration d) {
    final minutes = d.inMinutes;
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Future<List<int>?> _fetchMarkdownOverHttp() async {
    final response = await http
        .get(Uri.parse(widget.metadata.url))
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) return null;
    return response.bodyBytes;
  }

  Future<String?> _fetchMarkdown() async {
    try {
      // アプリ版は、ディスクキャッシュ経由で取得する（オフラインでも読める）。
      final bodyBytes = MediaCache.enabled
          ? await MediaCache.fetchBytes(widget.metadata.url)
          : await _fetchMarkdownOverHttp();
      if (bodyBytes == null) return null;
      // `response.body`はContent-Typeのcharset宣言に依存し、未指定時は
      // latin1にフォールバックする。Firebase StorageのダウンロードURLは
      // .mdファイルにcharset=utf-8を明示しない為、日本語が文字化けする
      // （2026-08-10発覚）。常にUTF-8として復号する。
      return utf8.decode(bodyBytes);
    } catch (_) {
      return null;
    }
  }

  Future<void> _download() async {
    if (!await confirmDownload(
      context,
      ref,
      fileName: widget.metadata.fileName,
    )) {
      return;
    }
    if (!mounted) return;
    await downloadWithBanner(
      context,
      ref.read(appStringsProvider),
      url: widget.metadata.url,
      fileName: widget.metadata.fileName,
    );
  }

  /// クリップボードへコピーするのみで、確認UI（スナックバー等）は出さない
  /// （2026-08-12、ポップアップでの全表示撤回と合わせてユーザー指示により
  /// スナックバー表示を取りやめた）。
  Future<void> _copyMarkdown(String markdownText) async {
    await Clipboard.setData(ClipboardData(text: markdownText));
  }

  /// 拡大表示（140px⇔360px）の高さ変化量。
  static const _expandDelta = 220.0;

  /// メッセージ一覧が`reverse: true`の為、アイテムの高さが変わると既定
  /// では画面下端が起点になり上方向へ伸びる（Sliverの座標系上、各アイテムの
  /// 「配列上の開始位置＝画面下端」が固定され、高さが変わる分は「配列上の
  /// 終了位置＝画面上端」側だけが動くため）。上端を起点に下方向へ伸びるように
  /// 見せる為、高さが変わった直後に周囲のスクロール位置を変化量の分だけ
  /// 補正する（2026-08-12追加）。`Scrollable.maybeOf`でメッセージ一覧の
  /// 祖先Scrollableを、ウィジェット階層越しに配線せず取得する
  /// （2026-08-21、`ScrollablePositionedList`移行後も内部で通常の
  /// `Scrollable`を使うため同じ手法が使えるはずだが、内部的に2本のリストを
  /// 同期させる構造のため要動作確認）。
  void _toggleExpanded() {
    final delta = _expanded ? -_expandDelta : _expandDelta;
    // 高さの変更と位置補正を同じフレームのレイアウトに入れる（2026-10-16）。
    // 以前は補正を次フレームのpostFrameCallbackで行っていた為、補正前の
    // 位置で1フレーム描かれてから跳び、一覧全体がチラついて見えた。
    final position = Scrollable.maybeOf(context)?.position;
    setState(() => _expanded = !_expanded);
    position?.jumpTo(position.pixels + delta);
  }

  /// ホバー/常時表示のダウンロードボタン。半透明の黒地＋白アイコンという
  /// 固定配色にすることで、乗っている吹き出し・カードの色（明るい/暗い
  /// どちらでも、フラット/劇画どちらでも）に関わらず視認出来るようにする。
  /// [filled]をfalseにすると、この黒丸の背景無しでアイコンだけを描く
  /// （Markdownカードのfooterはカード自体が既に配色済みで、周りに紛れる
  /// 心配が無い為、コピーアイコンと揃えて丸背景無しにする、2026-08-12
  /// 追加）。
  Widget _downloadButton({
    required bool small,
    bool filled = true,
    Color color = Colors.white,
  }) {
    final icon = Icon(Icons.download, size: small ? 16 : 18, color: color);
    if (!filled) {
      return InkWell(
        onTap: _download,
        child: Padding(padding: EdgeInsets.all(small ? 6 : 8), child: icon),
      );
    }
    return Material(
      color: Colors.black.withValues(alpha: 0.55),
      shape: appCircle(context),
      child: InkWell(
        customBorder: appCircle(context),
        onTap: _download,
        child: Padding(padding: EdgeInsets.all(small ? 6 : 8), child: icon),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_isAudio) return _withActionBar(_buildAudioRow());
    if (!_isMarkdown) return _plainWithActionBar();

    return FutureBuilder<String?>(
      future: _markdownFuture,
      builder: (context, snapshot) {
        final content = snapshot.data;
        if (snapshot.connectionState != ConnectionState.done ||
            content == null) {
          // 取得中・取得失敗時は通常のファイル行にフォールバックする。
          return _plainWithActionBar();
        }
        return _buildMarkdownCard(context, content);
      },
    );
  }

  /// プレビュー付きPDF（2026-10-30）。ファイル名の行とプレビューを、それぞれ
  /// 独立した枠で囲って縦に並べる（以前は1つの吹き出しの中に両方が入っていた）。
  /// 枠の見た目はマークダウンのカードと同じ規則（劇画=白黒ボックス、ガラス=
  /// ガラス面、フラット=塗り＋アクセント色の細い枠）。
  Widget _buildPdfBlock(BuildContext context) {
    final showIcon = _hovering || _alwaysShowDownload;
    final colorScheme = Theme.of(context).colorScheme;
    final gekigaFg = widget.isMe
        ? GekigaColors.panel
        : gekigaTextColor(context);
    final fg = widget.isGekiga ? gekigaFg : colorScheme.onSurface;
    final subFg = widget.isGekiga
        ? gekigaFg.withValues(alpha: 0.75)
        : colorScheme.onSurfaceVariant;
    final row = _pdfTappable(
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.picture_as_pdf_outlined, color: fg),
            const SizedBox(width: 8),
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.metadata.fileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: fg),
                  ),
                  Text(
                    _MessageRow._formatFileSize(widget.metadata.sizeBytes),
                    style: TextStyle(fontSize: 11, color: subFg),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    final radius = BorderRadius.circular(8);
    final Widget framedRow;
    if (widget.isGekiga) {
      framedRow = GekigaStraightMonochromeBox(isMe: widget.isMe, child: row);
    } else if (widget.isGlass) {
      framedRow = GlassSurface(
        borderRadius: radius,
        child: Material(type: MaterialType.transparency, child: row),
      );
    } else {
      framedRow = Container(
        decoration: framedCardDecoration(
          context,
          color: colorScheme.surfaceContainerHighest,
          borderRadius: radius,
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(color: Colors.transparent, child: row),
      );
    }
    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              framedRow,
              if (showIcon)
                Positioned(
                  top: -6,
                  right: -6,
                  child: _downloadButton(small: true),
                ),
            ],
          ),
          const SizedBox(height: 8),
          PdfPreviewCard(
            url: widget.metadata.url,
            fileName: widget.metadata.fileName,
            isMe: widget.isMe,
          ),
        ],
      ),
    );
  }

  /// 音声・実行ファイルなどの行の下に常に出す、転送・共有・ダウンロードのボタン
  /// （2026-11-15）。UIスタイルごとの小さな角丸の箱で、右に寄せる。
  /// このファイルだけを共有する（取得の進捗を画面の上に出す）。
  Future<void> _shareThisFile() => runWithShareProgress(
    context,
    label: ref.read(appStringsProvider).sharePreparing,
    task: (onProgress) => shareFiles([
      (
        url: widget.metadata.url,
        name: widget.metadata.fileName,
        mimeType: widget.metadata.mimeType,
      ),
    ], onProgress: onProgress),
  );

  Widget _withActionBar(Widget row) {
    // 幅は行の中身に合わせる（ボタンのために横へ広げない）。ボタンは行の右端に寄せる。
    return IntrinsicWidth(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [row, const SizedBox(height: 6), _actionBar()],
      ),
    );
  }

  /// プレビュー付きPDFは自前のブロック（ダウンロードボタン付き）なので、バーを付けない。
  Widget _plainWithActionBar() {
    final isPdfBlock =
        _isPdf && widget.metadata.sizeBytes <= kMaxPdfThumbnailBytes;
    return isPdfBlock ? _buildPlainRow() : _withActionBar(_buildPlainRow());
  }

  /// UIスタイルに沿った枠付きの小さなアイコンボタン（下のボタン行と、Markdownカードのフッターで共通）。
  Widget _framedActionButton(
    IconData icon,
    VoidCallback onTap, {
    Color? color,
  }) {
    final fg = color ?? widget.onBubbleColor;
    final scheme = Theme.of(context).colorScheme;
    final isBlock = isBlockTheme(context);
    {
      final inner = InkWell(
        customBorder: appInkShape(context, BorderRadius.circular(8)),
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: SizedBox(
          width: 36,
          height: 28,
          child: Icon(icon, size: 16, color: fg),
        ),
      );
      if (isBlock) {
        return blockMaterialBox(
          context,
          radius: 8,
          shadowOffset: const Offset(2, 2),
          color: Theme.of(context).brightness == Brightness.light
              ? Colors.white
              : scheme.surface,
          child: Material(type: MaterialType.transparency, child: inner),
        );
      }
      if (widget.isGekiga) {
        return DecoratedBox(
          decoration: appBoxDecoration(
            context,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: fg.withValues(alpha: 0.7), width: 1.5),
          ),
          child: Material(type: MaterialType.transparency, child: inner),
        );
      }
      if (widget.isGlass) {
        return GlassSurface(
          variant: GlassVariant.card,
          borderRadius: BorderRadius.circular(8),
          child: Material(type: MaterialType.transparency, child: inner),
        );
      }
      return Material(
        color: fg.withValues(alpha: 0.1),
        shape: appRoundShape(context, BorderRadius.circular(8)),
        clipBehavior: Clip.antiAlias,
        child: inner,
      );
    }
  }

  Widget _actionBar() {
    final isBlock = isBlockTheme(context);
    Widget button(IconData icon, VoidCallback onTap) =>
        _framedActionButton(icon, onTap);

    final gap = SizedBox(width: isBlock ? 8 : 6);
    return Padding(
      padding: EdgeInsets.only(right: isBlock ? 3 : 0, bottom: isBlock ? 2 : 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (widget.onForward != null) ...[
            button(kForwardIcon, widget.onForward!),
            gap,
          ],
          button(Icons.share_outlined, () => _shareThisFile()),
          gap,
          button(Icons.download, _download),
        ],
      ),
    );
  }

  Widget _buildPlainRow() {
    if (_isPdf && widget.metadata.sizeBytes <= kMaxPdfThumbnailBytes) {
      return _buildPdfBlock(context);
    }
    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _pdfTappable(
                Padding(
                  padding: const EdgeInsets.only(top: 4, right: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _isPdf
                            ? Icons.picture_as_pdf_outlined
                            : Icons.insert_drive_file_outlined,
                        color: widget.onBubbleColor,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.metadata.fileName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: widget.onBubbleColor),
                            ),
                            Text(
                              _MessageRow._formatFileSize(
                                widget.metadata.sizeBytes,
                              ),
                              style: TextStyle(
                                fontSize: 11,
                                color: widget.onBubbleColor.withValues(
                                  alpha: 0.7,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// PDFの行は、本体のタップでアプリ内ビューアを開く（ダウンロードは右上の
  /// ボタンのまま）。PDF以外はそのまま返す。
  Widget _pdfTappable(Widget child) {
    if (!_isPdf) return child;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => openPdfViewer(
          context,
          url: widget.metadata.url,
          fileName: widget.metadata.fileName,
        ),
        child: child,
      ),
    );
  }

  /// 音声ファイル添付のインライン再生行（2026-09-12追加）。`_buildPlainRow`
  /// と骨格（ファイル名・ホバー/モバイルでのダウンロードボタン）を揃え、
  /// 静的アイコン＋ファイルサイズの代わりに再生/一時停止ボタン＋シーク
  /// バー＋再生時間を表示する。波形表示は行わず単純な`Slider`のみに留める。
  Widget _buildAudioRow() {
    final playback = _playback;
    final duration = playback.duration;
    final durationMs = duration?.inMilliseconds.toDouble();
    final sliderMax = (durationMs == null || durationMs <= 0)
        ? 1.0
        : durationMs;
    final sliderValue = playback.position.inMilliseconds.toDouble().clamp(
      0.0,
      sliderMax,
    );
    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4, right: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(
                    playback.playing
                        ? Icons.pause_circle_filled
                        : Icons.play_circle_fill,
                    color: widget.onBubbleColor,
                    size: 32,
                  ),
                  padding: EdgeInsets.zero,
                  onPressed: _toggleAudioPlayback,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.metadata.fileName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: widget.onBubbleColor),
                      ),
                      SizedBox(
                        width: 160,
                        child: SliderTheme(
                          data: SliderThemeData(
                            trackHeight: 2,
                            thumbShape: RoundSliderThumbShape(
                              enabledThumbRadius: 5,
                              elevation: appElevation(context, 1),
                              pressedElevation: appElevation(context, 6),
                            ),
                            overlayShape: SliderComponentShape.noOverlay,
                            activeTrackColor: widget.onBubbleColor,
                            inactiveTrackColor: widget.onBubbleColor.withValues(
                              alpha: 0.3,
                            ),
                            thumbColor: widget.onBubbleColor,
                          ),
                          child: Slider(
                            min: 0,
                            max: sliderMax,
                            value: sliderValue,
                            onChanged: durationMs == null
                                ? null
                                : (v) => _seekAudio(
                                    Duration(milliseconds: v.round()),
                                  ),
                          ),
                        ),
                      ),
                      Text(
                        '${_formatAudioDuration(playback.position)} / '
                        '${duration == null ? '--:--' : _formatAudioDuration(duration)}',
                        style: TextStyle(
                          fontSize: 11,
                          color: widget.onBubbleColor.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMarkdownCard(BuildContext context, String markdownText) {
    final colorScheme = Theme.of(context).colorScheme;
    final gekigaFg = widget.isMe
        ? GekigaColors.panel
        : gekigaTextColor(context);
    final fg = widget.isGekiga ? gekigaFg : colorScheme.onSurface;
    final subFg = widget.isGekiga
        ? gekigaFg.withValues(alpha: 0.75)
        : colorScheme.onSurfaceVariant;

    // `ThemeData.dark()`を単体で生成すると`textTheme.bodyMedium?.fontSize`が
    // 未解決（null）のままになり`MarkdownStyleSheet.fromTheme`のassertに
    // 失敗する（2026-08-10発覚）。`MaterialApp`を経由しないと`Typography`が
    // 完全には適用されない為。実際に画面へ描画されているアプリ本体の
    // `Theme.of(context)`は必ずフォントサイズ込みで解決済みなので、これを
    // ベースにして劇画UI用の文字色だけ上書きする。
    // インラインコードの背景は塗らない（2026-10-16）。背景の高さが全角と
    // 半角で変わり、混在すると不格好に見えた為。等幅・文字色は維持する。
    final themeStyleSheet = MarkdownStyleSheet.fromTheme(Theme.of(context));
    final baseStyleSheet = themeStyleSheet.copyWith(
      code: themeStyleSheet.code?.copyWith(backgroundColor: Colors.transparent),
    );
    final markdownStyleSheet = widget.isGekiga
        ? baseStyleSheet.copyWith(
            // 本文の文字色は`gekigaFg`（isMe対応、上記参照）を使う。固定で
            // `GekigaColors.onPanel`（白）にしていると、自分が送った
            // マークダウン（カード地色が白になる、`GekigaStraightMonochromeBox`
            // 参照）で白背景に白文字となり視認できなくなる不具合があった
            // （2026-09-16修正）。
            a: baseStyleSheet.a?.copyWith(color: gekigaFg),
            p: baseStyleSheet.p?.copyWith(color: gekigaFg),
            code: baseStyleSheet.code?.copyWith(color: gekigaFg),
            h1: baseStyleSheet.h1?.copyWith(color: gekigaFg),
            h2: baseStyleSheet.h2?.copyWith(color: gekigaFg),
            h3: baseStyleSheet.h3?.copyWith(color: gekigaFg),
            h4: baseStyleSheet.h4?.copyWith(color: gekigaFg),
            h5: baseStyleSheet.h5?.copyWith(color: gekigaFg),
            h6: baseStyleSheet.h6?.copyWith(color: gekigaFg),
            em: baseStyleSheet.em?.copyWith(color: gekigaFg),
            strong: baseStyleSheet.strong?.copyWith(color: gekigaFg),
            del: baseStyleSheet.del?.copyWith(color: gekigaFg),
            blockquote: baseStyleSheet.blockquote?.copyWith(
              color: gekigaFg.withValues(alpha: 0.85),
            ),
            // 引用・コードブロックの背景は既定だと`surfaceContainerHighest`
            // （劇画テーマでは黒）になり、暗い文字色のカード（自分が送った
            // 白地のもの）で黒地に黒文字となって中身が見えなかった
            // （2026-10-16修正）。背景は塗らず、縦線・枠線で区切る。
            blockquoteDecoration: BoxDecoration(
              border: Border(
                left: BorderSide(
                  color: gekigaFg.withValues(alpha: 0.6),
                  width: 3,
                ),
              ),
            ),
            codeblockDecoration: appBoxDecoration(
              context,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: gekigaFg.withValues(alpha: 0.4)),
            ),
            listBullet: baseStyleSheet.listBullet?.copyWith(color: gekigaFg),
            tableHead: baseStyleSheet.tableHead?.copyWith(color: gekigaFg),
            tableBody: baseStyleSheet.tableBody?.copyWith(color: gekigaFg),
            horizontalRuleDecoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: gekigaFg.withValues(alpha: 0.4)),
              ),
            ),
          )
        : baseStyleSheet;

    // `.txt`は記法を解釈せず、改行と空白をそのまま出す。
    final Widget markdownBody =
        _FileAttachmentBlock.isPlainTextFile(widget.metadata)
        ? Text(
            markdownText,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: fg),
          )
        : MarkdownBody(data: markdownText, styleSheet: markdownStyleSheet);

    // Markdown本文を文字数で機械的に切ると表・リスト等の構文が壊れる恐れが
    // ある為、常にフルレンダリングした上で表示領域の高さだけを制限する。
    // 表（`Table`+`FlexColumnWidth`）はスクロール前提の縮小表示に対応して
    // おらず、単純な`ConstrainedBox(maxHeight)`で高さを強制すると制約違反で
    // 描画が壊れる（2026-08-10発覚・修正）ため、`SizedBox`で確定高さの窓を
    // 作り、その中に`SingleChildScrollView`で本来の自然な高さのまま描画
    // させてクリップする、という標準的な構成にする。
    //
    // 全表示は一度ポップアップ（`showAppDialog`）で試したが、メッセージ画面の
    // ままで拡大表示してほしいとの指摘を受け撤回した（2026-08-12）。以前の
    // 「その場で無制限に縦へ伸びる」実装ではスクロール出来ず読みにくかった
    // ため、代わりに固定高さ（360px）へ拡大した上でスクロール可能にする
    // （折り畳み時は140pxでスクロール無効のまま）。
    final body = GestureDetector(
      onTap: _toggleExpanded,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
        child: SizedBox(
          height: _expanded ? 360 : 140,
          // 拡大中は、端に達したホイールのスクロールを一覧へ渡さない。
          child: WheelScrollAbsorber(
            enabled: _expanded,
            child: SingleChildScrollView(
              physics: _expanded
                  ? const ClampingScrollPhysics()
                  : const NeverScrollableScrollPhysics(),
              child: markdownBody,
            ),
          ),
        ),
      ),
    );

    final footer = Padding(
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
      child: Row(
        children: [
          InkWell(
            onTap: _toggleExpanded,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(
                _expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                size: 16,
                color: subFg,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Icon(Icons.description_outlined, size: 16, color: subFg),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.metadata.fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: fg,
                  ),
                ),
                Text(
                  _MessageRow._formatFileSize(widget.metadata.sizeBytes),
                  style: TextStyle(fontSize: 10, color: subFg),
                ),
              ],
            ),
          ),
          _framedActionButton(
            Icons.copy_outlined,
            () => _copyMarkdown(markdownText),
            color: fg,
          ),
          const SizedBox(width: 6),
          _framedActionButton(Icons.share_outlined, _shareThisFile, color: fg),
          const SizedBox(width: 6),
          if (widget.onForward != null) ...[
            _framedActionButton(kForwardIcon, widget.onForward!, color: fg),
            const SizedBox(width: 6),
          ],
          _framedActionButton(Icons.download, _download, color: fg),
        ],
      ),
    );

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [body, footer],
    );

    if (widget.isGekiga) {
      return ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: _FileAttachmentBlock._markdownCardMaxWidth,
        ),
        child: GekigaStraightMonochromeBox(isMe: widget.isMe, child: content),
      );
    }

    // カードの実サイズ（`ConstrainedBox`の内側）に密着した枠線を持たせる
    // （2026-09-04追加、以前は吹き出し本体側の枠を流用しており密着して
    // いなかった不具合の修正）。
    final cardRadius = BorderRadius.circular(8);
    final card = widget.isGlass
        ? GlassSurface(
            borderRadius: cardRadius,
            child: Material(type: MaterialType.transparency, child: content),
          )
        : Container(
            decoration: framedCardDecoration(
              context,
              color: colorScheme.surfaceContainerHighest,
              borderRadius: cardRadius,
            ),
            clipBehavior: Clip.antiAlias,
            child: Material(color: Colors.transparent, child: content),
          );
    return ConstrainedBox(
      // 劇画スタイルと同じ幅にそろえる（2026-10-16。以前は340で、劇画の480より
      // 狭く本文が短く折り返されて読みにくかった）。
      constraints: const BoxConstraints(
        maxWidth: _FileAttachmentBlock._markdownCardMaxWidth,
      ),
      child: card,
    );
  }
}

/// 劇画スタイルの吹き出し本体。歪な平行四辺形＋他のモノクロボックス系と
/// 同じ黒外枠・白中枠・地色の3層塗り（2026-07-29追加、2026-08-09に
/// コミック風バナー形状＋単純な塗り+枠線から現在の形へ変更）。自分は
/// 白地に黒文字（外枠・中枠も反転）、相手は黒地に白文字で白黒反転する。
class _GekigaBubble extends StatelessWidget {
  const _GekigaBubble({
    required this.child,
    required this.seed,
    required this.isMe,
    required this.alignRight,
    this.skipFrame = false,
    this.horizontalPadding = 30,
    this.extraTopPadding = 0,
  });

  final Widget child;
  final int seed;
  final bool isMe;

  /// 左右の余白。縦に長い吹き出し（音声の一覧など）は、傾き（最大20px）で左上・右下の角が
  /// 中身に食い込むので、広げる。
  final double horizontalPadding;

  /// 中身を少し下げる量（上の余白に足す）。
  final double extraTopPadding;

  /// 右寄せ表示（自分・sideBySideレイアウト）かどうか。真なら吹き出しの
  /// 形状（平行四辺形の傾き）を左右反転する（2026-08-06追加）。
  final bool alignRight;

  /// 中身が既に自前の枠を持つコンテンツ（添付画像・動画プレビュー・
  /// マークダウンプレビューカード）かどうか（2026-08-10追加、2026-08-11に
  /// 動画も対象に追加）。画像は当初、傾き（skew）だけを0にして対応していた
  /// が、`distortedParallelogramVertices`は傾きとは別に四隅を`seed`で
  /// ランダムにジッターさせており（[MonochromeBoxPainter]の内側リングの
  /// inset量とズレうる）、`ClipRRect`の直線的な写真との不整合で黒い隙間が
  /// 縁からはみ出す不具合が再発した。動画プレビュー・マークダウンプレビュー
  /// カード（`_FileAttachmentBlock`）は`GekigaStraightMonochromeBox`
  /// という自前の枠を既に持っており、外側にもこの吹き出し枠を重ねると
  /// 二重表示になる。いずれも数値調整で追いかけず、モノクロボックス装飾
  /// （[CustomPaint]自体）を纏わせないことで根本的に解消する（テキスト
  /// メッセージの見た目は変えない）。
  final bool skipFrame;

  @override
  Widget build(BuildContext context) {
    if (skipFrame) {
      return child;
    }
    return CustomPaint(
      painter: _GekigaBubblePainter(
        seed: seed,
        isMe: isMe,
        alignRight: alignRight,
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          18 + extraTopPadding,
          horizontalPadding,
          18,
        ),
        child: child,
      ),
    );
  }
}

class _GekigaBubblePainter extends CustomPainter {
  const _GekigaBubblePainter({
    required this.seed,
    required this.isMe,
    required this.alignRight,
  });

  final int seed;
  final bool isMe;
  final bool alignRight;

  @override
  void paint(Canvas canvas, Size size) {
    // URLのような空白を含まない長い1行のテキストは折り返されず、吹き出しの
    // 幅がテキスト幅に応じて際限なく広がりうる（吹き出し自体に上限幅の
    // 制約は無い）。傾き量を「幅の10%」のままにすると、幅が広い吹き出しほど
    // 傾きがpadding（28px）を上回りテキストが縁からはみ出すため、絶対量を
    // 20pxで頭打ちにする（2026-08-10追加）。
    final vertices = distortedParallelogramVertices(
      size.width,
      size.height,
      seed,
      // 20→14（2026-11-15）。長いメッセージで、傾きと四隅のばらつきが重なって文字が枠にかかるため。
      skewOverride: math.min(size.width * 0.10, 14),
    );
    MonochromeBoxPainter(
      vertices: alignRight ? mirrorHorizontal(vertices, size.width) : vertices,
      thicknessBase: _kGekigaBoxBorderThickness,
      fillColor: isMe ? Colors.white : Colors.black,
      seed: seed,
      invert: isMe,
    ).paint(canvas, size);
  }

  @override
  bool shouldRepaint(covariant _GekigaBubblePainter oldDelegate) =>
      oldDelegate.seed != seed ||
      oldDelegate.isMe != isMe ||
      oldDelegate.alignRight != alignRight;
}

/// 劇画スタイルの入力欄の外枠。自分のメッセージ吹き出し（[_GekigaBubble]、
/// `isMe: true`）と同じ「歪な平行四辺形＋モノクロボックス」の意匠を使う
/// （2026-08-10追加）。メッセージと違い個別のidを持たない為、`seed`は
/// 固定値にし、入力中に形状がガタつかないようにする。
class _GekigaComposerField extends StatelessWidget {
  const _GekigaComposerField({required this.child});

  final Widget child;

  /// 固定シード。メッセージ吹き出しのようなid由来の値を持たない為、
  /// 常に同じ歪みで安定させる。
  static const _seed = 0xDA1DA1;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const _GekigaComposerFieldPainter(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        child: child,
      ),
    );
  }
}

class _GekigaComposerFieldPainter extends CustomPainter {
  const _GekigaComposerFieldPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const seed = _GekigaComposerField._seed;
    // 入力欄は横幅に対して縦が極端に短い箱になりやすく、既定の「横幅の
    // 10%」の傾きをそのまま使うと文字にかかってしまう。縦幅基準の控えめな
    // 傾きにする（2026-08-10、`_GekigaComposerField`のpaddingと合わせて
    // 文字がはみ出さない程度に調整）。但しこの値をそのまま使うと複数行
    // 入力で箱が縦に伸びるほど傾きが際限なく大きくなり、外側のPadding
    // （水平20px）を超えて文字・ぺったんアイコンが平行四辺形の外に
    // はみ出してしまうため、16.0（水平Paddingを下回る安全な値）で
    // 頭打ちにする（2026-08-11修正）。
    final vertices = mirrorHorizontal(
      distortedParallelogramVertices(
        size.width,
        size.height,
        seed,
        skewOverride: math.min(size.height * 0.12, 16.0),
      ),
      size.width,
    );
    MonochromeBoxPainter(
      vertices: vertices,
      thicknessBase: _kGekigaBoxBorderThickness,
      fillColor: Colors.white,
      seed: seed,
      invert: true,
    ).paint(canvas, size);
  }

  @override
  bool shouldRepaint(covariant _GekigaComposerFieldPainter oldDelegate) =>
      false;
}

/// 「最新メッセージへジャンプ」の下矢印ボタン（2026-10-04追加）。UIスタイル毎に
/// 見た目を変える（影は使わない）。フラット: アクセントカラー塗り＋反対色の
/// アイコン、ガラス: 不透明のガラス丸ボタン、劇画: モノクロのパネルボタン。
/// 「元のメッセージに戻る」ブロック本体（[_ReturnToMessageBlockBody]）に、下スワイプで
/// 閉じる動きを足したもの（2026-11-21）。指に合わせて下へ動いて薄くなり、一定量（または
/// 速い下向きのフリング）で閉じる。足りなければ元の位置へ戻る。
class _ReturnToMessageBlock extends StatefulWidget {
  const _ReturnToMessageBlock({
    required this.uiStyle,
    required this.label,
    required this.onPressed,
    required this.onClose,
  });

  final AppUiStyle uiStyle;
  final String label;
  final VoidCallback onPressed;
  final VoidCallback onClose;

  @override
  State<_ReturnToMessageBlock> createState() => _ReturnToMessageBlockState();
}

class _ReturnToMessageBlockState extends State<_ReturnToMessageBlock> {
  static const _closeDistance = 36.0;
  static const _closeVelocity = 400.0;
  double _dy = 0;
  bool _dragging = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onVerticalDragStart: (_) => setState(() => _dragging = true),
      onVerticalDragUpdate: (details) {
        setState(() => _dy = (_dy + details.delta.dy).clamp(0.0, 120.0));
      },
      onVerticalDragEnd: (details) {
        final close =
            _dy >= _closeDistance ||
            (details.primaryVelocity ?? 0) >= _closeVelocity;
        if (close) {
          widget.onClose();
          return;
        }
        setState(() {
          _dragging = false;
          _dy = 0;
        });
      },
      onVerticalDragCancel: () => setState(() {
        _dragging = false;
        _dy = 0;
      }),
      child: AnimatedContainer(
        duration: _dragging ? Duration.zero : const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, _dy, 0),
        child: Opacity(
          opacity: (1 - _dy / 120).clamp(0.2, 1.0),
          child: _ReturnToMessageBlockBody(
            uiStyle: widget.uiStyle,
            label: widget.label,
            onPressed: widget.onPressed,
            onClose: widget.onClose,
          ),
        ),
      ),
    );
  }
}

/// 「元のメッセージに戻る」ブロック（引用から返信先へ飛んだ後、画面の下に出す）。
/// 押すと元のメッセージへ戻り、×で閉じる。UIスタイル毎に既存のボタンの配色へ揃える。
class _ReturnToMessageBlockBody extends StatelessWidget {
  const _ReturnToMessageBlockBody({
    required this.uiStyle,
    required this.label,
    required this.onPressed,
    required this.onClose,
  });

  final AppUiStyle uiStyle;
  final String label;
  final VoidCallback onPressed;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final Color fill;
    final Color fg;
    ShapeBorder shape = appStadium(context);
    switch (uiStyle) {
      case AppUiStyle.gekiga:
        fill = GekigaColors.panel;
        fg = gekigaTextColor(context);
        shape = const RoundedRectangleBorder();
      case AppUiStyle.glass:
        fill = colorScheme.surfaceContainerHighest;
        fg = colorScheme.onSurface;
      default:
        fill = colorScheme.primary;
        fg = colorScheme.onPrimary;
    }
    final isBlock = uiStyle.isBoxed;
    if (isBlock) shape = appShape(context, BlockTheme.radius);
    final body = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          customBorder: shape,
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.keyboard_arrow_down, size: 20, color: fg),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(color: fg, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
        InkWell(
          customBorder: appCircle(context),
          onTap: onClose,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 10, 12, 10),
            child: Icon(Icons.close, size: 18, color: fg),
          ),
        ),
      ],
    );
    // 版画は太枠と硬い影の箱（影の分だけ右・下に余白）。
    if (isBlock) {
      return Padding(
        padding: const EdgeInsets.only(right: 3, bottom: 3),
        child: blockMaterialBox(context, color: fill, child: body),
      );
    }
    // 紙肌は、アクセントのへこんだ面にはめ込む（「最新へジャンプ」と同じ）。
    if (uiStyle == AppUiStyle.kinari) {
      return KinariInset(color: fill, radius: 999, depth: 2.2, child: body);
    }
    return Material(color: fill, shape: shape, child: body);
  }
}

class _JumpToLatestButton extends StatelessWidget {
  const _JumpToLatestButton({required this.uiStyle, required this.onPressed});

  final AppUiStyle uiStyle;
  final VoidCallback onPressed;

  static const double _size = 44;

  @override
  Widget build(BuildContext context) {
    switch (uiStyle) {
      case AppUiStyle.gekiga:
        return GekigaIconButton(
          icon: Icons.keyboard_arrow_down,
          onPressed: onPressed,
          size: _size,
        );
      case AppUiStyle.glass:
        return GlassIconButton(
          icon: Icons.keyboard_arrow_down,
          onPressed: onPressed,
          size: _size,
          opaque: true,
        );
      case AppUiStyle.kinari:
        final scheme = Theme.of(context).colorScheme;
        return SizedBox(
          width: _size,
          height: _size,
          child: KinariInset(
            color: scheme.primary,
            radius: _size / 2,
            depth: 2.2,
            child: InkWell(
              customBorder: appCircle(context),
              onTap: onPressed,
              child: Icon(
                Icons.keyboard_arrow_down,
                size: _size * 0.6,
                color: scheme.onPrimary,
              ),
            ),
          ),
        );
      case AppUiStyle.chalk:
      case AppUiStyle.block:
        return blockIconButton(
          context,
          icon: Icons.keyboard_arrow_down,
          onPressed: onPressed,
          size: _size,
          filled: true,
        );
      default:
        final colorScheme = Theme.of(context).colorScheme;
        return SizedBox(
          width: _size,
          height: _size,
          child: Material(
            color: colorScheme.primary,
            shape: appCircle(context),
            elevation: 0,
            child: InkWell(
              customBorder: appCircle(context),
              onTap: onPressed,
              child: Icon(
                Icons.keyboard_arrow_down,
                size: _size * 0.6,
                color: colorScheme.onPrimary,
              ),
            ),
          ),
        );
    }
  }
}

/// 会話内のメディア付きメッセージを、ビューアで巡る1枚ずつの一覧に展開する
/// （2026-10-16追加）。複数添付（`contentType: 'multi'`）は画像・動画の各要素を
/// `'$messageId#$index'`のidで1枚ずつ並べ、単一添付は従来どおり`messageId`。
List<MediaViewerItem> mediaViewerItemsOf(List<Message> mediaMessages) => [
  for (final m in mediaMessages)
    if (m.contentType == 'multi') ...[
      for (var i = 0; i < m.attachments.length; i++)
        if (m.attachments[i].isMedia)
          MediaViewerItem(
            id: '${m.messageId}#$i',
            url: m.attachments[i].url,
            contentType: m.attachments[i].isVideo ? 'video' : 'image',
            fileName: m.attachments[i].fileName,
            thumbnailUrl: m.attachments[i].thumbnailUrl,
            playbackUrl: m.attachments[i].playbackUrl,
          ),
    ] else
      MediaViewerItem(
        id: m.messageId,
        url: m.fileMetadata?.url ?? '',
        contentType: m.contentType,
        fileName: m.fileMetadata?.fileName,
        thumbnailUrl: m.fileMetadata?.thumbnailUrl,
        playbackUrl: m.fileMetadata?.playbackUrl,
      ),
];

/// 既読ポップアップ等の小さな浮遊パネルの面（2026-11-02）。UIスタイルに合わせる:
/// フラットは影無しの面、ガラスは`floating`のすりガラス、劇画は黒地に白枠の箱。
class _FloatingPopupSurface extends ConsumerWidget {
  const _FloatingPopupSurface({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uiStyle = ref.watch(appUiStyleProvider);
    final colorScheme = Theme.of(context).colorScheme;
    return switch (uiStyle) {
      AppUiStyle.gekiga => GekigaStraightMonochromeBox(
        isMe: false,
        child: Material(
          type: MaterialType.transparency,
          child: DefaultTextStyle.merge(
            style: const TextStyle(color: Colors.white),
            child: IconTheme.merge(
              data: const IconThemeData(color: Colors.white),
              child: child,
            ),
          ),
        ),
      ),
      AppUiStyle.glass => GlassSurface(
        variant: GlassVariant.floating,
        borderRadius: BorderRadius.circular(16),
        child: Material(type: MaterialType.transparency, child: child),
      ),
      // 版画: 太枠と硬い影の箱（影の分の余白を含める）。
      AppUiStyle.block || AppUiStyle.chalk => Padding(
        padding: const EdgeInsets.only(right: 4, bottom: 4),
        child: blockMaterialBox(
          context,
          color: Theme.of(context).brightness == Brightness.light
              ? Colors.white
              : colorScheme.surface,
          child: Material(type: MaterialType.transparency, child: child),
        ),
      ),
      AppUiStyle.kinari => KinariInset(
        color: colorScheme.surface,
        radius: 16,
        child: Material(type: MaterialType.transparency, child: child),
      ),
      _ => Material(
        color: colorScheme.surfaceContainerHigh,
        shape: appRoundShape(context, BorderRadius.circular(16)),
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    };
  }
}

/// メッセージ入力欄を、版画だけ太枠と硬い影の箱で囲む（他のスタイルはそのまま）。
class _ComposerBlockBox extends StatelessWidget {
  const _ComposerBlockBox({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (isKinariTheme(context)) {
      // 紙肌: へこんだ入力欄（2026-11-27）。
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: KinariInset(
          color: Theme.of(context).colorScheme.surface,
          radius: 24,
          child: Padding(
            padding: const EdgeInsets.only(left: 12),
            child: child,
          ),
        ),
      );
    }
    if (!isBlockTheme(context)) return child;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 2, 6, 6),
      child: blockMaterialBox(
        context,
        color: Theme.of(context).brightness == Brightness.light
            ? Colors.white
            : scheme.surface,
        // 入力欄の文字は、版画以外では枠が無く左端に寄せて置く。太枠の箱では、左端の文字が枠に
        // 重ならないよう、左に余白を取る（2026-11-26）。右側のぺったんのボタンの位置は変えない。
        child: Padding(padding: const EdgeInsets.only(left: 12), child: child),
      ),
    );
  }
}

/// 入力中の`:`に合うカスタム絵文字の候補（2026-12-01）。横に並べ、タップで本文へ入れる。
class _EmojiSuggestionStrip extends StatelessWidget {
  const _EmojiSuggestionStrip({
    required this.names,
    required this.paths,
    required this.onPick,
  });

  final List<String> names;
  final Map<String, String> paths;
  final void Function(String name) onPick;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        children: [
          for (final name in names)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Center(
                child: StylePill(
                  leading: (_) =>
                      CustomEmojiImage(path: paths[name] ?? '', size: 20),
                  label: ':$name:',
                  onTap: () => onPick(name),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// メンバーのアイコン（メッセージ画面の送信者アイコンと同じ、各デザインの作り）。上部の名前の行
/// （[ChatNameLine]）が使う（2026-12-07）。
class MemberAvatar extends ConsumerWidget {
  const MemberAvatar({
    required this.userId,
    required this.rhingSeed,
    required this.conversationId,
    this.size = 24,
    super.key,
  });

  final String userId;
  final String? rhingSeed;
  final String? conversationId;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) => _SenderAvatar(
    userId: userId,
    rhingSeed: rhingSeed,
    conversationId: conversationId,
    uiStyle: ref.watch(appUiStyleProvider),
    size: size,
    // 劇画は、語らい一覧と同じ、角が尖った四角の枠で囲む。
    listFrame: true,
  );
}

/// 要約のカードの中身。[text]がnullの間は読み込み中で、他は結果か失敗の理由。
class _SummaryState {
  const _SummaryState.loading() : text = null;
  const _SummaryState.done(String this.text);
  const _SummaryState.error(String this.text);

  final String? text;
}

/// 範囲の要約を出す、折りたためるカード。メッセージ画面の枠の中に重ねる。
class _SummaryCard extends StatefulWidget {
  const _SummaryCard({
    required this.state,
    required this.strings,
    required this.onClose,
    super.key,
  });

  final _SummaryState state;
  final Strings strings;
  final VoidCallback onClose;

  @override
  State<_SummaryCard> createState() => _SummaryCardState();
}

class _SummaryCardState extends State<_SummaryCard> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final text = widget.state.text;
    return _FloatingPopupSurface(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(widget.strings.chatSummaryCardTitle)),
                IconButton(
                  tooltip: '',
                  icon: Icon(_expanded ? Icons.expand_less : Icons.expand_more),
                  onPressed: () => setState(() => _expanded = !_expanded),
                ),
                IconButton(
                  tooltip: '',
                  icon: const Icon(Icons.close),
                  onPressed: widget.onClose,
                ),
              ],
            ),
            if (_expanded)
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 240),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(right: 12, bottom: 12),
                  child: text == null
                      ? Row(
                          children: [
                            const SizedBox.square(
                              dimension: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            const SizedBox(width: 12),
                            Text(widget.strings.chatSummaryLoading),
                          ],
                        )
                      : SelectionArea(child: Text(text)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
