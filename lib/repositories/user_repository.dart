import 'dart:io' show Platform;
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth;
import '../services/app_functions.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_image_compress/flutter_image_compress.dart';

import '../models/app_user.dart';
import '../models/kiwami_subscription_status.dart';
import '../models/profile_card.dart';
import '../models/profile_material.dart';
import '../models/sound_preset.dart';
import '../models/user_invite_preview.dart';
import '../utils/image_format.dart';
import '../utils/reserved_rhing_seeds.dart';
import '../utils/retrying_stream.dart';
import '../utils/rhing_seed_format.dart';
import '../utils/user_watch_log.dart';
import '../utils/sound_upload.dart';

/// 一括停止/解除（[UserRepository.setAccountsSuspended]）の結果。
class BulkSuspendResult {
  const BulkSuspendResult({required this.changed, required this.skipped});

  /// 実際に状態を変えたユーザーid。
  final List<String> changed;

  /// 対象外にしたユーザーidと理由（`self`/`official`/`not-found`/
  /// `pending-deletion`/`admin`/`duplicate`/`invalid`）。
  final List<({String id, String reason})> skipped;
}

abstract class UserRepository {
  Future<AppUser?> getUser(String userId);

  /// 複数のuserIdからまとめて取得する（広場のメンバー一覧表示などで使う）。
  Future<List<AppUser>> getUsersByIds(List<String> userIds);

  /// 相手のプロフィール（アクティブなニックネームなど）をリアルタイムに購読する。
  Stream<AppUser?> watchUser(String userId);

  Future<void> createUser(AppUser user);
  Future<AppUser?> findByRhingSeed(String rhingSeed);
  Future<bool> isRhingSeedAvailable(String rhingSeed);

  /// Rhing Seedを[newSeed]へ変更する（Cloud Functions `changeRhingSeed`、2026-11-07）。
  /// 100日に1回まで。形式違反・使用中・予約中・間隔未満は[AppFunctionsException]。
  Future<void> changeRhingSeed(String newSeed);

  /// 次にRhing Seedを変更できる日時。まだ一度も変更していない（今すぐ変更できる）
  /// 場合はnull。
  Future<DateTime?> getRhingSeedNextChangeAt(String userId);

  Future<void> updateUser(AppUser user);

  /// 蔵の配列フィールド（icons/backgroundImages/statusMessages/nicknames/
  /// profileCards）に1件だけ原子的に追加する。[updateUser]（ローカルで組み立てた
  /// AppUser全体を`.set()`で丸ごと上書き）だと、蔵への追加操作を短時間に
  /// 複数実行した場合（例: アイコンのアップロード中にニックネームを追加するなど）、
  /// 後から完了した書き込みが先に完了した書き込みを消してしまう競合が起きうる。
  /// Firestoreの`arrayUnion`によるフィールド単位の更新はサーバー側でマージされる為、
  /// この種の競合が起きない。
  Future<void> addToProfileList(
    String userId,
    String field,
    Map<String, dynamic> value,
  );

  /// [addToProfileList]の逆（`arrayRemove`）。
  Future<void> removeFromProfileList(
    String userId,
    String field,
    Map<String, dynamic> value,
  );

  /// SNSのURLを1件、1回の書き込みで置き換える（2026-12-09追加）。
  ///
  /// 削除と追加の2回に分けると、firestore.rulesは追加の側を「件数を増やす操作」と
  /// みなす。解約して無料の上限を超える件数を持つ人は、追加が拒まれてURLが消える。
  Future<void> updateSnsLink(String userId, SnsLink link);

  /// activeIconId等、単一の値を持つフィールドを原子的に更新する。
  Future<void> setProfileField(String userId, String field, String? value);

  /// 蔵の誕生日を保存する。[birthday]がnullなら削除する（2026-10-23追加）。
  Future<void> setBirthday(String userId, Map<String, dynamic>? birthday);

  /// Rhing Seedの入力検索に出るかを保存する（2026-10-31追加、[AppUser.seedSearchable]）。
  Future<void> setSeedSearchable(String userId, bool searchable);

  /// 端末をまたいで同期する表示設定（[AppUserPreferences]）を1項目だけ
  /// ドット記法（`preferences.$field`）で部分更新する。他のフィールドや
  /// 未変更の設定項目には影響しない。
  Future<void> updateUserPreference(String userId, String field, Object? value);

  /// 会話（一対のdmId・広場のgroupId）毎に使うプロフィールカードを設定する
  /// （2026-07-29追加）。[profileCardId]がnullなら上書きを解除し、標準
  /// （[AppUser.activeProfileCardId]）に戻す。
  Future<void> setConversationProfileCard({
    required String userId,
    required String conversationId,
    required String? profileCardId,
  });

