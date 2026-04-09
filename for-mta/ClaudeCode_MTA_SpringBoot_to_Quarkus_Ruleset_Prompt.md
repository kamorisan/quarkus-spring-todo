# Claude Code 作業指示書: MTA カスタム ruleset 作成（Spring Boot → Quarkus）

## 1. 目的

このタスクでは、Red Hat Migration Toolkit for Applications (MTA) の **カスタム ruleset** を作成してください。
対象は、**Spring Boot アプリケーションを Quarkus へ移行するための静的解析**です。

今回の ruleset は、添付の比較資料 `comparison.md` を主な設計インプットとして利用し、以下を実現することを目的とします。

- Spring Boot 特有の実装・設定・依存関係を検出する
- Quarkus への移行時に見直すべき箇所を incident として報告する
- incident の message / description に、**具体的で行動可能な移行ヒント**を含める
- 将来的に Red Hat Developer Lightspeed for MTA の文脈としても使いやすいよう、説明文を丁寧にする

## 2. 背景と前提

- MTA では、複数のルールをディレクトリにまとめ、ルートに `ruleset.yaml` を置くことで **ruleset** として扱えます。ruleset の labels は所属ルールに継承されます。fileciteturn2file1turn2file3
- CLI で `--source` / `--target` を使う場合、対象ラベルに一致するルールだけが適用されるため、**source/target ラベルを ruleset か各ルールに必ず設定**してください。fileciteturn2file3turn2file9
- ルールの基本構造は、`ruleID`, `labels`, `category`, `effort`, `description`, `when`, `message`, `tag` を中心に構成します。fileciteturn2file8turn2file9
- MTA 8.0.1 では Java アノテーションのマッチングで **FQN を使う改善**が入っているため、アノテーション検出系のルールは可能な限り **完全修飾名ベース**で誤検知を避けてください。ワイルドカード import に関する改善も入っています。fileciteturn2file16

また、比較資料 `comparison.md` から、今回重点的に検出すべき対象は以下です。

- `pom.xml` の Spring Boot 親 POM、starter 依存、Spring Boot plugin
- Java コード上の Spring アノテーション、MVC、DI、Spring Data JPA
- `application.properties` の `spring.*`, `server.*`, `management.*`, `logging.*`, `springdoc.*`
- 特に優先度が高いのは **Repository 層 / Controller 層**、次に `pom.xml` / `application.properties`、その次に細かいアノテーション差異です。fileciteturn2file2turn2file4turn2file6turn2file7

## 3. 期待する成果物

以下を作成してください。

1. MTA カスタム ruleset 一式
2. `README.md`
3. ルール一覧・意図・検出対象・移行ヒントを整理した `docs/rule-mapping-matrix.md`
4. 可能なら簡単な検証用サンプルまたは期待 incident のメモ

成果物は、**そのまま Git 管理しやすい構成**にしてください。

---

## 4. ruleset のフォルダ構成案

以下の構成で作成してください。

```text
springboot-to-quarkus-ruleset/
├── ruleset.yaml
├── README.md
├── docs/
│   ├── rule-mapping-matrix.md
│   ├── effort-guideline.md
│   └── known-limitations.md
├── rules/
│   ├── 01-pom/
│   │   ├── pom-parent-and-bom.windup.yaml
│   │   ├── pom-spring-starters.windup.yaml
│   │   ├── pom-build-plugins.windup.yaml
│   │   └── pom-openapi-health-metrics.windup.yaml
│   ├── 02-config/
│   │   ├── application-properties-core.windup.yaml
│   │   ├── application-properties-datasource.windup.yaml
│   │   ├── application-properties-jpa.windup.yaml
│   │   ├── application-properties-logging.windup.yaml
│   │   └── application-properties-actuator-openapi.windup.yaml
│   ├── 03-java-core/
│   │   ├── spring-boot-main-class.windup.yaml
│   │   ├── spring-stereotypes.windup.yaml
│   │   ├── dependency-injection.windup.yaml
│   │   └── transactional.windup.yaml
│   ├── 04-java-web/
│   │   ├── restcontroller-and-requestmapping.windup.yaml
│   │   ├── http-method-mappings.windup.yaml
│   │   ├── request-parameter-bindings.windup.yaml
│   │   └── responseentity-and-exceptions.windup.yaml
│   ├── 05-java-data/
│   │   ├── jpa-repository.windup.yaml
│   │   ├── crud-repository.windup.yaml
│   │   ├── specification-pageable-sort.windup.yaml
│   │   └── entitymanager-migration-hints.windup.yaml
│   ├── 06-java-health/
│   │   ├── actuator-health.windup.yaml
│   │   └── custom-healthcheck-patterns.windup.yaml
│   └── 99-common/
│       └── common-tags-and-message-style.md
└── examples/
    ├── sample-input-notes.md
    └── expected-incidents.md
```

