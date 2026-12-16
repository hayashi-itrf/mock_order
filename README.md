# Mock Order

LINEログインによるID連携と、注文時のLINE通知を備えた小規模な注文システムです。
ECサイトの注文フローを題材に、会員情報とLINEのIDをひも付けて管理する
「CRMの土台」を学ぶために個人で開発しています。

## 主な機能

- 会員登録・ログイン（`has_secure_password` による自前認証）
- 商品一覧・詳細（在庫0の商品は「売り切れ」表示）
- カート（追加・削除・合計金額）
- 在庫チェック
  - カート追加時：在庫数を超える数量は追加できない
  - カート画面：入れた後に在庫が減った明細には警告を表示
  - 注文確定時：在庫不足の明細があれば注文全体を中止してカートに戻す
- 注文確定・注文履歴・注文詳細
  - 注文明細には注文時点の商品名と単価をコピーして保持（スナップショット）
- LINE連携
  - LINEログインでLINEのIDを会員にひも付け（ID連携）
  - 公式アカウントの友だち状態を取得して保持
  - 同じLINEアカウントが他の会員に連携済みの場合は、エラー画面ではなく
    メッセージで知らせる
- 注文完了時にLINEへ注文確認を通知（Messaging API）
  - 送信結果は配信履歴として記録し、失敗しても注文自体は成立させる

## 技術スタック

- Ruby 3.3.9 / Ruby on Rails 8.1
- DB：開発環境は SQLite、本番環境は PostgreSQL（Neon）
- デプロイ：Render
- 外部API：LINEログイン、Messaging API

## データモデル（7テーブル）

| テーブル | 役割 |
|---|---|
| users | 会員 |
| products | 商品（価格・在庫） |
| line_identities | 会員とLINE IDの対応表 |
| cart_items | カートの中身 |
| orders | 注文 |
| order_items | 注文明細（注文時点の商品名・単価を保持） |
| deliveries | LINE通知の配信記録 |

## ローカルでの動かし方

```bash
bundle install
bin/rails db:prepare
bin/rails db:seed
bin/rails server
```

## デプロイ

Render（無料プラン）で公開しています。DBは Neon（PostgreSQL）です。

https://mock-order.onrender.com

※ 無料プランのため、しばらくアクセスがないとスリープ状態になり、初回アクセスに1分ほどかかります

## デモ用アカウント

seed で作成されます（本番環境にも入っています）。

- メールアドレス：demo@example.com
- パスワード：password123

## 環境変数（LINE連携を使う場合）

プロジェクトのルートに `.env` を置き、以下を設定してください（値は各自の LINE Developers コンソールで発行したもの）。

```
LINE_LOGIN_CHANNEL_ID
LINE_LOGIN_CHANNEL_SECRET
LINE_MESSAGING_CHANNEL_SECRET
LINE_MESSAGING_ACCESS_TOKEN
```

## 備考

個人の学習用プロジェクトです。実在する店舗・サービスではありません。