  /// プロフィールカードを1件、原子的に保存する（新規作成・既存編集の両方に使う）。
  /// idが一致するカードがあれば置き換え、無ければ追加する。
  ///
  /// [addToProfileList]/[removeFromProfileList]は値そのものの完全一致で
  /// arrayUnion/arrayRemoveする為、カードの編集は「古い値を削除」→
  /// 「新しい値を追加」という2手順が必要だった。この2手順は原子的でない上、
  /// ローカルが把握している「削除すべき古い値」がサーバー上の実データと
  /// 少しでも食い違っていると`arrayRemove`が何もせず素通りしてしまい、
  /// 古いカードが消えないまま新しいカードだけが追加される＝重複が生まれる
  /// 不具合が実際に起きていた。このメソッドはFirestoreのトランザクションで
  /// 保存直前にサーバー上の最新の配列を読み直し、idで置き換えてから書き戻す
  /// ため、ローカルの状態が古くても重複や消し忘れが起きない。
  Future<void> saveProfileCard(String userId, ProfileCard card);

  /// 工房のカードの並び順を[orderedIds]の順に変更する（2026-10-11追加）。
  /// [orderedIds]に無いカードは末尾に残し、存在しないidは無視する。
  Future<void> reorderProfileCards(String userId, List<String> orderedIds);

  /// プロフィールカードを1件、原子的に削除する。削除対象が現在の
  /// activeProfileCardIdと一致する場合は、サーバー上の最新の値で判定した上で
  /// それもあわせてクリアする（ローカルの認識が古い場合の取りこぼし防止）。
  Future<void> deleteProfileCard(String userId, String cardId);

  /// 蔵にアイコン画像をアップロードする。Firestoreへの反映は呼び出し側で
  /// [updateUser]を通じて行うこと。
  Future<ProfileMaterial> uploadIcon(String userId, Uint8List bytes);

  /// 蔵に背景画像をアップロードする。Firestoreへの反映は呼び出し側で
  /// [updateUser]を通じて行うこと。
  Future<ProfileMaterial> uploadBackgroundImage(String userId, Uint8List bytes);

  /// 着信音のカスタム音源をアップロードし、ダウンロードURLを返す
  /// （2026-09-06追加）。アップロードのたびに一意なパスへ保存する為、
  /// 以前アップロードした音源ファイルを上書き・削除することは無い
  /// （2026-09-12更新: 他の音に変更しても元のファイルが消えないように、
  /// カテゴリ固定パスへの上書き方式から変更した）。Firestoreへの反映
  /// （`AppUserPreferences.ringtoneSound`）は呼び出し側が
  /// 別途`updateUserPreference`で行うこと。
  Future<String> uploadCustomSound(
    String userId,
    SoundCategory category,
    Uint8List bytes,
    String fileName,
  );

  /// アップロード済み画像素材をStorageから削除する。
  Future<void> deleteProfileMaterial(ProfileMaterial material);

  /// 縁結びの招待リンクを外部SNSで展開（OGP）した時に見せる公開プレビュー
  /// （`userInvites/{rhingSeed}`）を、現在のアクティブなアイコン・呼び名から
  /// 同期する。蔵の更新時（[addToProfileList]等）に自動で呼ばれるほか、
  /// この機能追加より前から使っているユーザーはその同期がまだ一度も
  /// 走っていない為、縁結びページを開いた際にも呼び直してバックフィルする。
  Future<void> syncInvitePreview(String userId);

  /// 招待リンクの版識別子を書き換える（`AppUser.inviteLinkSalt`を現在時刻にする）。
  /// 画像の中心・拡大率の編集で「完了」を押した時に呼ぶ（2026-10-13）。
  Future<void> refreshInviteLink(String userId);

  /// アカウント削除を申請する。30日間は[restoreAccount]で復元出来る。
  /// 何も操作が無今ま31日経過すると、Cloud Functionsの定期処理が
  /// サーバーから全情報を完全削除する。
  Future<void> requestAccountDeletion(String userId);

  /// 削除申請中のアカウントを復元する（31日以内のみ有効）。
  Future<void> restoreAccount(String userId);

  /// アカウントを30日間の復元猶予期間を経ず、今直ぐ完全に削除する
  /// （復元不可）。[requestAccountDeletion]と違い、DM/広場への通知・
  /// メンバー除去・friends/friendRequests削除・Firebase Authアカウント削除
  /// までを1回のCloud Functions呼び出し（`deleteAccountImmediately`）で
  /// 完了させる（`functions/src/index.ts`の`deleteAccount`ヘルパーを
  /// 定期処理と共用）。認証中のユーザー自身のみ実行可能。
  Future<void> deleteAccountImmediately();