### 構成上の意図

- `ruleset.yaml`: ruleset 全体のメタ情報
- `rules/01-pom`: Maven 依存関係・plugin・starter 検出
- `rules/02-config`: `application.properties` の設定移行検出
- `rules/03-java-core`: Spring 基本アノテーションや DI の検出
- `rules/04-java-web`: Spring MVC → JAX-RS の検出
- `rules/05-java-data`: Spring Data JPA → Quarkus/JPA 実装変更の検出
- `rules/06-java-health`: Actuator / Health / Metrics まわり
- `docs/`: ルールの意図とメンテナンス資料
- `examples/`: 期待 incident の確認メモ

---

## 5. ruleset.yaml の方針

`ruleset.yaml` は最低限以下を持たせてください。

```yaml
name: "springboot-to-quarkus"
description: "Custom MTA ruleset for analyzing migration from Spring Boot to Quarkus"
labels:
  - "konveyor.io/source=springboot"
  - "konveyor.io/target=quarkus"
  - "migration-scope=application"
  - "migration-family=springboot-to-quarkus"
```

### 注意

- `name` は ruleset 内で一意にしてください。fileciteturn2file3
- labels は ruleset から各ルールへ継承されます。fileciteturn2file3turn2file9
- `konveyor.io/source` と `konveyor.io/target` は **必須**と考えてください。CLI/IDE で source/target 絞り込みが効くようにするためです。fileciteturn2file3turn2file9

---

## 6. ルール記述の決まり事

以下のルールを守ってください。

### 6.1 命名規則

#### ルールファイル名
- 小文字 kebab-case
- 末尾は `.windup.yaml`
- 1ファイルに関連する複数ルールを書いてもよいが、**関心ごとをまたがない**こと

例:
- `pom-spring-starters.windup.yaml`
- `restcontroller-and-requestmapping.windup.yaml`
- `jpa-repository.windup.yaml`

#### ruleID

以下のフォーマットに統一してください。

```text
springboot-to-quarkus-<category>-<topic>-<nnn>
```

例:
- `springboot-to-quarkus-pom-starter-web-001`
- `springboot-to-quarkus-config-datasource-url-001`
- `springboot-to-quarkus-java-restcontroller-001`
- `springboot-to-quarkus-data-jparepository-001`

### 6.2 category の使い分け

MTA の category は `mandatory`, `potential`, `optional` を使用してください。fileciteturn2file8turn2file9

使い分け方針:

- `mandatory`
  - ほぼ確実に修正が必要なもの
  - 例: `@RestController`, `JpaRepository`, Spring Boot 親 POM, Spring Boot plugin
- `potential`
  - 変換方針は必要だが、実装依存で一律置換できないもの
  - 例: `ResponseEntity`, `Specification`, `Pageable`, Actuator 詳細設定
- `optional`
  - 軽微な改善・見直し候補
  - 例: `@Autowired` → `@Inject` のような粒度が小さいもの

### 6.3 effort の基準

整数で設定してください。fileciteturn2file8turn2file9

目安:

- `1`: 単純置換または軽微な確認
- `2`: ファイル単位の修正
- `3`: 複数箇所の整合が必要
- `5`: 設計見直しが必要

今回の目安:

- `@Autowired` → `@Inject`: `1`
- `server.port` → `quarkus.http.port`: `1`
- Spring Boot starter → Quarkus extension: `2`
- `@RestController` / Spring MVC → JAX-RS: `3`
- `JpaRepository` / `Specification` / `Pageable`: `5`

### 6.4 labels の方針

各ルールにも必要に応じて labels を付けてください。

推奨:

```yaml
labels:
  - "konveyor.io/source=springboot"
  - "konveyor.io/target=quarkus"
  - "filetype=java"
  - "migration-rule-category=web"
```

例として使える補助ラベル:

- `filetype=java`
- `filetype=xml`
- `filetype=properties`
- `migration-rule-category=pom`
- `migration-rule-category=config`
- `migration-rule-category=web`
- `migration-rule-category=data`
- `migration-rule-category=health`
- `migration-rule-severity=high|medium|low`

