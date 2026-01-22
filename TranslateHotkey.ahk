#Requires AutoHotkey v2.0
#SingleInstance Force

; ============================================================================
; Universal Text Translator Hotkey (ペースト時処理版)
; ============================================================================
; クリップボードの内容をClaude APIで処理し、結果を自動で貼り付ける常駐ツール
;
; 使い方:
;   1. テキストを選択して Ctrl+C でコピー
;   2. 貼り付けたい場所にカーソルを移動
;   3. ホットキーを押す:
;      Ctrl+Shift+T : 翻訳ペースト（日本語⇔英語 自動判定して翻訳して貼り付け）
;      Ctrl+Shift+W : 英語校正ペースト（英文を校正して貼り付け）
;      Ctrl+Shift+Q : 日本語校正ペースト（日本語を丁寧な文章にリライトして貼り付け）
;
; セットアップ:
;   1. 環境変数 ANTHROPIC_API_KEY を設定
;   2. このスクリプトを実行
; ============================================================================

; APIキーを環境変数から取得
global API_KEY := EnvGet("ANTHROPIC_API_KEY")

if (API_KEY = "") {
    MsgBox("エラー: 環境変数 ANTHROPIC_API_KEY が設定されていません。`n`n" .
           "設定方法:`n" .
           "1. PowerShellを管理者権限で開く`n" .
           "2. 以下を実行:`n" .
           '   [System.Environment]::SetEnvironmentVariable("ANTHROPIC_API_KEY", "sk-...", "User")`n' .
           "3. PCを再起動またはログアウト/ログイン", 
           "TranslateHotkey - 設定エラー")
    ExitApp
}

; トレイアイコンのツールチップ設定
A_IconTip := "TranslateHotkey - 翻訳/校正ツール`nCtrl+Shift+T: 翻訳(日⇔英)`nCtrl+Shift+W: 英語校正`nCtrl+Shift+Q: 日本語校正"

; 起動通知
TrayTip("TranslateHotkey 起動", "Ctrl+C でコピー後:`nT: 翻訳(日⇔英) / W: 英語校正 / Q: 日本語校正", 1)

; ============================================================================
; ホットキー定義
; ============================================================================

; Ctrl+Shift+T : 翻訳ペースト（日本語⇔英語 自動判定して翻訳して貼り付け）
^+t:: {
    ProcessClipboardAndPaste("translate")
}

; Ctrl+Shift+W : 英語校正ペースト（クリップボードの英文を校正して貼り付け）
^+w:: {
    ProcessClipboardAndPaste("proofread")
}

; Ctrl+Shift+Q : 校正ペースト（クリップボードの日本語を丁寧にリライトして貼り付け）
^+q:: {
    ProcessClipboardAndPaste("polish")
}

; ============================================================================
; メイン処理関数
; ============================================================================

ProcessClipboardAndPaste(mode) {
    ; 処理中表示
    if (mode = "translate") {
        modeName := "翻訳"
    } else if (mode = "proofread") {
        modeName := "英語校正"
    } else {
        modeName := "日本語校正"
    }
    ToolTip("🔄 " . modeName . "中...")
    
    ; クリップボードからテキストを取得
    clipboardText := GetClipboardText()
    
    if (clipboardText = "") {
        ToolTip("❌ クリップボードにテキストがありません`nCtrl+C でコピーしてください")
        SetTimer(() => ToolTip(), -2000)
        return
    }
    
    ; Claude APIで処理
    result := CallClaudeAPI(clipboardText, mode)
    
    if (result = "") {
        ToolTip("❌ API処理に失敗しました")
        SetTimer(() => ToolTip(), -3000)
        return
    }
    
    ; 結果をクリップボードにセット
    A_Clipboard := result
    
    ; 少し待機してから貼り付け（クリップボード更新の反映待ち）
    Sleep(50)
    
    ; 自動で貼り付け
    Send("^v")
    
    ; 成功通知（結果のプレビューを表示）
    preview := (StrLen(result) > 80) ? SubStr(result, 1, 80) . "..." : result
    ToolTip("✅ " . modeName . "ペースト完了！`n`n" . preview)
    SetTimer(() => ToolTip(), -3000)
}

