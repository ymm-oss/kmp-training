# Issue #16: CI（GitHub Actions）とテスト拡充

> **注意**: これは未レビューの課題です。手順やコード例に不備や環境依存の箇所が含まれる可能性があります。進めづらい点や気づきがあれば、PR や Issue のコメントでフィードバックしてください。

## 概要
共通ロジックの品質を継続的に守るため、**Turbine を使った `StateFlow` の状態遷移テスト** を拡充し、**GitHub Actions で Android / iOS のビルドとテストを自動実行する CI** を構築します。

> **テーマ選択式の発展課題（任意）** です。CMP / Native UI どちらのルートでも取り組めます。  
> なお、Compose Multiplatform の UI テストを JVM 上で高速に実行したい場合は、**Issue #17（JVM ターゲット追加と Compose UI テスト）** も併せて参照してください。

## この Issue で学ぶポイント（3点）
1. **Turbine による `StateFlow` 遷移の厳密な検証**: 初期状態 → `Loading` → `Error` → 再試行 → `Success` といった一連のイベント列を検証する
2. **GitHub Actions による Android CI**: PR / push 時に `:composeApp:testAndroidHostTest` と `:androidApp:assembleDebug` を自動実行する
3. **macOS runner での iOS 検証**: `macos-latest` 上で iOS Framework のビルド（またはシミュレータテスト）を回す構成とキャッシュ設計を学ぶ

## 前提
- Issue #3（ViewModel）および Issue #9（Multiplatform ユニットテスト）が完了していること。
- 自分の GitHub リポジトリ（またはフォーク）に push して GitHub Actions を実行できること。

## 課題内容
- [ ] `commonTest` に **Turbine**（`app.cash.turbine:turbine`）を追加する。
- [ ] `WeatherViewModel` に対し、`Loading → Success` および `Loading → Error →（再試行）→ Loading → Success` の状態遷移を Turbine の `test { awaitItem() }` で検証するテストを追加する。
- [ ] `.github/workflows/ci.yml` を作成し、PR / push で Android ユニットテスト（`:composeApp:testAndroidHostTest`）と Android ビルド（`:androidApp:assembleDebug`）が自動実行されるようにする。
- [ ] 同じワークフローに macOS runner 上の iOS 検証ジョブ（例: `:composeApp:linkDebugFrameworkIosSimulatorArm64` または `:composeApp:iosSimulatorArm64Test`）を追加し、Actions 上でグリーンになることを確認する。

## セットアップ（コピペ用）

### 1. Turbine の導入とテスト例

`gradle/libs.versions.toml`（最新版は [Turbine Releases](https://github.com/cashapp/turbine/releases) を確認）:

```toml
[versions]
turbine = "1.2.1"

[libraries]
turbine = { module = "app.cash.turbine:turbine", version.ref = "turbine" }
```

`composeApp/build.gradle.kts` の `commonTest.dependencies`:

```kotlin
commonTest.dependencies {
    implementation(libs.kotlin.test)
    implementation(libs.kotlinx.coroutines.test)
    implementation(libs.turbine)
}
```

`WeatherViewModelTurbineTest.kt`（イメージ）:

```kotlin
import app.cash.turbine.test
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.StandardTestDispatcher
import kotlinx.coroutines.test.resetMain
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.test.setMain
import kotlin.test.AfterTest
import kotlin.test.BeforeTest
import kotlin.test.Test
import kotlin.test.assertIs

@OptIn(ExperimentalCoroutinesApi::class)
class WeatherViewModelTurbineTest {
    private val testDispatcher = StandardTestDispatcher()

    @BeforeTest
    fun setUp() {
        Dispatchers.setMain(testDispatcher)
    }

    @AfterTest
    fun tearDown() {
        Dispatchers.resetMain()
    }

    @Test
    fun `失敗後に再試行すると Loading を経て Success に遷移する`() = runTest(testDispatcher) {
        var shouldFail = true
        val fakeRepo = object : WeatherRepository {
            override suspend fun getWeather(lat: Double, lon: Double): WeatherResponse {
                if (shouldFail) throw RuntimeException("network error")
                return WeatherResponse("Tokyo", 22.0, "Sunny", 50)
            }
        }
        val viewModel = WeatherViewModel(fakeRepo)

        viewModel.uiState.test {
            assertIs<WeatherUiState.Loading>(awaitItem()) // 初期状態

            viewModel.loadWeather(35.68, 139.76)
            assertIs<WeatherUiState.Error>(awaitItem())

            shouldFail = false
            viewModel.loadWeather(35.68, 139.76)
            assertIs<WeatherUiState.Loading>(awaitItem())
            assertIs<WeatherUiState.Success>(awaitItem())

            cancelAndIgnoreRemainingEvents()
        }
    }
}
```

### 2. GitHub Actions ワークフローひな形（`.github/workflows/ci.yml`）

```yaml
name: CI

on:
  pull_request:
  push:
    branches: [main]

jobs:
  android:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-java@v4
        with:
          distribution: temurin
          java-version: 21
      - uses: gradle/actions/setup-gradle@v4
      - name: Run unit tests & build Android
        run: ./gradlew :composeApp:testAndroidHostTest :androidApp:assembleDebug

  ios:
    runs-on: macos-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-java@v4
        with:
          distribution: temurin
          java-version: 21
      - uses: gradle/actions/setup-gradle@v4
      - name: Build iOS Framework
        run: ./gradlew :composeApp:linkDebugFrameworkIosSimulatorArm64
```

## 補足（任意）

<details>
<summary>補足: macOS runner の実行時間・コストを抑える工夫</summary>

- GitHub Actions の `macos-latest` は Linux runner に比べて実行時間・課金単価が高くなります。
- `gradle/actions/setup-gradle` は Gradle キャッシュを自動で有効にしてくれるため、2 回目以降のビルドが大幅に速くなります。
- ドキュメント修正だけの PR で CI を回さないよう、`on.pull_request.paths-ignore: ['docs/**', '*.md']` を設定するのも実務でよく使われる工夫です。

</details>

<details>
<summary>補足: ローカルでのテスト実行コマンド</summary>

```bash
# Android ホストテスト（高速）
./gradlew :composeApp:testAndroidHostTest

# iOS シミュレータテスト（macOS 環境）
./gradlew :composeApp:iosSimulatorArm64Test
```

</details>

## 参考リンク
- [Turbine (GitHub)](https://github.com/cashapp/turbine)
- [gradle/actions (GitHub)](https://github.com/gradle/actions)
- [用語集](https://github.com/ymm-oss/kmp-training/blob/main/docs/glossary.md)

## 完了条件
- Turbine を用いて、成功・エラー・再試行を含む `StateFlow` の遷移テストが成功すること。
- `.github/workflows/ci.yml` がリポジトリに追加され、GitHub Actions 上で Android ジョブ・iOS ジョブがグリーンになること。
