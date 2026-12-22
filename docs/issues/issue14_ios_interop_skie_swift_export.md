# Issue #14: iOS 連携実践（SKIE / Swift Export）

> **注意**: これは未レビューの課題です。手順やコード例に不備や環境依存の箇所が含まれる可能性があります。進めづらい点や気づきがあれば、PR や Issue のコメントでフィードバックしてください。

## 概要
KMP の共通ロジックを **Swift / SwiftUI から自然に呼び出す** ための実践課題です。  
標準の Kotlin/Native（Objective-C 相互運用）でつまずきやすい `sealed interface` や `StateFlow` の扱いを、**SKIE** プラグインを導入して Swift らしいコード（`switch` / `for await`）へ改善します。あわせて Kotlin 公式の **Swift Export** との違いも確認します。

> **テーマ選択式の発展課題（任意）** です。macOS + Xcode 環境が必要です。主に **Native UI ルート** の受講者向けですが、CMP ルートの人も「既存の SwiftUI アプリに KMP を組み込むケース」の体験として挑戦できます。

## この Issue で学ぶポイント（3点）
1. **標準 Obj-C 相互運用の課題**: `sealed interface` が Swift の `enum` にならない、`StateFlow` を直接 `for await` できないという制約を理解する
2. **SKIE による Swift API 改善**: `co.touchlab.skie` を導入し、網羅的な `switch` 分岐と `for await` による `StateFlow` 購読を SwiftUI で実装する
3. **SKIE と Swift Export の比較**: 現在の実務での SKIE の役割と、Kotlin 公式の Swift Export の位置づけ・移行視点を知る

## 前提
- macOS と Xcode が利用できること。
- Issue #3（ViewModel / `WeatherUiState`）と Issue #5（iOS 起動確認）が完了していること。

## 課題内容
- [ ] `composeApp` に SKIE Gradle プラグインを導入し、iOS Framework を再ビルドする。
- [ ] SwiftUI 側で `WeatherViewModel.uiState` を **`for await`**（`AsyncSequence`）で購読する（Issue #5 で書いた `observeUiState` コールバックラッパーを置き換える）。
- [ ] SwiftUI 側で `WeatherUiState` を **`switch onEnum(of: uiState)`** で網羅的に分岐させ、読み込み中・成功・エラーを表示する。
- [ ] iOS シミュレータで動作を確認する（成功表示・エラー表示・再試行）。

## セットアップ（コピペ用）

### 1. SKIE プラグインの導入

`gradle/libs.versions.toml`（Kotlin バージョンに対応した最新版は [SKIE Releases](https://github.com/touchlab/SKIE/releases) を確認してください）:

```toml
[versions]
skie = "0.10.10" # 使用中の Kotlin バージョン対応版を指定

[plugins]
skie = { id = "co.touchlab.skie", version.ref = "skie" }
```

`composeApp/build.gradle.kts`:

```kotlin
plugins {
    alias(libs.plugins.skie)
    // 既存の plugins
}
```

### 2. SwiftUI での購読・網羅 `switch` の例

```swift
import SwiftUI
import ComposeApp

struct NativeWeatherView: View {
    private let viewModel: WeatherViewModel
    @State private var uiState: WeatherUiState = WeatherUiStateLoading.shared

    init(viewModel: WeatherViewModel) {
        self.viewModel = viewModel
    }

    var body: some View {
        Group {
            switch onEnum(of: uiState) {
            case .loading:
                ProgressView("Loading...")
            case .success(let success):
                VStack(spacing: 8) {
                    Text(success.weather.location)
                    Text("\(success.weather.temperature, specifier: "%.1f")°C")
                }
            case .error(let error):
                VStack(spacing: 8) {
                    Text(error.message)
                    Button("Retry") { viewModel.loadWeather(lat: 35.68, lon: 139.76) }
                }
            }
        }
        .task {
            for await state in viewModel.uiState {
                self.uiState = state
            }
        }
    }
}
```

> `.task { ... }` は View の表示終了時に自動でキャンセルされるため、手動のキャンセル関数管理が不要になります。

## 補足（任意）

<details>
<summary>補足: SKIE 導入時の注意点（ビルド時間・対応 Kotlin バージョン）</summary>

- SKIE は Kotlin コンパイラプラグインとして動作するため、**Kotlin のバージョンと対応する SKIE バージョンを合わせる**必要があります。
- iOS Framework のリンク時間が若干増えます。開発中は `iosSimulatorArm64` のみビルドすると快適です。
- `suspend` 関数も Swift の `async throws` に変換され、Swift 側の `Task` キャンセルが Kotlin コルーチンへ伝播します。

</details>

<details>
<summary>補足: Kotlin 公式の Swift Export とは？</summary>

- **SKIE**: 既存の Objective-C ヘッダーの上に Swift ラッパーを自動生成するツール。`Flow` / `suspend` / `sealed` / デフォルト引数まで幅広く対応し、実務導入実績が豊富。
- **Swift Export**: JetBrains が進めている、Objective-C を介さず Kotlin から直接 Swift モジュールを出力する公式機能。段階的に対応範囲が拡大しており、今後の標準になる見込み。
- まずは SKIE で「Swift から快適な KMP API」のゴール像を体験し、新規プロジェクトや将来の Kotlin アップデート時に Swift Export の対応状況を確認するのがおすすめです。

</details>

## 参考リンク
- [SKIE 公式ドキュメント](https://skie.touchlab.co/)
- [Kotlin Multiplatform: Swift export](https://kotlinlang.org/docs/native-swift-export.html)
- [用語集](https://github.com/ymm-oss/kmp-training/blob/main/docs/glossary.md)

## 完了条件
- SKIE が導入され、iOS Framework のビルドが成功すること。
- SwiftUI から `for await` で `StateFlow` を購読し、`switch onEnum(of: ...)` で `WeatherUiState` を網羅的に分岐して表示できること。
- iOS シミュレータで読み込み・成功・エラー・再試行の一連の動作が確認できること。
