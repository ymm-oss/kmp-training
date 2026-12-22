# Issue #15: 本番 API 連携・リトライ/タイムアウト・API キー管理

> **注意**: これは未レビューの課題です。手順やコード例に不備や環境依存の箇所が含まれる可能性があります。進めづらい点や気づきがあれば、PR や Issue のコメントでフィードバックしてください。

## 概要
ローカルの Mock サーバーから卒業し、**公開されている実在の天気 API**（Open-Meteo や OpenWeatherMap 等）と通信します。  
あわせて、実務で必須となる **タイムアウト／リトライ設定**・**エラー種別の構造化**・**API キーを Git にコミットしない管理方法** を実装します。

> **テーマ選択式の発展課題（任意）** です。共通ロジックが中心のため、CMP / Native UI どちらのルートでも取り組めます。

## この Issue で学ぶポイント（4点）
1. **外部 API への差し替え**: 公開天気 API のレスポンス JSON をパースし、アプリ内のドメインモデルへ変換する（DTO と表示モデルの分離）
2. **Ktor の耐障害性設定**: `HttpTimeout` と `HttpRequestRetry` プラグインで、遅延や一時的な 5xx／通信断に備える
3. **エラー種別の構造化**: ネットワーク障害・タイムアウト・HTTP 4xx/5xx を `sealed interface` で分類し、原因に応じたメッセージを出す
4. **秘密鍵（API キー）の非コミット管理**: `local.properties`（`.gitignore` 対象）＋ `BuildKonfig` でキーを注入し、ソースコードに直書きしない

## 前提
- Issue #2（Ktor / Serialization）が完了していること。
- Issue #10（BuildKonfig）を実施済みだとスムーズですが、未実施でも下のコピペ例で進められます。

## 課題内容
- [ ] 接続先の公開 API を 1 つ選ぶ（アカウント登録不要で手軽な **Open-Meteo**、または API キー管理まで実践できる **OpenWeatherMap** など）。
- [ ] `HttpClient` に `HttpTimeout` と `HttpRequestRetry` を導入し、タイムアウト・リトライ動作を `commonTest`（`MockEngine`）または実通信で確認する。
- [ ] `WeatherError`（例: `Network`, `Timeout`, `ServerError`, `ClientError`, `Unknown`）を定義し、例外や HTTP ステータスに応じて変換する。
- [ ] `local.properties` から `BuildKonfig` 経由で API キー（Open-Meteo の場合は任意のエンドポイント設定値等でも可）を読み込む設定を追加し、Git に秘密値がコミットされないことを確認する。

## セットアップ（コピペ用）

### 1. `HttpTimeout` / `HttpRequestRetry` の設定例

`HttpTimeout` と `HttpRequestRetry` は `ktor-client-core` に含まれているため、追加の依存ライブラリは不要です。

```kotlin
import io.ktor.client.HttpClient
import io.ktor.client.plugins.HttpRequestRetry
import io.ktor.client.plugins.HttpTimeout
import io.ktor.client.plugins.contentnegotiation.ContentNegotiation
import io.ktor.serialization.kotlinx.json.json
import kotlinx.serialization.json.Json

fun createResilientHttpClient(): HttpClient = HttpClient {
    expectSuccess = true
    install(ContentNegotiation) {
        json(Json { ignoreUnknownKeys = true })
    }
    install(HttpTimeout) {
        requestTimeoutMillis = 10_000
        connectTimeoutMillis = 5_000
        socketTimeoutMillis = 10_000
    }
    install(HttpRequestRetry) {
        retryOnServerErrors(maxRetries = 2)
        retryOnException(maxRetries = 2, retryOnTimeout = true)
        exponentialDelay()
    }
}
```

### 2. `local.properties` → `BuildKonfig` での秘密値読み込み例

`local.properties`（**Git にコミットしない**）:

```properties
WEATHER_API_KEY=your_api_key_here
```

`composeApp/build.gradle.kts`（BuildKonfig の導入手順は Issue #10 と同様）:

```kotlin
import java.util.Properties

val localProperties = Properties().apply {
    val file = rootProject.file("local.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}
val weatherApiKey: String =
    localProperties.getProperty("WEATHER_API_KEY")
        ?: System.getenv("WEATHER_API_KEY")
        ?: ""

buildkonfig {
    packageName = "org.example.kmp.training.buildconfig"
    defaultConfigs {
        buildConfigField(
            type = com.codingfeline.buildkonfig.compiler.FieldSpec.Type.STRING,
            name = "WEATHER_API_KEY",
            value = weatherApiKey,
        )
    }
}
```

## 補足（任意）

<details>
<summary>補足: Open-Meteo のリクエスト例（API キー不要）</summary>

Open-Meteo は登録不要で HTTPS から現在の天気を取得できます。

```text
https://api.open-meteo.com/v1/forecast?latitude=35.68&longitude=139.76&current=temperature_2m,relative_humidity_2m,weather_code
```

レスポンスの `weather_code`（WMO コード: `0` = 快晴、`1..3` = 曇り、`51..67` = 雨など）をアプリ内の `Sunny` / `Cloudy` / `Rainy` へマッピングする変換関数を書くと、既存 UI や Issue #12 のアイコンとそのまま連携できます。

</details>

<details>
<summary>補足: モバイルアプリにおける API キー保護の考え方</summary>

`BuildKonfig` で生成した値は Git 流出を防げますが、コンパイル後のアプリバイナリ内に文字列として残るため、**厳密な秘匿（課金上限が大きい商用キーの保護など）** にはなりません。  
本番サービスで強い保護が必要な場合は、モバイルアプリから直接外部 API を叩かず、自前のバックエンド（BFF）を経由してキーをサーバー側に保持する構成をとります。

</details>

<details>
<summary>補足: `MockEngine` でリトライや 500 エラーをテストする</summary>

`commonTest` で `MockEngine` を使い「1 回目は 500、2 回目は 200」を返すようにすると、実ネットワークに頼らずリトライやエラー分類を高速検証できます（`./gradlew :composeApp:testAndroidHostTest`）。

</details>

## 参考リンク
- [Ktor Client: Retrying requests](https://ktor.io/docs/client-retry.html)
- [Ktor Client: Timeout](https://ktor.io/docs/client-timeout.html)
- [Open-Meteo Weather Forecast API](https://open-meteo.com/en/docs)
- [BuildKonfig](https://github.com/yshrsmz/BuildKonfig)

## 完了条件
- 公開天気 API から実際の天気データを取得し、アプリ画面に表示できること。
- `HttpTimeout` と `HttpRequestRetry` が設定され、エラー種別ごとに分かりやすいエラーメッセージが表示されること。
- API キー等の秘密値がソースコードに直書きされず、`local.properties`（または環境変数）＋ `BuildKonfig` 経由で渡されていること。
