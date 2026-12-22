# Issue #12: Compose Resources・多言語対応・天候アイコン

> **注意**: これは未レビューの課題です。手順やコード例に不備や環境依存の箇所が含まれる可能性があります。進めづらい点や気づきがあれば、PR や Issue のコメントでフィードバックしてください。

## 概要
テンプレートに最初から導入されている **`compose-components-resources`** を本格活用します。  
画面にハードコードされている日本語テキストを文字列リソース（日・英）へ移行し、`condition`（`Sunny` / `Cloudy` / `Rainy`）に応じた天候アイコン（Vector Drawable）を Android・iOS 共通で表示します。

> **テーマ選択式の発展課題（任意）** です。**CMP ルート** を想定しています。

## この Issue で学ぶポイント（3点）
1. **文字列リソースの多言語対応**: `values/strings.xml`（英語）と `values-ja/strings.xml`（日本語）を作り、`stringResource(Res.string.xxx)` で参照する
2. **プレースホルダー付き文字列**: `%1$.1f` などの書式指定子を使って、気温や湿度を言語に応じた自然な文言で表示する
3. **Vector Drawable の共通利用**: `composeResources/drawable/` に XML アイコンを置き、`painterResource(Res.drawable.xxx)` で天候ごとに切り替える

## 前提
- Issue #4・#5（CMP ルート）が完了していること。
- `composeApp/build.gradle.kts` に `implementation(libs.compose.components.resources)` が含まれていること（テンプレート初期状態で導入済み）。

## 課題内容
- [ ] `composeApp/src/commonMain/composeResources/values/strings.xml`（英語・デフォルト）を作成する。
- [ ] `composeApp/src/commonMain/composeResources/values-ja/strings.xml`（日本語）を作成する。
- [ ] 天気画面のハードコード文字列（タイトル、読み込み中、エラー、再試行ボタン、気温・湿度ラベル等）を `stringResource(...)` に置き換える。
- [ ] `composeApp/src/commonMain/composeResources/drawable/` に `Sunny` / `Cloudy` / `Rainy` 用の Vector Drawable XML を追加し、`condition` に応じて `Icon` または `Image` で表示する。
- [ ] 端末またはシミュレータの言語設定を日本語／英語で切り替え、文言が切り替わることを確認する。

## リソースのひな形（コピペ用）

### 1. 文字列リソース

`composeApp/src/commonMain/composeResources/values/strings.xml`（デフォルト・英語）:

```xml
<resources>
    <string name="app_title">Weather</string>
    <string name="loading">Loading weather...</string>
    <string name="error_generic">Failed to load weather.</string>
    <string name="retry">Retry</string>
    <string name="temperature_celsius">%1$.1f°C</string>
    <string name="humidity_percent">Humidity: %1$d%%</string>
</resources>
```

`composeApp/src/commonMain/composeResources/values-ja/strings.xml`（日本語）:

```xml
<resources>
    <string name="app_title">お天気</string>
    <string name="loading">天気を取得中...</string>
    <string name="error_generic">天気の取得に失敗しました。</string>
    <string name="retry">再試行</string>
    <string name="temperature_celsius">%1$.1f°C</string>
    <string name="humidity_percent">湿度: %1$d%%</string>
</resources>
```

### 2. 天候アイコン（Vector Drawable の例）

`composeApp/src/commonMain/composeResources/drawable/ic_weather_sunny.xml`:

```xml
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp"
    android:height="24dp"
    android:viewportWidth="24"
    android:viewportHeight="24">
    <path
        android:fillColor="#FFA000"
        android:pathData="M12,7a5,5 0,1 0,0 10a5,5 0,1 0,0 -10z" />
</vector>
```

同様に `ic_weather_cloudy.xml` / `ic_weather_rainy.xml` を作成します（シンプルな図形や Material Symbols の Vector XML を使って構いません）。

### 3. Composable からの利用例

```kotlin
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.ui.graphics.Color
import org.jetbrains.compose.resources.painterResource
import org.jetbrains.compose.resources.stringResource
// 生成された Res のパッケージはプロジェクト設定に合わせる
// 例: import kmptraining.composeapp.generated.resources.Res
//     import kmptraining.composeapp.generated.resources.ic_weather_sunny
//     import kmptraining.composeapp.generated.resources.temperature_celsius

val iconRes = when (weather.condition) {
    "Sunny" -> Res.drawable.ic_weather_sunny
    "Cloudy" -> Res.drawable.ic_weather_cloudy
    "Rainy" -> Res.drawable.ic_weather_rainy
    else -> Res.drawable.ic_weather_cloudy
}

Icon(
    painter = painterResource(iconRes),
    contentDescription = weather.condition,
    tint = Color.Unspecified,
)
Text(text = stringResource(Res.string.temperature_celsius, weather.temperature))
```

## 補足（任意）

<details>
<summary>補足: Res クラスが見つからない・生成されないとき</summary>

リソースファイルを追加・編集した直後は `Res` クラスが未生成の場合があります。以下のタスクで再生成してください。

```bash
./gradlew :composeApp:generateComposeResClass
```

生成先パッケージ名を明示的に揃えたい場合は、`composeApp/build.gradle.kts` に `compose.resources { packageOfResClass = "org.example.kmp.training.resources" }` を指定することもできます。

</details>

<details>
<summary>補足: 文字列の単位表記・フォント・ダークモード対応</summary>

- `values/strings.xml` の `%%` は書式指定子の中で `%` 記号 1 文字を表すためのエスケープです。
- カスタムフォントを使いたい場合は `composeResources/font/` に `.ttf` / `.otf` を配置し、`Font(Res.font.xxx)` で読み込めます。

</details>

## 参考リンク
- [Multiplatform resources (Compose Multiplatform)](https://www.jetbrains.com/help/kotlin-multiplatform-dev/compose-multiplatform-resources.html)
- [用語集](https://github.com/ymm-oss/kmp-training/blob/main/docs/glossary.md)

## 完了条件
- 天気画面の主要テキストが `strings.xml`（日・英）に移行され、ハードコードが残っていないこと。
- 端末／シミュレータの言語を英語・日本語に切り替えると表示文言が変わること。
- `condition`（`Sunny` / `Cloudy` / `Rainy`）に応じた天候アイコンが Android・iOS で表示されること。
