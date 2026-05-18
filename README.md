# KMP / CMP 研修リポジトリ

本リポジトリは、Kotlin Multiplatform (KMP) および Compose Multiplatform (CMP) を学習するための研修用リポジトリです。

> [!WARNING]
> **現在、研修課題の方針およびカリキュラムは検討中（WIP）です。**
> 具体的な設計構想については、[docs/kmp_cmp_training_design.md](./docs/kmp_cmp_training_design.md) を参照してください。

---

## 研修の概要
以下の習得を目指したリポジトリです。
- KMP のソースセット（`commonMain` 等）と `expect / actual` の理解
- KMP (Native UI) と CMP (Shared UI) の使い分け
- マルチプラットフォーム対応ライブラリ（Ktor, Koin / Metro, Room 等）の活用
- Android / iOS 両プラットフォームでのビルド・デバッグ

## 作るアプリ

**天気予報アプリ**を、Kotlin Multiplatform で Android / iOS 向けに作ります。  
通信先は研修用の **Mock サーバー**（`/server`）を使い、現在地や予報データを取得して画面に表示します。

### 主な機能（研修のゴール）

- 天気 API からのデータ取得（通信・パース・エラー処理）
- 予報のリスト表示（読み込み中・エラー表示を含む）
- 現在地の取得（`expect` / `actual` で OS ごとの位置情報 API を利用）
- （任意）ローカル DB へのキャッシュ、ユニットテスト

### UI の進め方（2 パターン）

Issue #1 で、次の **どちらか一方** を選んで進めます（両方実装する必要はありません）。

#### CMP（Compose Multiplatform）を選ぶ場合

- **共通化するもの**: ビジネスロジック、ViewModel、**UI（Compose）** まで `composeApp` の `commonMain` 中心で実装
- **イメージ**: 1 つの UI コードで Android / iOS の画面をそろえる

#### KMP（Native UI）を選ぶ場合

- **共通化するもの**: ビジネスロジック、**ViewModel**、Repository、通信処理など（`composeApp` の `commonMain`）
- **プラットフォームごとに作るもの**: **UI**
  - **Android**: Jetpack Compose（`androidMain` など）
  - **iOS**: SwiftUI（`iosApp`）
- **イメージ**: 「脳みそ（状態とロジック）は Kotlin で共有し、見た目は各 OS のネイティブ UI で作る」

> **Issue #1 について**  
> 環境構築の都合で、初期テンプレートは Android / iOS とも **Compose（CMP）の画面で起動**します。Native UI を選ぶ場合も、まずはそこでビルド・起動を確認し、**ネイティブ UI の実装は Issue #4 / #5 から** 本格的に行います。

## 推奨環境
- macOS OSX 15.7.4 およびそれ以上
- Android Studio Panda 4 | 2025.3.4 およびそれ以上

## プロジェクト構成
- `/composeApp`: アプリモジュール（`commonMain` / `androidMain` / `iosMain` など）。
- `/iosApp`: iOS アプリのエントリポイント（Swift / SwiftUI）。
- `/server`: 研修用の Mock 天気 API（ローカル起動）。

用語がわからない場合は [docs/glossary.md](./docs/glossary.md) を参照してください。

## 課題 (Issue) の準備
研修を進めるための課題（Issue）を各自のリポジトリに作成する必要があります。
以下のいずれかの方法で Issue をインポートしてください。

### 方法1: GitHub Actions を使用する（推奨）
1. 本リポジトリをコピー（Template から作成など）した後、GitHub 上の **Actions** タブを開きます。
2. 左側のメニューから **Import Issues** を選択します。
3. **Run workflow** ボタンをクリックして実行します。
4. 数分待つと、**Issues** タブに課題が一括作成されます。

### 方法2: ローカルでスクリプトを実行する
[GitHub CLI (gh)](https://cli.github.com/) がインストールされている場合は、以下のコマンドで一括作成できます。

```bash
./scripts/setup_issues.sh
```

### Android アプリの実行

```bash
./gradlew :composeApp:assembleDebug
```

### iOS アプリの実行
- Xcode で `/iosApp` ディレクトリを開いて実行、または Android Studio の実行構成を使用してください。

---

詳細な学習ロードマップは [設計構想案](./docs/kmp_cmp_training_design.md) にて更新していきます。
