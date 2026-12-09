# DaiDai（ダイダイ）

整う、守る、私に馴染む。DaiDai

個人開発の国産メッセージアプリです。運営はRhing（屋号）です。

- Web版: https://daidai.rhing.jp
- 電話番号やメールアドレスを入力せずに登録できます。Google、Apple、パスキーでログインします。
- 広告は有りません。
- メッセージのエンドツーエンド暗号化は、まだ実装していません。

## このリポジトリについて

DaiDaiが何をしているかを誰でも確かめられるように、ソースコードを公開しています。

**オープンソースではありません。** 読むことと、確かめる目的で自分の端末で動かすことは自由です。複製して使うこと、改変、再配布、サービスの運営は許可していません。詳しくは[LICENSE](LICENSE.md)を読んでください。

配布の条件により、一部の音と書体は含めていません。ビルドする前に`tool/fill_private_assets.sh`を実行してください。

安全上の問題を見付けた場合は、公開の場に書く前にinfo@rhing.jpへ知らせてください。

## 構成

| 場所 | 内容 |
|---|---|
| `lib/` | アプリの本体。Flutter |
| `functions/` | サーバー側の処理。Cloud Functions |
| `firestore.rules`、`storage.rules` | データを読み書き出来る条件 |
| `cloudflare/` | Web版の配信 |

---

# DaiDai

A messaging app made in Japan by an independent developer, run under the trade name Rhing.

- Web app: https://daidai.rhing.jp
- You can sign up without entering a phone number or email address. Sign in with Google, Apple or a passkey.
- No advertising.
- End-to-end encryption of messages is not yet implemented.

## About this repository

The source code is public so that anyone can check what DaiDai does.

**It is not open source.** You are free to read it, and to run it on your own devices in order to check it. Reuse, modification, redistribution and running a service with it are not permitted. See [LICENSE](LICENSE.md).

Some sounds and fonts are not included because of their licences. Run `tool/fill_private_assets.sh` before building.

If you find a security issue, please tell us at info@rhing.jp before writing about it publicly.

## Layout

| Path | Contents |
|---|---|
| `lib/` | the app itself, written in Flutter |
| `functions/` | server-side code, using Cloud Functions |
| `firestore.rules`, `storage.rules` | the conditions for reading and writing data |
| `cloudflare/` | delivery of the web app |