### 6.5 description と message の書き方

#### description
- 何を検出するルールかを簡潔に書く
- 人が一覧で見たときに内容が分かること

#### message
- 何が見つかったか
- なぜ見直しが必要か
- Quarkus では何へ置き換えるか
- ただし断定しすぎず、設計判断が必要な場合はその旨を書く

**message は短すぎないこと。**
Developer Lightspeed for MTA で issue 文脈として使われうるため、問題説明と移行先ヒントを入れてください。fileciteturn2file11

### 6.6 tag の方針

`tag` は検索や整理で意味があるものだけにしてください。過剰に増やしすぎないこと。

例:

```yaml
tag:
  - "springboot"
  - "quarkus"
  - "web"
  - "jax-rs"
```

---

## 7. ルール雛形

以下の雛形をベースにしてください。

```yaml
- ruleID: "springboot-to-quarkus-<category>-<topic>-001"
  labels:
    - "konveyor.io/source=springboot"
    - "konveyor.io/target=quarkus"
    - "migration-rule-category=<category>"
    - "filetype=<java|xml|properties>"
  category: <mandatory|potential|optional>
  effort: <1|2|3|5>
  description: "<このルールが検出する内容>"
  when:
    <provider>:
      <condition>
  message: >-
    <何が見つかったか>。
    <Quarkus での代表的な置き換え先>。
    <一律変換できない場合は判断ポイント>。
  tag:
    - "springboot"
    - "quarkus"
    - "<topic-tag>"
```

---

## 8. サンプルルール

以下は **完成イメージのサンプル** です。Claude Code はこれを参考に、実際の provider / condition の書式を MTA YAML 仕様に合わせて整えてください。

### 8.1 `pom.xml` で Spring Boot starter web を検出する例

```yaml
- ruleID: "springboot-to-quarkus-pom-starter-web-001"
  labels:
    - "konveyor.io/source=springboot"
    - "konveyor.io/target=quarkus"
    - "migration-rule-category=pom"
    - "filetype=xml"
  category: mandatory
  effort: 2
  description: "Detect spring-boot-starter-web dependency in pom.xml"
  when:
    builtin.filecontent:
      filePattern: "pom.xml"
      pattern: "spring-boot-starter-web"
  message: >-
    Spring Boot の `spring-boot-starter-web` が検出されました。
    Quarkus では通常、`quarkus-rest` と JSON 利用時は `quarkus-rest-jackson` などへの置き換えを検討します。
    Spring MVC のアノテーションや `ResponseEntity` の使い方も併せて見直してください。
  tag:
    - "springboot"
    - "quarkus"
    - "pom"
    - "web"
```

### 8.2 `application.properties` で `spring.datasource.*` を検出する例

```yaml
- ruleID: "springboot-to-quarkus-config-datasource-001"
  labels:
    - "konveyor.io/source=springboot"
    - "konveyor.io/target=quarkus"
    - "migration-rule-category=config"
    - "filetype=properties"
  category: mandatory
  effort: 2
  description: "Detect Spring datasource configuration in application.properties"
  when:
    builtin.filecontent:
      filePattern: "application.properties"
      pattern: "spring.datasource."
  message: >-
    Spring Boot のデータソース設定 (`spring.datasource.*`) が検出されました。
    Quarkus では `quarkus.datasource.*` を使用し、必要に応じて `quarkus.datasource.db-kind` を明示します。
    JDBC URL、ユーザー名、パスワード、ドライバー設定の見直しに加えて、依存関係が Quarkus 側へ移行済みかも確認してください。
  tag:
    - "springboot"
    - "quarkus"
    - "config"
    - "datasource"
```

### 8.3 `@RestController` を検出する例

```yaml
- ruleID: "springboot-to-quarkus-java-restcontroller-001"
  labels:
    - "konveyor.io/source=springboot"
    - "konveyor.io/target=quarkus"
    - "migration-rule-category=web"
    - "filetype=java"
  category: mandatory
  effort: 3
  description: "Detect Spring REST controller annotation"
  when:
    java.referenced:
      pattern: "org.springframework.web.bind.annotation.RestController"
  message: >-
    Spring MVC の `@RestController` が検出されました。
    Quarkus では通常 JAX-RS の `@Path`、`@GET`、`@POST`、`@Consumes`、`@Produces` などへ移行します。
    `@RequestMapping`、`@PathVariable`、`@RequestParam`、`ResponseEntity` の使い方も一緒に見直してください。
  tag:
    - "springboot"
    - "quarkus"
    - "web"
    - "jax-rs"
```

