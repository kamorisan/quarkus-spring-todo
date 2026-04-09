# Effort とカテゴリの基準

このドキュメントでは、ルールセットで使用している `effort` 値と `category` の意味、判断基準を説明します。

---

## Effort（工数）

`effort` は、検出された問題を修正するために必要な**相対的な工数**を表す整数値（1〜5）です。

### Effort の基準

| Effort | 意味 | 作業内容の例 | 所要時間の目安 |
|--------|------|------------|--------------|
| **1** | 単純置換・軽微な確認 | - アノテーション名の置き換え（`@Autowired` → `@Inject`）<br>- 設定ファイルのキー名変更（`server.port` → `quarkus.http.port`）<br>- パッケージ名の変更 | 数分〜15分 |
| **2** | ファイル単位の修正 | - 依存関係の置き換え（`pom.xml` の starter 変更）<br>- 設定ファイルの複数プロパティ変更<br>- クラス単位のアノテーション変更 | 15分〜1時間 |
| **3** | 複数箇所の整合が必要 | - Spring MVC → JAX-RS の変更（クラスレベル + メソッドレベル）<br>- `ResponseEntity` → `Response` の変更<br>- 動的クエリロジックの書き換え | 1時間〜半日 |
| **5** | 設計レベルの見直し | - `JpaRepository` → `EntityManager` ベース実装<br>- `Specification` / `Pageable` / `Sort` の再実装<br>- リポジトリ層の全面的な書き換え | 半日〜数日 |

### Effort 値の使い分けポイント

- **Effort 1**: IDE の検索置換で対応できるレベル
- **Effort 2**: ファイル単位で集中して修正すれば完了するレベル
- **Effort 3**: 複数のクラス・メソッドを見ながら整合性を保つ必要があるレベル
- **Effort 5**: 実装パターン自体を見直す必要があるレベル

---

## Category（カテゴリ）

`category` は、検出された問題の**必須性・重要度**を表します。

### Category の種類

| Category | 意味 | 判断基準 |
|----------|------|---------|
| **mandatory** | 必須 | - ほぼ確実に修正が必要<br>- 修正しないとビルドエラーまたは実行時エラーが発生<br>- Quarkus に同等の機能があり、置き換え方法が明確 |
| **potential** | 要検討 | - 変換方針は必要だが、実装依存で一律置換できない<br>- 設計判断が必要<br>- 複数の移行パターンがある |
| **optional** | 任意 | - 軽微な改善・見直し候補<br>- 修正しなくても動作する可能性がある<br>- コードの一貫性向上のための推奨事項 |

### Category の使い分け例

#### mandatory の例

- `@RestController` → `@Path`（Spring MVC → JAX-RS への移行は必須）
- `spring-boot-starter-web` → `quarkus-rest`（依存関係の置き換えは必須）
- `spring.datasource.url` → `quarkus.datasource.jdbc.url`（設定変更は必須）
- `JpaRepository` 継承（Spring Data JPA は Quarkus に存在しないため、何らかの対応が必須）

#### potential の例

- `ResponseEntity`（`Response` または直接型を返すか、API 設計次第）
- `Specification`（Criteria API への変換方法は複数ある）
- `Pageable` / `Sort`（ページネーションの実装方法は設計次第）
- `@EventListener`（CDI Observer への移行は可能だが、イベントハンドリングの設計見直しが必要な場合がある）

#### optional の例

- `@Autowired` → `@Inject`（Spring のアノテーションも動作する場合があるが、統一性のため推奨）
- `@Service` → `@ApplicationScoped`（Spring のステレオタイプアノテーションも CDI で認識される場合があるが、Quarkus では CDI 標準を推奨）
- `@SpringBootApplication`（削除推奨だが、必須ではない）

---

## 優先度（Priority）

`priority` は、移行作業の中での**優先順位**を示す指標です（ルールメタデータには含まれませんが、ドキュメント上で整理）。

### 優先度の基準

| Priority | 対象 | 理由 |
|----------|------|------|
| **高** | - `JpaRepository` / `Specification` / `Pageable`<br>- `@RestController` / Spring MVC<br>- `@RequestMapping` / HTTP メソッドマッピング<br>- pom.xml（Parent POM, Starter, Plugin） | アーキテクチャレベルの変更が必要。<br>修正範囲が広く、設計判断が必要。 |
| **中** | - `application.properties` の設定変更<br>- `spring.datasource.*` / `spring.jpa.*`<br>- `management.*` / `springdoc.*` | 設定ファイルの変更が必要。<br>影響範囲は限定的だが、確実に対応が必要。 |
| **低** | - `@Service` / `@Repository` / `@Component`<br>- `@Autowired` / `@Value`<br>- `@SpringBootApplication`<br>- ロギング（SLF4J → JBoss Logging） | 軽微な変更・統一性の向上。<br>修正しなくても動作する可能性がある。 |

---

## Category と Effort の組み合わせパターン

| 組み合わせ | 例 | 意味 |
|-----------|---|------|
| **mandatory + Effort 1** | `server.port` → `quarkus.http.port` | 必須だが簡単に修正できる |
| **mandatory + Effort 2** | `spring-boot-starter-web` → `quarkus-rest` | 必須で、ファイル単位の修正が必要 |
| **mandatory + Effort 3** | `@RestController` → `@Path` | 必須で、複数箇所の整合が必要 |
| **mandatory + Effort 5** | `JpaRepository` → `EntityManager` 実装 | 必須で、設計レベルの見直しが必要 |
| **potential + Effort 3〜5** | `Specification`, `Pageable` | 必要だが、実装方法は複数ある |
| **optional + Effort 1** | `@Autowired` → `@Inject` | 推奨だが、簡単に修正できる |

---

## 作業計画への活用方法

### ステップ1: mandatory + Effort 5 から着手

最も影響が大きい箇所を先に対応:

- `JpaRepository` / `Specification` / `Pageable` の設計見直し
- リポジトリ層の実装方針決定

### ステップ2: mandatory + Effort 2〜3 に対応

アーキテクチャ方針が決まったら、具体的な実装変更:

- pom.xml の依存関係変更
- `@RestController` → `@Path` への変更
- パラメータバインディングの変更

### ステップ3: mandatory + Effort 1 に対応

単純置換で対応できる箇所:

- 設定ファイルのキー名変更
- アノテーション名の置き換え

### ステップ4: optional に対応

コードの統一性向上:

- `@Autowired` → `@Inject`
- `@Service` → `@ApplicationScoped`

---

## まとめ

- **Effort**: 修正の**難易度・工数**を示す（1〜5）
- **Category**: 修正の**必須性**を示す（mandatory / potential / optional）
- **Priority**: 移行作業の**優先順位**を示す（高/中/低）

これらの指標を組み合わせて、効率的な移行計画を立ててください。
