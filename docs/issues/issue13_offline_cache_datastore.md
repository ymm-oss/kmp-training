# Issue #13: オフラインキャッシュ戦略 & DataStore KMP

> **注意**: これは未レビューの課題です。手順やコード例に不備や環境依存の箇所が含まれる可能性があります。進めづらい点や気づきがあれば、PR や Issue のコメントでフィードバックしてください。

## 概要
アプリの実用性を高めるため、**2 種類の永続化** を使い分けて実装します。  
1 つ目は **天気レスポンスのオフラインキャッシュ（有効期限 TTL 付き）**、2 つ目は **Preferences DataStore KMP によるユーザー設定（温度単位 `°C` / `°F`）の保存** です。

> **テーマ選択式の発展課題（任意）** です。共通ロジックが中心のため、CMP / Native UI どちらのルートでも取り組めます。

## この Issue で学ぶポイント（3点）
1. **オフラインキャッシュと TTL（有効期限）**: 取得済み天気データと取得時刻を保存し、オフライン時や有効期限内はキャッシュを返すフォールバック戦略
2. **Preferences DataStore KMP**: 温度単位（`°C` / `°F`）のような軽量な設定値を `DataStore<Preferences>` に保存し、`Flow` でリアルタイム購読する
3. **保存先の使い分け**: 構造化データ（DB／キャッシュ）と Key-Value 設定（DataStore）を責務で分離する設計

## 前提
- Issue #2・#3・#4・#5 が完了していること。
- Issue #8（Room KMP）を実施済みの場合はキャッシュを Room テーブルに保存できます（未実施の場合は DataStore や JSON ファイルに保存しても構いません）。

## 課題内容
- [ ] `androidx.datastore:datastore-preferences`（KMP 対応版）を `composeApp` に導入し、`androidMain` / `iosMain` で保存先パスを提供する。
- [ ] 温度単位（`CELSIUS` / `FAHRENHEIT`）を保存・購読する `SettingsRepository`（DataStore 利用）を `commonMain` に実装する。
- [ ] UI から温度単位を切り替えられるようにし、アプリ再起動後も選択が維持されることを確認する。
- [ ] 天気取得時にレスポンスと取得時刻（epoch ミリ秒）を保存し、**Mock サーバー停止中（オフライン相当）でも前回のキャッシュを「キャッシュ表示」として見せる** 仕組みを実装する。
- [ ] キャッシュの有効期限（例: 5 分）を超えた場合や手動更新時は、最新データを再取得する。

## セットアップ（コピペ用）

### 1. DataStore KMP の依存関係

`gradle/libs.versions.toml`（最新の stable バージョンは [Android Developers の DataStore KMP ガイド](https://developer.android.com/kotlin/multiplatform/datastore) を参照）:

```toml
[versions]
datastore = "1.1.7"

[libraries]
androidx-datastore-preferences = { module = "androidx.datastore:datastore-preferences", version.ref = "datastore" }
```

`composeApp/build.gradle.kts` の `commonMain.dependencies`:

```kotlin
commonMain.dependencies {
    implementation(libs.androidx.datastore.preferences)
    // 既存の依存関係
}
```

### 2. DataStore インスタンス作成のひな形

`commonMain`:

```kotlin
import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.PreferenceDataStoreFactory
import androidx.datastore.preferences.core.Preferences
import okio.Path.Companion.toPath

internal const val SETTINGS_DATA_STORE_FILE = "weather_settings.preferences_pb"

fun createPreferencesDataStore(producePath: () -> String): DataStore<Preferences> =
    PreferenceDataStoreFactory.createWithPath(
        produceFile = { producePath().toPath() },
    )
```

<details>
<summary>補足: androidMain / iosMain でのパス取得コード例</summary>

`androidMain`:

```kotlin
import android.content.Context

fun createAndroidDataStore(context: Context) = createPreferencesDataStore {
    context.filesDir.resolve(SETTINGS_DATA_STORE_FILE).absolutePath
}
```

`iosMain`:

```kotlin
import kotlinx.cinterop.ExperimentalForeignApi
import platform.Foundation.NSDocumentDirectory
import platform.Foundation.NSFileManager
import platform.Foundation.NSUserDomainMask

@OptIn(ExperimentalForeignApi::class)
fun createIosDataStore() = createPreferencesDataStore {
    val documentDirectory = NSFileManager.defaultManager.URLForDirectory(
        directory = NSDocumentDirectory,
        inDomain = NSUserDomainMask,
        appropriateForURL = null,
        create = false,
        error = null,
    )
    requireNotNull(documentDirectory).path + "/$SETTINGS_DATA_STORE_FILE"
}
```

</details>

### 3. 温度単位の保存・購読例

```kotlin
import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.stringPreferencesKey
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map

enum class TemperatureUnit { CELSIUS, FAHRENHEIT }

class SettingsRepository(private val dataStore: DataStore<Preferences>) {
    private val unitKey = stringPreferencesKey("temperature_unit")

    val temperatureUnit: Flow<TemperatureUnit> = dataStore.data.map { prefs ->
        when (prefs[unitKey]) {
            TemperatureUnit.FAHRENHEIT.name -> TemperatureUnit.FAHRENHEIT
            else -> TemperatureUnit.CELSIUS
        }
    }

    suspend fun setTemperatureUnit(unit: TemperatureUnit) {
        dataStore.edit { prefs -> prefs[unitKey] = unit.name }
    }
}
```

## 補足（任意）

<details>
<summary>補足: キャッシュ戦略の選び方（Network-First vs Cache-First）</summary>

- **Network-First（本課題のおすすめ）**: まず API を呼び、成功したらキャッシュ更新して返す。失敗（オフライン等）したらキャッシュがあれば `isFromCache = true` 付きで返す。
- **Cache-First（TTL 付き）**: 有効期限（例: 5 分）内のキャッシュがあれば通信せず即返し、期限切れなら API を呼ぶ。通信量と待ち時間を減らせる。

どちらの戦略でも、ユーザーに「最新データか、過去のキャッシュか」が分かる表示（例: 「オフライン表示（キャッシュ）」バッジ）を付けると親切です。

</details>

<details>
<summary>補足: °C → °F 変換とユニットテスト</summary>

- 変換式: `fahrenheit = celsius * 9.0 / 5.0 + 32.0`
- キャッシュの TTL 判定は、現在時刻を返す関数 `clock: () -> Long` を Repository に注入できるようにしておくと、`commonTest`（`./gradlew :composeApp:testAndroidHostTest`）で時間を進めたテストが簡単に書けます。

</details>

## 参考リンク
- [DataStore in Kotlin Multiplatform](https://developer.android.com/kotlin/multiplatform/datastore)
- [用語集](https://github.com/ymm-oss/kmp-training/blob/main/docs/glossary.md)

## 完了条件
- 温度単位（`°C` / `°F`）の切り替えが画面に反映され、アプリ再起動後も設定が保持されていること。
- Mock サーバー起動時に取得した天気データがキャッシュされ、Mock サーバー停止後に再取得してもキャッシュから表示（キャッシュであることが分かる表示付き）できること。
- キャッシュの有効期限または手動更新で、サーバー再起動後に最新データへ更新されること。