### 8.4 `JpaRepository` を検出する例

```yaml
- ruleID: "springboot-to-quarkus-data-jparepository-001"
  labels:
    - "konveyor.io/source=springboot"
    - "konveyor.io/target=quarkus"
    - "migration-rule-category=data"
    - "filetype=java"
  category: mandatory
  effort: 5
  description: "Detect Spring Data JPA repository inheritance"
  when:
    java.referenced:
      pattern: "org.springframework.data.jpa.repository.JpaRepository"
  message: >-
    Spring Data JPA の `JpaRepository` が検出されました。
    Quarkus では Spring Data 互換機能を使わない前提では、`EntityManager` または Quarkus 側の永続化 API を使った実装への見直しが必要です。
    特に派生クエリ、`Specification`、`Pageable`、`Sort` を利用している場合は、単純置換ではなくリポジトリ設計の再検討が必要になる可能性があります。
  tag:
    - "springboot"
    - "quarkus"
    - "data"
    - "jpa"
```

### 8.5 `@Autowired` を検出する例

```yaml
- ruleID: "springboot-to-quarkus-java-autowired-001"
  labels:
    - "konveyor.io/source=springboot"
    - "konveyor.io/target=quarkus"
    - "migration-rule-category=core"
    - "filetype=java"
  category: optional
  effort: 1
  description: "Detect Spring dependency injection annotation"
  when:
    java.referenced:
      pattern: "org.springframework.beans.factory.annotation.Autowired"
  message: >-
    Spring の `@Autowired` が検出されました。
    Quarkus では CDI の `@Inject` を使用するのが一般的です。
    ただし、まずはコンストラクタインジェクションへ整理してから移行した方が、修正範囲とテスト容易性を把握しやすくなる場合があります。
  tag:
    - "springboot"
    - "quarkus"
    - "di"
```

---

## 9. comparison.md を元に優先して実装すべきルール

比較資料に基づき、以下を優先実装してください。fileciteturn2file2turn2file4turn2file6turn2file7

### 優先度: 高

1. `JpaRepository`, `CrudRepository`, `Specification`, `Pageable`, `Sort`
2. `@RestController`, `@Controller`, `@RequestMapping`, `@GetMapping`, `@PostMapping`, `@PutMapping`, `@DeleteMapping`, `@PatchMapping`
3. `@RequestParam`, `@PathVariable`, `@RequestBody`, `ResponseEntity`
4. Spring Boot 親 POM / starter / plugin

### 優先度: 中

1. `server.port`
2. `spring.datasource.*`
3. `spring.jpa.*`
4. `management.*`
5. `logging.*`
6. `springdoc.*`

### 優先度: 低

1. `@Service`, `@Repository`, `@Component`
2. `@Autowired`
3. `@SpringBootApplication`
4. `@Transactional`

---

## 10. ルール内容に盛り込むべき変換ヒント

比較資料にあるマッピングを、incident message に反映してください。特に以下。fileciteturn2file4turn2file6

### 10.1 `pom.xml`

- `spring-boot-starter-web` → `quarkus-rest` + `quarkus-rest-jackson`
- `spring-boot-starter-data-jpa` → `quarkus-hibernate-orm` + `quarkus-jdbc-postgresql`
- `spring-boot-starter-validation` → `quarkus-hibernate-validator`
- `spring-boot-starter-actuator` → `quarkus-smallrye-health` + `quarkus-micrometer-registry-prometheus`
- `springdoc-openapi-starter-webmvc-ui` → `quarkus-smallrye-openapi`

### 10.2 設定ファイル

- `server.port` → `quarkus.http.port`
- `spring.datasource.*` → `quarkus.datasource.*`
- `spring.jpa.hibernate.ddl-auto` → `quarkus.hibernate-orm.database.generation`
- `spring.jpa.show-sql` → `quarkus.hibernate-orm.log.sql`
- `logging.*` → `quarkus.log.*`
- `springdoc.*` → `quarkus.smallrye-openapi.*` / `quarkus.swagger-ui.*`
- `management.metrics.*` → `quarkus.micrometer.*`

### 10.3 Java コード

