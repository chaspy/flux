# Flux

Flux は macOS 向けの超シンプルな常駐メニューバーアプリです。  
グローバルショートカットで録音をトグルし、停止後にクラウド文字起こしを実行して、結果をクリップボードへ保存します。  
アクセシビリティ権限があり、かつテキスト入力中と判定できた場合のみ安全に自動ペーストします。

## MVPでできること

- メニューバー常駐（Dock アイコン非表示）
- グローバルショートカット `Option + Command + R` で録音開始/停止トグル
- 停止後に音声ファイルを transcription only でクラウド文字起こし
- Provider 切替:
  - Gemini
  - Azure OpenAI Whisper
- 文字起こし結果をクリップボードへ保存
- 安全条件を満たすときのみ前面アプリへ自動ペースト（Cmd+V）

## MVPでやらないこと

- 要約、整形、翻訳、会話生成
- リアルタイム（ストリーミング）文字起こし
- 自動起動、署名/公証、自動アップデート

## 技術スタック

- Swift + SwiftUI + AppKit
- AVFoundation（録音）
- Carbon `RegisterEventHotKey`（グローバルショートカット）
- URLSession（API 呼び出し）
- Keychain（API キー保管）
- 対象: macOS 14+

## 権限

### 1) マイク

初回録音時に要求します。拒否した場合は以下で有効化してください。

- System Settings > Privacy & Security > Microphone

### 2) アクセシビリティ

自動ペーストと「テキスト入力中」判定に使用します。未許可の場合は自動ペーストせず、クリップボード保存のみ行います。

- System Settings > Privacy & Security > Accessibility

Settings 画面から以下を実行できます。

- Accessibility 権限リクエスト表示
- Accessibility 設定画面を開く
- Microphone 設定画面を開く

## ビルド手順

前提:

- Xcode 15 以上
- macOS 14 以上

手順:

1. `project.yml` から Xcode プロジェクトを再生成（必要時）
   - `xcodegen generate`
2. `Flux.xcodeproj` を Xcode で開く
3. Run

このリポジトリには生成済みの `Flux.xcodeproj` も含めています。

## 設定項目

Settings... で以下を設定します。

### Provider 共通

- Transcriber: `Gemini` / `Azure OpenAI Whisper`
- Auto paste after transcription (safe mode)

### Gemini

- Gemini API Key（Keychain 保存）
- Model（例: `gemini-2.0-flash`）

実装は `generateContent` + `inlineData(base64)` 方式です。  
MVPでは 20MB 超の音声はエラー表示にします（Files API は未対応）。

### Azure OpenAI Whisper

- Azure OpenAI API Key（Keychain 保存）
- Endpoint（例: `https://<your-resource>.openai.azure.com`）
- Deployment Name
- API Version（既定: `2024-02-01`）

REST `multipart/form-data` で `file` を送信し、レスポンス JSON の `text` を利用します。

## 安全な自動ペースト条件

以下をすべて満たした場合のみ Cmd+V を送信します。

1. Accessibility 権限が許可済み
2. `kAXFocusedUIElementAttribute` が取得可能
3. focused element が editable (`kAXEditableAttribute == true`)
4. selected text range 属性を取得可能（または settable）

上記を満たさない場合は、クリップボード保存のみで終了します。

## エラー表示

通知（UserNotification）と Settings 画面で代表的なエラーを確認できます。

- `Gemini API key is missing`
- `Accessibility permission required to paste`
- `Audio file is too large for inline upload (20MB limit)`
- ネットワーク/認証エラー（HTTP status + body）

## ライセンス

MIT（`LICENSE`）