  /// 認証済みセッションを確認するたびに呼び、最終ログイン日時を更新する
  /// （管理画面向け、2026-08-12追加）。[updateUser]経由にしないのは
  /// [AppUser.lastLoginAt]のドキュメントコメント参照。
  Future<void> touchLastLogin(String userId);

  /// 管理画面向けの住人一覧をリアルタイムに購読する（暫定的に直近500件
  /// まで、2026-08-12追加）。`createdAt`未設定の既存ユーザーも含めて全件
  /// 取得出来るよう、Firestore側では並び替えず（`orderBy`はそのフィールドを
  /// 持たないドキュメントを結果から除外してしまうため）、呼び出し側で
  /// 並び替える。
  Stream<List<AppUser>> watchAllUsersForAdmin();

  /// 指定ユーザーのアカウントを停止/解除する（管理者のみ、Cloud Functions
  /// `suspendUserAccount`経由、2026-08-12追加）。
  Future<void> setAccountSuspended(String userId, bool suspended);

  /// 指定ユーザーに極み（有料プラン）を付与/解除する（管理者のみ、Cloud Functions
  /// `setKiwamiPlan`経由、2026-10-17追加）。購入の導線が出来るまでの手動の付与用。
  Future<void> setKiwamiPlan(String userId, bool kiwami);

  /// 指定ユーザーのアカウントを管理者として削除する（Cloud Functions
  /// `deleteUserAccountByAdmin`経由、2026-11-14）。[immediate]ならすぐ完全削除、
  /// そうでなければ30日の猶予に入る。長を務める広場はサーバーが自動で譲る。
  Future<void> deleteAccountAsAdmin(
    String userId, {
    required bool immediate,
    String? note,
  });

  /// 極みの契約管理（解約・カード変更）用のStripeカスタマーポータルのURLを返す
  /// （Cloud Functions `createKiwamiPortalSession`経由、2026-10-18追加）。購入による
  /// 契約が無い住人（手動付与など）は`not-found`で失敗する。
  Future<Uri> createKiwamiPortalUrl();

  /// Google Playの購入トークンをサーバーで検証し、極みを付与する（Cloud Functions
  /// `verifyPlayPurchase`経由、2026-12-05）。検証に失敗すると例外を投げる。
  Future<void> verifyPlayPurchase({
    required String productId,
    required String purchaseToken,
  });

  /// 住人の極みの契約状態をStripeから取得する（管理者のみ、Cloud Functions
  /// `getKiwamiSubscriptionStatus`経由、2026-10-18追加）。
  Future<KiwamiSubscriptionStatus> getKiwamiSubscriptionStatus(String userId);

  /// 自分の極みの契約状態（Cloud Functions `getMyKiwamiSubscriptionStatus`経由、
  /// 2026-12-11追加）。設定>アカウントの「契約の管理」のポップアップが使う。
  Future<KiwamiSubscriptionStatus> getMyKiwamiSubscriptionStatus();

  /// 自分の極みを、期間の終わりで解約する（Cloud Functions `cancelMyKiwamiSubscription`経由、
  /// 2026-12-11追加）。更新後の契約状態を返す。期間満了までは極みのまま。
  Future<KiwamiSubscriptionStatus> cancelMyKiwamiSubscription();

  /// 複数のアカウントをまとめて停止/解除する（管理者のみ、Cloud Functions
  /// `suspendUserAccounts`経由、2026-10-10追加）。1回100件まで。自分自身・
  /// 便り・不在・削除申請中、停止時は他の管理者が対象外になり、対象外にした分は
  /// [BulkSuspendResult.skipped]に理由つきで入る。
  Future<BulkSuspendResult> setAccountsSuspended(
    List<String> userIds,
    bool suspended,
  );

  /// 複数の住人にまとめて極みを付与/剥奪する（管理者のみ、Cloud Functions
  /// `setKiwamiPlans`経由）。1回100件まで。自分自身・不在・削除申請中などは
  /// [BulkSuspendResult.skipped]に理由つきで入る。
  Future<BulkSuspendResult> setKiwamiPlans(List<String> userIds, bool kiwami);

  /// 管理者が住人のプロフィール（カード）を確認する操作をサーバーに記録する
  /// （Cloud Functions `logAdminProfileView`経由、2026-10-10追加）。
  /// [reason]は`report`/`investigation`/`other`。記録に成功した時だけ
  /// 呼び出し側がカードを表示する。
  Future<void> logAdminProfileView(
    String userId, {
    required String reason,
    String note = '',
  });

