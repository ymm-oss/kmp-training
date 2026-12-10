# Issue #17: JVM ターゲット追加と Compose UI テスト

> **注意**: これは未レビューの課題です。手順やコード例に不備や環境依存の箇所が含まれる可能性があります。進めづらい点や気づきがあれば、PR や Issue のコメントでフィードバックしてください。

## 概要
本編（Issue #1〜#10）ではシンプルさを優先して Android / iOS の 2 ターゲットに絞っていますが、Compose Multiplatform の UI テストを **Android エミュレータや iOS シミュレータを起動せずに数秒で回す** 手法として、**テスト用に `jvm()` ターゲットを追加する** 構成がよく使われます。  
本課題では `composeApp` に `jvm()` ターゲットを足し、`runComposeUiTest` で天気画面の表示とボタン操作を高速に検証します。

> **テーマ選択式の発展課題（任意）** です。**CMP ルート** を想定しています。

## この Issue で学ぶポイント（3点）
1. **`jvm()` ターゲットの後付け追加**: `composeApp/build.gradle.kts` に `jvm()` と Compose UI テスト依存を追加する
2. **`jvmMain` の最小 `actual`（テスト用スタブ）**: 既存の `expect` 宣言に対して、`jvmMain` 側の最小実装を用意する
3. **`runComposeUiTest` による高速 UI テスト**: `Loading` / `Success` / `Error` の画面表示や「再試行」ボタン押下を `./gradlew :composeApp:jvmTest` で検証する

## 前提
- Issue #4（CMP ルートの天気画面）が完了していること。
- 天気画面（例: `WeatherScreen`）が `WeatherUiState` とイベントコールバック（例: `onRetry: () -> Unit`）を受け取る Stateless な Composable として分離されているとテストしやすくなります。

## 課題内容
- [ ] `composeApp/build.gradle.kts` に `jvm()` ターゲットと、`commonTest` / `jvmTest` 向けの Compose UI テスト依存を追加する。
- [ ] `composeApp/src/jvmMain/kotlin/` に、既存の `expect` 宣言（`Platform`、`getMockServerBaseUrl()`、および Issue #6 / #8 を実施済みなら位置情報・DB 用のスタブ）に対応する最小の `actual` 実装を追加する。
- [ ] `composeApp/src/commonTest/kotlin/` に `runComposeUiTest` を使った UI テストを作成し、以下を検証する。
  - `Loading` 状態の表示
  - `Success` 状態で都市名・気温が表示されること
  - `Error` 状態でエラー表示が出て、「再試行」ボタン押下でコールバックが呼ばれること
- [ ] `./gradlew :composeApp:jvmTest` でエミュレータなし・数秒でテストが成功することを確認する。

## セットアップ（コピペ用）

### 1. `gradle/libs.versions.toml` への依存追加

```toml
[libraries]
compose-ui-test = { module = "org.jetbrains.compose.ui:ui-test", version.ref = "composeMultiplatform" }
```

### 2. `composeApp/build.gradle.kts` への `jvm()` と UI テスト設定の追加

```kotlin
kotlin {
    // 既存の android {}, iosArm64(), iosSimulatorArm64() に追加
    jvm()

    sourceSets {
        commonTest.dependencies {
            implementation(libs.kotlin.test)
            implementation(libs.compose.ui.test)
        }
        jvmTest.dependencies {
            // JVM 上で Compose UI を描画してテストするために必要
            implementation(compose.desktop.currentOs)
        }
    }
}
```

### 3. `jvmMain` の最小 `actual` スタブ例

`composeApp/src/jvmMain/kotlin/org/example/kmp/training/Platform.jvm.kt`:

```kotlin
package org.example.kmp.training

class JvmPlatform : Platform {
    override val name: String = "JVM"
}

actual fun getPlatform(): Platform = JvmPlatform()
```

`composeApp/src/jvmMain/kotlin/org/example/kmp/training/MockServerUrl.jvm.kt`:

```kotlin
package org.example.kmp.training

actual fun getMockServerBaseUrl(): String = "http://localhost:8080"
```

> Issue #6（位置情報）や Issue #8（Room KMP）を実装済みの場合は、同様に `jvmMain` にテスト用の最小スタブ（固定座標を返す `LocationProvider` や `Room.inMemoryDatabaseBuilder` など）を用意してください。

### 4. `runComposeUiTest` のテストコード例

`composeApp/src/commonTest/kotlin/org/example/kmp/training/WeatherScreenUiTest.kt`:

```kotlin
package org.example.kmp.training

import androidx.compose.ui.test.ExperimentalTestApi
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.runComposeUiTest
import kotlin.test.Test
import kotlin.test.assertTrue

@OptIn(ExperimentalTestApi::class)
class WeatherScreenUiTest {

    @Test
    fun `Success 状態で都市名と気温が表示される`() = runComposeUiTest {
        val state = WeatherUiState.Success(
            weather = WeatherResponse(
                location = "Tokyo",
                temperature = 25.0,
                condition = "Sunny",
                humidity = 60,
            ),
        )
        setContent {
            WeatherScreen(uiState = state, onRetry = {})
        }

        onNodeWithText("Tokyo", substring = true).assertIsDisplayed()
        onNodeWithText("25.0", substring = true).assertIsDisplayed()
    }

    @Test
    fun `Error 状態で再試行ボタンをタップするとコールバックが呼ばれる`() = runComposeUiTest {
        var retried = false
        setContent {
            WeatherScreen(
                uiState = WeatherUiState.Error(message = "通信エラー"),
                onRetry = { retried = true },
            )
        }

        onNodeWithText("通信エラー", substring = true).assertIsDisplayed()
        onNodeWithText("再試行").performClick()
        assertTrue(retried)
    }
}
```

実行コマンド:

```bash
./gradlew :composeApp:jvmTest
```

## 補足（任意）

<details>
<summary>補足: `onNodeWithText` と `Modifier.testTag` の使い分け</summary>

- テキスト検索（`onNodeWithText`）はユーザーから見える文言をそのまま検証できる反面、多言語化（Issue #12）や文言変更で壊れやすい側面があります。
- ローディングインジケータのようにテキストを持たない要素や、文言に依存せず検証したい要素には `Modifier.testTag("loading_indicator")` を付け、`onNodeWithTag("loading_indicator")` で検証するのが定番です。

</details>

<details>
<summary>補足: `jvm()` ターゲットを足すメリットとトレードオフ</summary>

- **メリット**: Android エミュレータ／iOS シミュレータ不要で `runComposeUiTest` が数秒で回り、GitHub Actions の Linux runner（`ubuntu-latest`）上でもそのまま UI テストを CI 化できます。
- **トレードオフ**: `commonMain` に `expect` を追加するたびに `jvmMain` にも `actual` が必要になります。本編で Android / iOS に絞っていた理由は、初心者が不要なターゲットのボイラープレートに悩まされないようにするためです。

</details>

## 参考リンク
- [Testing Compose Multiplatform UI](https://www.jetbrains.com/help/kotlin-multiplatform-dev/compose-test.html)
- [用語集](https://github.com/ymm-oss/kmp-training/blob/main/docs/glossary.md)

## 完了条件
- `composeApp` に `jvm()` ターゲットと `jvmMain` の最小 `actual` が追加され、コンパイルが通ること。
- `runComposeUiTest` で `Loading` / `Success` / `Error`（再試行ボタン操作を含む）の UI テストが書かれていること。
- `./gradlew :composeApp:jvmTest` がグリーンで完了すること。