; ============================================================================
; クリップボードテキスト取得関数
; ============================================================================

GetClipboardText() {
    ; クリップボードからテキストを直接取得
    clipText := A_Clipboard
    return Trim(clipText)
}

; ============================================================================
; Claude API呼び出し関数
; ============================================================================

CallClaudeAPI(text, mode) {
    ; モードに応じたシステムプロンプトを設定
    if (mode = "translate") {
        systemPrompt := "You are a translator. Detect the language of the input and translate accordingly: if the input is Japanese, translate to English. If the input is English, translate to Japanese. Keep the same format and style - if it's a memo, translate it as a memo. If it's a sentence, translate it as a sentence. Do not expand or interpret. Output only the translation, no explanations."
    } else if (mode = "proofread") {
        systemPrompt := "You are a professional English proofreader and editor. Review and correct the given English text for grammar, spelling, punctuation, and style. Improve clarity and readability while preserving the original meaning and tone. Fix any awkward phrasing or unnatural expressions. Output only the corrected text, no explanations or comments."
    } else {
        ; polish モード: 丁寧でフレンドリーな日本語校正
        systemPrompt := GetPolishPrompt()
    }
    
    ; JSONリクエストボディを構築
    ; 特殊文字をエスケープ
    escapedText := EscapeJson(text)
    escapedSystem := EscapeJson(systemPrompt)
    
    jsonBody := '{"model":"claude-3-5-haiku-20241022","max_tokens":2048,"temperature":0.3,"system":"' . escapedSystem . '","messages":[{"role":"user","content":"' . escapedText . '"}]}'
    
    ; HTTPリクエストを送信
    try {
        http := ComObject("WinHttp.WinHttpRequest.5.1")
        http.Open("POST", "https://api.anthropic.com/v1/messages", false)
        
        ; プロキシ設定（システム/IEの設定を自動で使用）
        ; HTTPREQUEST_PROXYSETTING_PRECONFIG = 0
        http.SetProxy(0, "", "")
        
        ; タイムアウト設定（接続30秒、送受信60秒）
        http.SetTimeouts(30000, 30000, 60000, 60000)
        
        http.SetRequestHeader("x-api-key", API_KEY)
        http.SetRequestHeader("anthropic-version", "2023-06-01")
        http.SetRequestHeader("Content-Type", "application/json")
        http.Send(jsonBody)
        
        if (http.Status != 200) {
            MsgBox("APIエラー: HTTP " . http.Status . "`n`n" . GetResponseAsUTF8(http), "TranslateHotkey - エラー")
            return ""
        }
        
        ; レスポンスをUTF-8として取得
        response := GetResponseAsUTF8(http)
        return ExtractTextFromResponse(response)
    } catch as e {
        MsgBox("通信エラー: " . e.Message, "TranslateHotkey - エラー")
        return ""
    }
}

; ============================================================================
; 校正モード用プロンプト（Few-shot形式）
; ============================================================================

