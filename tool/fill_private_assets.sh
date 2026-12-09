#!/usr/bin/env bash
# このリポジトリに含めていない書体が無い時に、代わりのファイルを置く。
# `pubspec.yaml`に1ファイルずつ登録しているので、欠けたままではビルドもテストも出来ない。
# 本物のファイルが有れば、何もしない。理由は`assets/fonts/NOT_INCLUDED.md`。
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../assets/fonts"

for name in Makinas4Flat-Regular.otf Pigmo01-Regular.otf PopRumCute-Regular.otf; do
  [ -f "$name" ] && continue
  cp NotoSansJP-Regular.ttf "$name"
  echo "代わりの書体を置きました: assets/fonts/$name" >&2
done
