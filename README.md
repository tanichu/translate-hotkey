# TranslateHotkey - 翻訳/校正ペーストツール

クリップボードの内容をClaude APIで処理し、結果を自動で貼り付けるWindows常駐ツール。

## 機能

| モード | ホットキー | 動作 |
|--------|-----------|------|
| **翻訳ペースト** | `Ctrl+Shift+T` | 日本語⇔英語を自動判定して翻訳して貼り付け |
| **英語校正ペースト** | `Ctrl+Shift+W` | クリップボードの英文を校正して貼り付け |
| **日本語校正ペースト** | `Ctrl+Shift+Q` | クリップボードの日本語を丁寧にリライトして貼り付け |

### 翻訳ペーストの例（双方向）

| 入力 | 出力 |
|------|------|
| `明日のミーティング、時間変更したい旨を伝える` | `Tell them I want to change the time for tomorrow's meeting.` |
| `I'll be late for the meeting tomorrow.` | `明日のミーティングに遅れます。` |

### 英語校正ペーストの例

| 入力（原文） | 出力（校正後） |
|--------------|----------------|
| I want to discus about the meeting tomorrow. | I want to discuss the meeting tomorrow. |
| Please confirm me the schedule. | Please confirm the schedule with me. |
| I have a question for you about the project progress. | I have a question about the project progress. |

### 日本語校正ペーストの例

音声書き起こしや勢いで書いた乱文を、丁寧でフレンドリーな文章にリライトします。

| 入力（乱文） | 出力（校正後） |
|--------------|----------------|
| えーと、明日のミーティングなんだけど、ちょっと時間変えたいんだよね。午後のほうがいいかな。確認しといて。 | 明日のミーティングですが、時間を午後に変更したいと思います。都合を確認してもらえるとありがたいです。 |
| あのさ、この論文のここの部分、ちょっと論理がおかしいと思うんだよね。もう一回見直してみて。 | この論文のこの部分ですが、論理の流れに少し違和感があります。もう一度見直してみてください。 |
| ちょっとこの実験結果、予想と違うんだけど、なんでだろ。考えてみて。 | この実験結果が予想と異なっていますね。まずは原因を考えてみましょう。 |

## 使い方

1. 任意のアプリでテキストを選択
2. `Ctrl+C` でコピー
3. 貼り付けたい場所にカーソルを移動
4. ホットキーを押す:
   - `Ctrl+Shift+T` : 翻訳して貼り付け
   - `Ctrl+Shift+W` : 英文を作成して貼り付け
   - `Ctrl+Shift+Q` : 日本語を校正して貼り付け
5. 結果が自動で貼り付けられる

## セットアップ

### 1. AutoHotkey v2 をインストール

公式サイトからダウンロード: https://www.autohotkey.com/

**重要**: v2.0以上が必要です（v1.xでは動作しません）

### 2. Anthropic APIキーを取得

1. [Anthropic Console](https://console.anthropic.com/) にアクセス
2. APIキーを作成
3. `sk-ant-...` で始まるキーをコピー

### 3. 環境変数を設定

PowerShellを**管理者権限**で開き、以下を実行:

```powershell
[System.Environment]::SetEnvironmentVariable("ANTHROPIC_API_KEY", "sk-ant-あなたのAPIキー", "User")
```

設定後、**PCを再起動**またはログアウト/ログインしてください。

### 4. スクリプトを実行

`TranslateHotkey.ahk` をダブルクリックで実行。

タスクトレイに緑の「H」アイコンが表示されれば起動成功です。

## Windows起動時に自動実行する

1. `Win + R` を押して「ファイル名を指定して実行」を開く
2. `shell:startup` と入力してEnter
3. 開いたフォルダに `TranslateHotkey.ahk` のショートカットを作成して配置

## 終了方法

タスクトレイの「H」アイコンを右クリック → `Exit`

## トラブルシューティング

### 「クリップボードにテキストがありません」と表示される

- `Ctrl+C` でコピーしてからホットキーを押してください
- 画像やファイルではなく、テキストをコピーしてください

### 「環境変数が設定されていません」エラー

- 環境変数設定後、PCを再起動しましたか？
- PowerShellを管理者権限で実行しましたか？
- APIキーが正しくコピーされていますか？

### ホットキーが反応しない

- 他のアプリが同じホットキーを使用していないか確認
- スクリプトが実行中か確認（タスクトレイにHアイコンがあるか）

### API エラーが表示される

- インターネット接続を確認
- APIキーが有効か確認（Anthropic Consoleで確認）
- API利用制限に達していないか確認

## 技術仕様

- **言語**: AutoHotkey v2.0
- **API**: Claude API (claude-3-5-haiku-20241022) - 高速モデル
- **HTTP通信**: WinHttp.WinHttpRequest.5.1

## ライセンス

MIT License