  /// Googleカレンダー連携の許可状態を更新する（2026-09-01追加）。
  /// `enabled`がnullなのは初回未確認の状態のみを表し、この呼び出しからは
  /// 使わない（true=許可、false=拒否のどちらかを明示的に書き込む）。
  /// [AppUser.googleCalendarSyncEnabled]参照。
  ///
  /// [calendarId]はDaiDaiが作成した専用Googleカレンダーのidで、
  /// [AppUser.googleCalendarId]に書き込む（2026-09-23追加）。`enabled: true`
  /// にする呼び出しでは、Google側にカレンダーを作成した直後にそのidを渡す。
  /// `enabled: false`（連携解除）にする呼び出しでは、Google側のカレンダー
  /// 自体を削除した後にnullを渡し、両方のフィールドを同時にクリアする。
  Future<void> setGoogleCalendarSyncEnabled(
    String userId,
    bool enabled, {
    String? calendarId,
  });

  /// プッシュ通知の許可状態を更新する（2026-09-01追加、設定タブのトグル用）。
  /// [AppUser.pushNotificationsEnabled]参照。
  Future<void> setPushNotificationsEnabled(String userId, bool enabled);
}

class FirestoreUserRepository implements UserRepository {
  FirestoreUserRepository({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
    AppFunctions? functions,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _storage = storage ?? FirebaseStorage.instance,
       // Cloud Functions（functions/src/index.ts）はasia-northeast1に
       // デプロイしている為、呼び出し側もリージョンを明示する。
       _functions =
           functions ?? AppFunctions.instanceFor(region: 'asia-northeast1');

  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;
  final AppFunctions _functions;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  @override
  Future<AppUser?> getUser(String userId) async {
    final doc = await _users.doc(userId).get();
    if (!doc.exists) return null;
    return AppUser.fromJson(doc.data()!);
  }

  @override
  Future<List<AppUser>> getUsersByIds(List<String> userIds) async {
    if (userIds.isEmpty) return [];
    // FirestoreのwhereInは1クエリにつき最大30件の為、超える場合は分割する。
    final results = <AppUser>[];
    for (var i = 0; i < userIds.length; i += 30) {
      final chunk = userIds.skip(i).take(30).toList();
      final snapshot = await _users
          .where(FieldPath.documentId, whereIn: chunk)
          .get();
      results.addAll(snapshot.docs.map((doc) => AppUser.fromJson(doc.data())));
    }
    return results;
  }

  @override
  Stream<AppUser?> watchUser(String userId) {
    // 2026-12-13: Play版でメッセージ画面の名前がRhing Seed・頭文字の丸のまま戻らなかった件の対策。
    // ①キャッシュ由来の「文書なし」を流さない。通信が切れていて相手の文書が端末に無い間は、
    //   存在しないのではなく未取得なので、サーバーの結果が来るまで何も流さない
    //   （nullを流すと、Rhing Seedと頭文字の丸が出る）。
    // ②購読がエラーで終わっても、作り直して購読し直す（[retryingStream]）。
    // 理想は原因の確定後の修正だが、実機のログでは確かめられていない。仮説に基づく防御である。
    // 失敗の引き金を、実機で見分ける為の記録（`UserWatchLog`、2026-12-22）。idは残さない。
    final log = UserWatchLog.instance;
    var attempts = 0;
    var recoveredLogged = false;
    return retryingStream(
      () {
        attempts++;
        log.record(
          'listen',
          detail:
              'attempt=$attempts from=${StackTrace.current.toString().split('\n').take(26).map((l) => l.replaceAll(RegExp(r'\s+'), ' ').trim().replaceFirst(RegExp(r'^#\\d+ '), '')).join(' < ')}',
          signedIn: FirebaseAuth.instance.currentUser != null,
        );
        final startedAt = DateTime.now();
        var seen = 0;
        return _users
            .doc(userId)
            .snapshots(includeMetadataChanges: true)
            .map((doc) {
              // 届いた全ての通知の、最初の数件を記録する（キャッシュ由来か、文書が有るか、何ミリ秒後か）。
              // 後段の絞り込みで捨てられる「文書なし」も、ここで見える。
              if (seen < 4) {
                seen++;
                log.record(
                  'snapshot',
                  detail:
                      'exists=${doc.exists} '
                      'fromCache=${doc.metadata.isFromCache} '
                      'pendingWrites=${doc.metadata.hasPendingWrites} '
                      'afterMs=${DateTime.now().difference(startedAt).inMilliseconds}',
                );
              }
              return doc;
            })
            .where((doc) => doc.exists || !doc.metadata.isFromCache)
            .map((doc) {
              // 再購読の後に、初めて値が流れた時だけ記録する（戻った印）。
              if (attempts > 1 && !recoveredLogged) {
                recoveredLogged = true;
                log.record('recovered', detail: 'attempt=$attempts');
              }
              return doc.exists ? AppUser.fromJson(doc.data()!) : null;
            });
      },
      onError: (error) => log.record(
        'error',
        detail: error is FirebaseException
            ? 'code=${error.code}'
            : 'type=${error.runtimeType}',
        signedIn: FirebaseAuth.instance.currentUser != null,
      ),
      stallAfter: const Duration(seconds: 10),
      onStall: () => log.record(
        'stall',
        detail: 'no value or error for 10s',
        signedIn: FirebaseAuth.instance.currentUser != null,
      ),
    );
  }

  @override
  Future<void> createUser(AppUser user) async {
    // createdAtはtoJson()には含めず、新規作成のこのメソッドでのみサーバー
    // タイムスタンプをマージする（[AppUser.createdAt]のドキュメントコメント
    // 参照。updateUserが同じtoJson()を.set()で全体上書きしている為）。
    //
    // 既存ドキュメントの有無をトランザクションで確認してから作成する
    // （2026-09-24追加）。既存ユーザーが何らかの原因（2026-09-23の
    // rhingId→rhingSeedリネーム移行漏れ等）で誤って新規登録フローに
    // 流入した場合、この確認が無いと蔵の素材等の既存データが空の新規
    // ドキュメントで丸ごと上書き消失する重大な事故になる。詳細は日記.md
    // 参照。
    final ref = _users.doc(user.userId);
    await _firestore.runTransaction((transaction) async {
      final existing = await transaction.get(ref);
      if (existing.exists) {
        throw StateError(
          'users/${user.userId} already exists; refusing to overwrite '
          'via createUser (an existing account should never reach the '
          'sign-up flow).',
        );
      }
      transaction.set(ref, {
        ...user.toJson(),
        'createdAt': FieldValue.serverTimestamp(),
        'termsAgreedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<void> updateUser(AppUser user) async {
    await _users.doc(user.userId).set(user.toJson());
  }

  @override
  Future<void> addToProfileList(
    String userId,
    String field,
    Map<String, dynamic> value,
  ) async {
    await _users.doc(userId).update({
      field: FieldValue.arrayUnion([value]),
    });
    if (_invitePreviewFields.contains(field)) {
      await syncInvitePreview(userId);
    }
  }

  @override
  Future<void> removeFromProfileList(
    String userId,
    String field,
    Map<String, dynamic> value,
  ) async {
    await _users.doc(userId).update({
      field: FieldValue.arrayRemove([value]),
    });
    if (_invitePreviewFields.contains(field)) {
      await syncInvitePreview(userId);
    }
  }

  @override
  Future<void> updateSnsLink(String userId, SnsLink link) async {
    await _firestore.runTransaction((transaction) async {
      final ref = _users.doc(userId);
      final snapshot = await transaction.get(ref);
      final data = snapshot.data();
      if (data == null) return;
      final links = replaceSnsLinkById(AppUser.fromJson(data).snsLinks, link);
      transaction.update(ref, {
        'snsLinks': links.map((s) => s.toJson()).toList(),
      });
    });
    await syncInvitePreview(userId);
  }

  @override
  Future<void> setBirthday(
    String userId,
    Map<String, dynamic>? birthday,
  ) async {
    await _users.doc(userId).update({
      'birthday': birthday ?? FieldValue.delete(),
    });
  }

  @override
  Future<void> setSeedSearchable(String userId, bool searchable) async {
    await _users.doc(userId).update({'seedSearchable': searchable});
  }

  @override
  Future<void> setProfileField(
    String userId,
    String field,
    String? value,
  ) async {
    await _users.doc(userId).update({field: value});
    if (field == 'activeIconId' ||
        field == 'activeNicknameId' ||
        field == 'activeBackgroundImageId' ||
        field == 'activeStatusMessageId' ||
        field == 'activeProfileCardId') {
      await syncInvitePreview(userId);
    }
  }

  @override
  Future<void> updateUserPreference(
    String userId,
    String field,
    Object? value,
  ) async {
    await _users.doc(userId).update({'preferences.$field': value});
  }

  @override
  Future<void> setConversationProfileCard({
    required String userId,
    required String conversationId,
    required String? profileCardId,
  }) async {
    await _users.doc(userId).update({
      'conversationProfileCardId.$conversationId':
          profileCardId ?? FieldValue.delete(),
    });
  }

  @override
  Future<void> saveProfileCard(String userId, ProfileCard card) async {
    await _firestore.runTransaction((transaction) async {
      final ref = _users.doc(userId);
      final snapshot = await transaction.get(ref);
      final data = snapshot.data();
      final cards = data == null
          ? <ProfileCard>[]
          : AppUser.fromJson(data).profileCards;
      final index = cards.indexWhere((c) => c.id == card.id);
      final updated = [...cards];
      if (index == -1) {
        updated.add(card);
      } else {
        updated[index] = card;
      }
      transaction.update(ref, {
        'profileCards': updated.map((c) => c.toJson()).toList(),
      });
    });
    await syncInvitePreview(userId);
  }

  @override
  Future<void> reorderProfileCards(
    String userId,
    List<String> orderedIds,
  ) async {
    await _firestore.runTransaction((transaction) async {
      final ref = _users.doc(userId);
      final snapshot = await transaction.get(ref);
      final data = snapshot.data();
      if (data == null) return;
      final cards = AppUser.fromJson(data).profileCards;
      final reordered = reorderProfileCardsById(cards, orderedIds);
      transaction.update(ref, {
        'profileCards': reordered.map((c) => c.toJson()).toList(),
      });
    });
  }

  @override
  Future<void> deleteProfileCard(String userId, String cardId) async {
    await _firestore.runTransaction((transaction) async {
      final ref = _users.doc(userId);
      final snapshot = await transaction.get(ref);
      final data = snapshot.data();
      if (data == null) return;
      final user = AppUser.fromJson(data);
      final remaining = user.profileCards.where((c) => c.id != cardId).toList();
      final updates = <String, dynamic>{
        'profileCards': remaining.map((c) => c.toJson()).toList(),
      };
      if (user.activeProfileCardId == cardId) {
        updates['activeProfileCardId'] = null;
      }
      transaction.update(ref, updates);
    });
    await syncInvitePreview(userId);
  }

  /// 招待プレビュー（[UserInvitePreview]）の内容に影響しうる蔵の配列フィールド。
  /// [addToProfileList]/[removeFromProfileList]がこれらを変更した際は
  /// [syncInvitePreview]で同期し直す（アクティブな工房カードの背景・ステメ・
  /// SNS URLもプレビューに載せるようになった為、アイコン・ニックネームだけで
  /// なくprofileCards自体の変更も対象に含める）。
  static const _invitePreviewFields = {
    'icons',
    'nicknames',
    'backgroundImages',
    'statusMessages',
    'snsLinks',
    'profileCards',
  };

  @override
  Future<void> syncInvitePreview(String userId) async {
    final user = await getUser(userId);
    if (user == null) return;
    final preview = UserInvitePreview.fromUser(user);
    await _firestore
        .collection('userInvites')
        .doc(user.rhingSeed)
        .set(preview.toJson());
  }

  @override
  Future<AppUser?> findByRhingSeed(String rhingSeed) async {
    final seed = rhingSeed.toLowerCase();
    final snapshot = await _users
        .where('rhingSeed', isEqualTo: seed)
        .limit(1)
        .get();
    if (snapshot.docs.isNotEmpty) {
      return AppUser.fromJson(snapshot.docs.first.data());
    }
    // 変更前のSeed（60日間は新Seedへ転送）。期限切れは見つからない扱い。
    try {
      final alias = await _firestore
          .collection('rhingSeedAliases')
          .doc(seed)
          .get();
      final data = alias.data();
      if (data == null) return null;
      final expiresAt = (data['expiresAt'] as Timestamp?)?.toDate();
      if (expiresAt == null || !expiresAt.isAfter(DateTime.now())) return null;
      return await getUser(data['uid'] as String);
    } on FirebaseException {
      return null;
    }
  }

  @override
  Future<void> changeRhingSeed(String newSeed) async {
    await _functions.httpsCallable('changeRhingSeed').call({
      'newSeed': newSeed,
    });
  }

  @override
  Future<DateTime?> getRhingSeedNextChangeAt(String userId) async {
    final doc = await _users
        .doc(userId)
        .collection('private')
        .doc('seedChange')
        .get();
    final changedAt = (doc.data()?['changedAt'] as Timestamp?)?.toDate();
    if (changedAt == null) return null;
    final next = changedAt.add(
      const Duration(days: kRhingSeedChangeIntervalDays),
    );
    return next.isAfter(DateTime.now()) ? next : null;
  }

  @override
  Future<bool> isRhingSeedAvailable(String rhingSeed) async {
    if (isReservedRhingSeed(rhingSeed)) return false;
    final snapshot = await _users
        .where('rhingSeed', isEqualTo: rhingSeed.toLowerCase())
        .limit(1)
        .get();
    if (snapshot.docs.isNotEmpty) return false;
    // 変更前のSeedは60日間予約されていて取得できない（変更時はサーバー側でも検査する）。
    final alias = await _firestore
        .collection('rhingSeedAliases')
        .doc(rhingSeed.toLowerCase())
        .get();
    final expiresAt = (alias.data()?['expiresAt'] as Timestamp?)?.toDate();
    return expiresAt == null || !expiresAt.isAfter(DateTime.now());
  }

  @override
  Future<ProfileMaterial> uploadIcon(String userId, Uint8List bytes) {
    return _uploadMaterial(userId: userId, folder: 'icons', bytes: bytes);
  }

  @override
  Future<ProfileMaterial> uploadBackgroundImage(
    String userId,
    Uint8List bytes,
  ) {
    return _uploadMaterial(
      userId: userId,
      folder: 'backgroundImages',
      bytes: bytes,
    );
  }

  @override
  Future<String> uploadCustomSound(
    String userId,
    SoundCategory category,
    Uint8List bytes,
    String fileName,
  ) async {
    validateSoundUpload(bytes, fileName);
    final extension = soundExtensionOf(fileName);
    final uniqueId = _users.doc().id;
    final path = 'userSounds/$userId/${category.name}_$uniqueId.$extension';
    final ref = _storage.ref(path);
    await ref.putData(
      bytes,
      SettableMetadata(contentType: soundMimeTypeFor(extension)),
    );
    return ref.getDownloadURL();
  }

  Future<ProfileMaterial> _uploadMaterial({
    required String userId,
    required String folder,
    required Uint8List bytes,
  }) async {
    final id = _users.doc().id;
    // image_pickerはリサイズ・圧縮をせず、カメラ由来の数MB〜10MB超の生バイトを
    // そのまま返すことがある。蔵のサムネイルは72〜128px程度でしか表示しない上、
    // 巨大なJPEGのままだと読み込みが極端に遅く「真っ白」に見える一因になっていた
    // ため、WebPへの圧縮・リサイズを行う（CLAUDE.md記載の画像圧縮方針）。
    // flutter_image_compressはWindows/Linuxを未対応の為、その場合や
    // 何らかの理由で圧縮に失敗した場合は元のバイトのままアップロードする
    // （圧縮失敗でアップロード自体をブロックしない為のフォールバック）。
    // GIFはWebPに圧縮するとアニメーションが失われ1コマの静止画になって
    // しまうため、圧縮自体をスキップして元のバイトのままアップロードする。
    final isGif = isGifBytes(bytes);
    final compressed = isGif
        ? null
        : await _tryCompressToWebp(bytes, folder: folder);
    final String extension;
    final String contentType;
    if (isGif) {
      extension = 'gif';
      contentType = 'image/gif';
    } else if (compressed != null) {
      extension = 'webp';
      contentType = 'image/webp';
    } else {
      final format = rawUploadFormatFor(bytes);
      extension = format.extension;
      contentType = format.contentType;
    }
    final path = 'profileMaterials/$userId/$folder/$id.$extension';
    final ref = _storage.ref(path);
    await ref.putData(
      compressed ?? bytes,
      SettableMetadata(contentType: contentType),
    );
    final url = await ref.getDownloadURL();
    return ProfileMaterial(id: id, url: url, storagePath: path);
  }

  Future<Uint8List?> _tryCompressToWebp(
    Uint8List bytes, {
    required String folder,
  }) async {
    if (!kIsWeb && (Platform.isWindows || Platform.isLinux)) return null;
    final isIcon = folder == 'icons';
    try {
      return await FlutterImageCompress.compressWithList(
        bytes,
        minWidth: isIcon ? 512 : 1080,
        minHeight: isIcon ? 512 : 1080,
        quality: isIcon ? 85 : 80,
        format: CompressFormat.webp,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> deleteProfileMaterial(ProfileMaterial material) async {
    await _storage.ref(material.storagePath).delete();
  }

  @override
  Future<void> requestAccountDeletion(String userId) async {
    await _users.doc(userId).update({
      'accountStatus': AccountStatus.pendingDeletion.name,
      'deletionRequestedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> restoreAccount(String userId) async {
    await _users.doc(userId).update({
      'accountStatus': AccountStatus.active.name,
      'deletionRequestedAt': null,
    });
  }

  @override
  Future<void> deleteAccountImmediately() async {
    await _functions.httpsCallable('deleteAccountImmediately').call();
  }

  @override
  Future<void> refreshInviteLink(String userId) async {
    await _users.doc(userId).update({
      'inviteLinkSalt': DateTime.now().millisecondsSinceEpoch,
    });
  }

  @override
  Future<void> touchLastLogin(String userId) async {
    await _users.doc(userId).update({
      'lastLoginAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Stream<List<AppUser>> watchAllUsersForAdmin() {
    return _users
        .limit(500)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((doc) => AppUser.fromJson(doc.data())).toList(),
        );
  }

  @override
  Future<KiwamiSubscriptionStatus> getKiwamiSubscriptionStatus(
    String userId,
  ) async {
    final result = await _functions
        .httpsCallable('getKiwamiSubscriptionStatus')
        .call({'targetUserId': userId});
    return KiwamiSubscriptionStatus.fromJson(
      Map<String, dynamic>.from(result.data as Map),
    );
  }

  @override
  Future<KiwamiSubscriptionStatus> getMyKiwamiSubscriptionStatus() async {
    final result = await _functions
        .httpsCallable('getMyKiwamiSubscriptionStatus')
        .call();
    return KiwamiSubscriptionStatus.fromJson(
      Map<String, dynamic>.from(result.data as Map),
    );
  }

  @override
  Future<KiwamiSubscriptionStatus> cancelMyKiwamiSubscription() async {
    final result = await _functions
        .httpsCallable('cancelMyKiwamiSubscription')
        .call();
    return KiwamiSubscriptionStatus.fromJson(
      Map<String, dynamic>.from(result.data as Map),
    );
  }

  @override
  Future<void> verifyPlayPurchase({
    required String productId,
    required String purchaseToken,
  }) async {
    await _functions.httpsCallable('verifyPlayPurchase').call({
      'productId': productId,
      'purchaseToken': purchaseToken,
    });
  }

  @override
  Future<Uri> createKiwamiPortalUrl() async {
    final result = await _functions
        .httpsCallable('createKiwamiPortalSession')
        .call();
    return Uri.parse((result.data as Map)['url'] as String);
  }

  @override
  Future<void> setKiwamiPlan(String userId, bool kiwami) async {
    await _functions.httpsCallable('setKiwamiPlan').call({
      'targetUserId': userId,
      'kiwami': kiwami,
    });
  }

  @override
  Future<void> deleteAccountAsAdmin(
    String userId, {
    required bool immediate,
    String? note,
  }) async {
    await _functions.httpsCallable('deleteUserAccountByAdmin').call({
      'targetUserId': userId,
      'immediate': immediate,
      if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
    });
  }

  @override
  Future<void> setAccountSuspended(String userId, bool suspended) async {
    await _functions.httpsCallable('suspendUserAccount').call({
      'targetUserId': userId,
      'suspend': suspended,
    });
  }

  @override
  Future<BulkSuspendResult> setAccountsSuspended(
    List<String> userIds,
    bool suspended,
  ) => _callBulk('suspendUserAccounts', {
    'targetUserIds': userIds,
    'suspend': suspended,
  });

  @override
  Future<BulkSuspendResult> setKiwamiPlans(List<String> userIds, bool kiwami) =>
      _callBulk('setKiwamiPlans', {'targetUserIds': userIds, 'kiwami': kiwami});

  Future<BulkSuspendResult> _callBulk(
    String name,
    Map<String, dynamic> params,
  ) async {
    final result = await _functions.httpsCallable(name).call(params);
    final data = Map<String, dynamic>.from(result.data as Map);
    return BulkSuspendResult(
      changed: List<String>.from(data['changed'] as List),
      skipped: [
        for (final item in data['skipped'] as List)
          (id: (item as Map)['id'] as String, reason: item['reason'] as String),
      ],
    );
  }

  @override
  Future<void> logAdminProfileView(
    String userId, {
    required String reason,
    String note = '',
  }) async {
    await _functions.httpsCallable('logAdminProfileView').call({
      'targetUserId': userId,
      'reason': reason,
      'note': note,
    });
  }

  @override
  Future<void> setGoogleCalendarSyncEnabled(
    String userId,
    bool enabled, {
    String? calendarId,
  }) {
    return _users.doc(userId).update({
      'googleCalendarSyncEnabled': enabled,
      'googleCalendarId': calendarId,
    });
  }

  @override
  Future<void> setPushNotificationsEnabled(String userId, bool enabled) {
    return _users.doc(userId).update({'pushNotificationsEnabled': enabled});
  }
}
