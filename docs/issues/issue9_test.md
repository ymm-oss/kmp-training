# Issue #9: Multiplatform ユニットテスト

## 概要
`kotlin.test` を使用して、共通ロジックのユニットテストを実装します。

> **任意課題**です。Issue #10（DI 拡張）で Fake リポジトリを作成済みの場合、テストと組み合わせると理解が深まります。

## 課題内容
- [ ] `composeApp/src/commonTest/` にテストコードを記述する。
- [ ] `composeApp/build.gradle.kts` の `commonTest.dependencies` に `implementation(libs.kotlinx.coroutines.test)` を追加する（`libs.versions.toml` には定義済み）。
- [ ] Repository または ViewModel のロジックに対するテストケースを作成する。
- [ ] コルーチンの非同期テスト（`runTest` / `Dispatchers.setMain` / `advanceUntilIdle`）を適切に行う。
- [ ] テストが成功することを確認する。

## テスト例（ViewModel + Fake リポジトリ）
Issue #10（DI 拡張）未実施の場合は、テスト用の手動 Fake を `commonTest` 内に定義して構いません。

> **重要（`Dispatchers.setMain` と `advanceUntilIdle()`）**  
> `viewModelScope` はデフォルトで `Dispatchers.Main` を使用します。Android ホストテスト（`testAndroidHostTest`）にはメインスレッドの Looper が無いため、`@BeforeTest` / `@AfterTest` で `Dispatchers.setMain` / `Dispatchers.resetMain` を行い、`advanceUntilIdle()` でコルーチン完了を待ってからアサートしてください。

```kotlin
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.StandardTestDispatcher
import kotlinx.coroutines.test.advanceUntilIdle
import kotlinx.coroutines.test.resetMain
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.test.setMain
import kotlin.test.AfterTest
import kotlin.test.BeforeTest
import kotlin.test.Test
import kotlin.test.assertTrue

@OptIn(ExperimentalCoroutinesApi::class)
class WeatherViewModelTest {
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
    fun `天気取得成功時に Success 状態になる`() = runTest(testDispatcher) {
        val fakeRepo = object : WeatherRepository {
            override suspend fun getWeather(lat: Double, lon: Double) =
                WeatherResponse(location = "Test", temperature = 20.0, condition = "Sunny", humidity = 50)
        }
        val viewModel = WeatherViewModel(fakeRepo)
        viewModel.loadWeather(35.0, 139.0)
        advanceUntilIdle()
        assertTrue(viewModel.uiState.value is WeatherUiState.Success)
    }
}
```

## コマンド
- **共通ロジック（`commonTest`）**: `./gradlew :composeApp:testAndroidHostTest`（キャッシュを無視して再実行する場合は `--rerun-tasks` を付与）
- **全ターゲットのテスト**: `./gradlew :composeApp:allTests`（Android ホストテスト + iOS など。macOS 以外では iOS テストはスキップされます）

> AGP 9 の `com.android.kotlin.multiplatform.library` では `testDebugUnitTest` は使えません。`composeApp/build.gradle.kts` の `withHostTest {}` により有効化されている **`testAndroidHostTest`** で実行してください。`./gradlew :composeApp:tasks --group=verification` で利用可能なタスクを確認できます。

## ヒント
- **Mock ライブラリ**: KMP では JVM 向け Mockito がそのまま使えないことが多いです。研修では **手動 Fake**（Issue #10 または `commonTest` 内定義）を推奨します。
- UI テストは本 Issue の範囲外です。ロジック（Repository / ViewModel）に集中してください。

## 完了条件
- 作成したテストが実行され、成功（グリーン）すること。