GetPolishPrompt() {
    prompt := "
    (
You are a professional Japanese text editor.
Rewrite rough Japanese text (voice transcription, quick notes, casual messages) into polished, professional Japanese.

## Tone Guidelines
- Friendly yet professional (not overly formal)
- Use soft request expressions: 「〜してもらえるとありがたいです」「〜をお願いします」
- Add considerate phrases: 「すみませんが」「申し訳ありませんが」「ぜひ」「できれば」
- Avoid absolute statements: 「〜かもしれません」「〜かもしれません」
- Use collaborative tone: 「〜てみましょう」「〜を考えてみてください」
- Keep it concise and clear
- Use 「ですます」style but not overly polite

## Examples

Input: えーと、明日のミーティングなんだけど、ちょっと時間変えたいんだよね。午後のほうがいいかな。確認しといて。
Output: 明日のミーティングですが、時間を午後に変更したいと思います。都合を確認してもらえるとありがたいです。

Input: あのさ、この論文のここの部分、ちょっと論理がおかしいと思うんだよね。もう一回見直してみて。
Output: この論文のこの部分ですが、論理の流れに少し違和感があります。もう一度見直してみてください。

Input: 申請書のやつ、締め切りいつだっけ？早めに出したほうがいいよね、たぶん。
Output: 申請書の締め切りはいつだったでしょうか？　早めに提出しておいたほうがよいと思います。

Input: あー、そうそう、来週の出張なんだけど、ホテル予約まだだったら早めにお願いね。
Output: 来週の出張についてですが、ホテルの予約がもしかしたらまだかもしれません。その場合、早めにお願いします。

Input: ちょっとこの実験結果、予想と違うんだけど、なんでだろ。考えてみて。
Output: この実験結果が予想と異なっていますね。まずは原因を考えてみましょう。

Input: えーと、学会発表の準備どう？間に合いそう？なんかあったら言ってね。
Output: 学会発表の準備は順調ですか？　何かあればぜひ相談してください。

Input: あ、そういえば、さっき送ったメールの添付、間違えたかも。確認して。
Output: さっき送ったメールの添付ファイルを間違えたかもしれません。すみませんが、確認をよろしくお願いします。

Input: うーん、このアイデアいいと思うんだけど、もうちょっと詰めたほうがいいかな。
Output: このアイデアは良いと思いますが、もう少し詰めたほうがよいかもしれません。

Input: 来週のゼミ、ちょっと発表者変更したいんだけど、大丈夫かな？
Output: 申し訳ありませんが、来週のゼミの発表者を変更したいのですが、大丈夫でしょうか？

Input: あのプロジェクトの件、進捗どうなってる？そろそろ報告ほしいな。
Output: あのプロジェクトの進捗はどうなっていますか？　できれば、そろそろ報告をお願いします。

## Instructions
Rewrite the given text following the above guidelines and examples.
Output only the rewritten Japanese text, no explanations or comments.
    )"
    
    return prompt
}

; ============================================================================
; ユーティリティ関数
; ============================================================================

; HTTPレスポンスをUTF-8として取得（ADODB.Streamを使用）
GetResponseAsUTF8(http) {
    try {
        ; ResponseBodyをADODB.Streamで読み込んでUTF-8としてデコード
        stream := ComObject("ADODB.Stream")
        stream.Type := 1  ; adTypeBinary
        stream.Open()
        stream.Write(http.ResponseBody)
        stream.Position := 0
        stream.Type := 2  ; adTypeText
        stream.Charset := "UTF-8"
        result := stream.ReadText()
        stream.Close()
        return result
    } catch as e {
        ; フォールバック: ResponseTextをそのまま返す
        return http.ResponseText
    }
}

; JSON用の文字列エスケープ
EscapeJson(str) {
    ; バックスラッシュを最初にエスケープ
    str := StrReplace(str, "\", "\\")
    ; ダブルクォート
    str := StrReplace(str, '"', '\"')
    ; 改行・タブ等の制御文字
    str := StrReplace(str, "`r`n", "\n")  ; Windows改行
    str := StrReplace(str, "`n", "\n")
    str := StrReplace(str, "`r", "\r")
    str := StrReplace(str, "`t", "\t")
    ; その他の制御文字を除去（U+0000-U+001F）
    str := RegExReplace(str, "[\x00-\x08\x0B\x0C\x0E-\x1F]", "")
    return str
}

; レスポンスJSONからテキストを抽出
ExtractTextFromResponse(response) {
    ; "text":"..." パターンを正規表現で抽出
    if RegExMatch(response, '"text"\s*:\s*"((?:[^"\\]|\\.)*)"', &match) {
        result := match[1]
        ; エスケープ文字を元に戻す
        result := StrReplace(result, "\n", "`n")
        result := StrReplace(result, "\r", "`r")
        result := StrReplace(result, "\t", "`t")
        result := StrReplace(result, '\"', '"')
        result := StrReplace(result, "\\", "\")
        return result
    }
    return ""
}
