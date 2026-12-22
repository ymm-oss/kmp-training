# Issue #11: マルチ画面と Navigation（詳細画面・複数地点管理）

> **注意**: これは未レビューの課題です。手順やコード例に不備や環境依存の箇所が含まれる可能性があります。進めづらい点や気づきがあれば、PR や Issue のコメントでフィードバックしてください。

## 概要
これまで 1 画面で構成していた天気アプリを **マルチ画面構成** に拡張します。  
登録地点（またはプリセット都市）の **一覧画面** から地点をタップすると、その地点の天気・予報を表示する **詳細画面** へ遷移できるようにします。

> **テーマ選択式の発展課題（任意）** です。主に **CMP ルート** を想定しています（Native UI ルートの場合は、Android は Navigation Compose、iOS は `NavigationStack` に読み替えて挑戦できます）。

## この Issue で学ぶポイント（3点）
1. **型安全なルート定義**: `@Serializable` なオブジェクト／データクラスで画面と遷移引数を定義する
2. **`NavHost` と `rememberNavController()`**: 画面遷移グラフの定義と、`navigate()` / `popBackStack()` による遷移・戻る操作
3. **画面間の引数受け渡し**: `toRoute<T>()` で緯度・経度・地点名を受け取り、詳細画面の API 取得につなげる

## 前提
- Issue #1〜#5（必須課題）が完了していること。
- Issue #8（Room KMP）を実施済みの場合は、Room に保存した複数地点を一覧に表示するとより実践的です（未実施の場合は固定の都市リストで構いません）。

## 課題内容
- [ ] Compose Multiplatform 向けの Navigation ライブラリ（`navigation-compose`）を `composeApp` に追加する。
- [ ] **一覧画面ルート** と **詳細画面ルート（緯度・経度・地点名を引数に持つ）** を `@Serializable` で定義する。
- [ ] `NavHost` を構築し、一覧画面から詳細画面への遷移と、詳細画面の戻るボタンによる `popBackStack()` を実装する。
- [ ] 詳細画面で `toRoute<T>()` から座標を受け取り、その地点の天気・予報を取得して表示する。
- [ ] Android・iOS の両方で、一覧 → 詳細 → 戻る の画面遷移が動作することを確認する。

## セットアップ（コピペ用）

### 1. 依存関係の追加

`gradle/libs.versions.toml`（バージョンは [JetBrains 公式リリース](https://www.jetbrains.com/help/kotlin-multiplatform-dev/compose-navigation-routing.html) に合わせて調整してください）:

```toml
[versions]
navigationCompose = "2.9.2"

[libraries]
androidx-navigation-compose = { module = "org.jetbrains.androidx.navigation:navigation-compose", version.ref = "navigationCompose" }
```

`composeApp/build.gradle.kts` の `commonMain.dependencies` に追加（`kotlinSerialization` プラグインが有効であることも確認）:

```kotlin
commonMain.dependencies {
    implementation(libs.androidx.navigation.compose)
    // 既存の依存関係
}
```

### 2. ルート定義と `NavHost` のひな形

```kotlin
import androidx.compose.runtime.Composable
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.rememberNavController
import androidx.navigation.toRoute
import kotlinx.serialization.Serializable

@Serializable
data object LocationListRoute

@Serializable
data class WeatherDetailRoute(
    val name: String,
    val lat: Double,
    val lon: Double,
)

@Composable
fun WeatherNavHost() {
    val navController = rememberNavController()

    NavHost(
        navController = navController,
        startDestination = LocationListRoute,
    ) {
        composable<LocationListRoute> {
            LocationListScreen(
                onLocationClick = { name, lat, lon ->
                    navController.navigate(WeatherDetailRoute(name = name, lat = lat, lon = lon))
                },
            )
        }
        composable<WeatherDetailRoute> { backStackEntry ->
            val route = backStackEntry.toRoute<WeatherDetailRoute>()
            WeatherDetailScreen(
                locationName = route.name,
                lat = route.lat,
                lon = route.lon,
                onBackClick = { navController.popBackStack() },
            )
        }
    }
}
```

## 補足（任意）

<details>
<summary>補足: ViewModel と引数のつなぎ方</summary>

詳細画面では `LaunchedEffect(lat, lon) { viewModel.loadWeather(lat, lon) }` で取得を開始するのが最もシンプルです。  
Issue #7（Koin DI）を導入している場合は、`koinViewModel()` を使って画面ごとに ViewModel を取得できます。

</details>

<details>
<summary>補足: Issue #8（Room KMP）と組み合わせる場合のアイデア</summary>

- 一覧画面に「地点を追加」ボタン（またはダイアログ／追加画面）を用意し、東京・大阪・札幌などのプリセットや現在地を Room に保存する。
- 一覧画面は DAO の `Flow<List<SavedLocationEntity>>` を購読して自動更新する。

</details>

<details>
<summary>補足: Navigation 3 について</summary>

Android / KMP 向けにはバックスタックを明示的に状態管理する **Navigation 3** も展開されています。本課題ではまず公式ドキュメントと導入事例が豊富な `navigation-compose` の型安全ルートで基本を押さえることを推奨します。

</details>

## 参考リンク
- [Navigation and routing in Compose Multiplatform](https://www.jetbrains.com/help/kotlin-multiplatform-dev/compose-navigation-routing.html)
- [用語集](https://github.com/ymm-oss/kmp-training/blob/main/docs/glossary.md)

## 完了条件
- 型安全なルート定義（`@Serializable`）を用いて、一覧画面と詳細画面の間を遷移できること。
- 選択した地点の緯度・経度が詳細画面に渡り、その地点の天気・予報が表示されること。
- 詳細画面から戻る操作で一覧画面に戻れることを、Android・iOS で確認できていること。