- `@RestController` / Spring MVC → JAX-RS
- `@Service` → `@ApplicationScoped`
- `@Autowired` → `@Inject`
- `JpaRepository` → `EntityManager` ベース実装など
- Spring Boot メインクラスは Quarkus では不要になるケースが多い

---

## 11. 実装時の注意事項

### 11.1 誤検知を減らす

- Java アノテーションや import は **FQN ベース**を優先
- 文字列の部分一致だけでなく、対象ファイル種別も絞る
- `pom.xml` は `filePattern: "pom.xml"` のように絞る
- `application.properties` は対象ファイル名で絞る

### 11.2 一律変換できないものは断定しない

特に以下は「置き換え候補」または「設計見直しが必要」と書くこと。

- `ResponseEntity`
- `Specification`
- `Pageable`
- `Sort`
- 例外マッピング
- Health / Metrics の詳細設定

### 11.3 1ルール1メッセージは具体的に

悪い例:

- `Spring annotation found`

良い例:

- `Spring MVC の @RestController が検出されました。Quarkus では通常 JAX-RS の @Path / @GET / @POST などへ移行します。関連する @RequestMapping と ResponseEntity も併せて見直してください。`

### 11.4 ルールは小さく分ける

1ルールに多くの検出対象を詰め込まないでください。
ただし 1ファイルの中に、同一関心の複数ルールを並べるのは構いません。

### 11.5 README を必ず整備する

README には最低限以下を含めてください。

- ruleset の目的
- ディレクトリ構成
- 含まれるルールカテゴリ
- 使い方（CLI の `--rules` 例）
- `--source springboot --target quarkus` を使う前提
- known limitations へのリンク

---

## 12. README に入れるべき CLI 実行例

README には以下のような実行例を含めてください。

```bash
mta-cli analyze \
  --input <application-path> \
  --output <report-dir> \
  --rules ./springboot-to-quarkus-ruleset \
  --source springboot \
  --target quarkus \
  --overwrite
```

ruleset を使う場合、ディレクトリを `--rules` に渡せることを前提に書いてください。fileciteturn2file1turn2file3

必要に応じて、デフォルトルールを切って custom ruleset のみで試す例も README に書いてください。

```bash
mta-cli analyze \
  --input <application-path> \
  --output <report-dir> \
  --rules ./springboot-to-quarkus-ruleset \
  --enable-default-rulesets=false \
  --overwrite
```

この指定例は MTA ドキュメントの ruleset 利用例の考え方に沿っています。fileciteturn2file3

---

## 13. ドキュメント類に書くべき内容

### `docs/rule-mapping-matrix.md`

表形式で以下を整理してください。

| Rule ID | 対象 | 検出内容 | 推奨アクション | 優先度 | Effort |
|---|---|---|---|---|---|

### `docs/known-limitations.md`

最低限、以下を記載してください。

- Quarkus への移行方針は実装スタイルにより複数ありうる
- `JpaRepository` / `Specification` / `Pageable` は一律自動変換できない
- `ResponseEntity` や例外処理は API 設計次第
- プロパティ名の単純変換だけでは依存関係整合までは保証できない
- カスタムルールは issue 検出用であり、完全自動修正ではない

### `docs/effort-guideline.md`

- effort 値の意味
- category の意味
- 高 / 中 / 低優先度の判断基準

---

## 14. 実装完了時に Claude Code から返してほしい内容

作業完了時は、以下を簡潔にまとめて返してください。

1. 作成したフォルダ構成
2. 作成した ruleset.yaml の内容
3. 作成した各ルールファイル一覧
4. 代表的な ruleID とその意図
5. 既知の制約
6. 次に追加すべきルール候補

---

## 15. Claude Code への最終指示

以下の方針で実装してください。

- **過度に凝らず、まず動く ruleset 一式を作ることを優先**
- ただし message は短すぎず、移行ヒントとして意味が通るようにする
- 比較資料 `comparison.md` に書かれている差分を、可能な限り rules に反映する
- 誤検知を減らすため、Java では FQN ベースを優先する
- `JpaRepository` / `Specification` / `Pageable` などの設計差異は、mandatory / potential を適切に使い分ける
- README と docs も必ず整備する
- ルール定義が MTA YAML 仕様に合っているかを意識し、必要に応じて provider / condition の書式を調整する

以上の内容に従って、**Spring Boot → Quarkus 移行用の MTA カスタム ruleset 一式**を作成してください。
