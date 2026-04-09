# Spring Boot → Quarkus Migration Ruleset

このルールセットは、Red Hat Migration Toolkit for Applications (MTA) 用のカスタムルールセットです。
Spring Boot アプリケーションを Quarkus へ移行する際の静的解析を行い、移行が必要な箇所を検出・報告します。

## 概要

- **名前**: `springboot-to-quarkus`
- **対象**: Spring Boot 3.x → Quarkus 3.x
- **目的**: Spring Boot 特有の実装・設定・依存関係を検出し、Quarkus への移行ヒントを提供
- **ベース**: `comparison.md` の比較分析に基づく実装

## ディレクトリ構成

```
springboot-to-quarkus-ruleset/
├── ruleset.yaml                                           # ルールセット定義
├── README.md                                              # このファイル
│
├── 01-pom-*.windup.yaml (4ファイル)                        # Maven依存関係・プラグイン
│   ├── 01-pom-001-parent-and-bom.windup.yaml
│   ├── 01-pom-002-spring-starters.windup.yaml
│   ├── 01-pom-003-build-plugins.windup.yaml
│   └── 01-pom-004-openapi-health-metrics.windup.yaml
│
├── 02-config-*.windup.yaml (5ファイル)                     # application.properties設定
│   ├── 02-config-001-properties-core.windup.yaml
│   ├── 02-config-002-properties-datasource.windup.yaml
│   ├── 02-config-003-properties-jpa.windup.yaml
│   ├── 02-config-004-properties-logging.windup.yaml
│   └── 02-config-005-properties-actuator-openapi.windup.yaml
│
├── 03-java-core-*.windup.yaml (4ファイル)                  # Springアノテーション・DI
│   ├── 03-java-core-001-main-class.windup.yaml
│   ├── 03-java-core-002-stereotypes.windup.yaml
│   ├── 03-java-core-003-dependency-injection.windup.yaml
│   └── 03-java-core-004-transactional.windup.yaml
│
├── 04-java-web-*.windup.yaml (4ファイル)                   # Spring MVC → JAX-RS
│   ├── 04-java-web-001-restcontroller-requestmapping.windup.yaml
│   ├── 04-java-web-002-http-method-mappings.windup.yaml
│   ├── 04-java-web-003-request-parameter-bindings.windup.yaml
│   └── 04-java-web-004-responseentity-exceptions.windup.yaml
│
├── 05-java-data-*.windup.yaml (2ファイル)                  # Spring Data JPA → JPA
│   ├── 05-java-data-001-jpa-repository.windup.yaml
│   └── 05-java-data-002-specification-pageable-sort.windup.yaml
│
├── 06-java-health-*.windup.yaml (1ファイル)                # Actuator/Health
│   └── 06-java-health-001-actuator-health.windup.yaml
│
├── 99-misc-*.windup.yaml (1ファイル)                       # その他
│   └── 99-misc-001-smoke-pom.windup.yaml
│
├── docs/                                                  # ドキュメント
│   ├── rule-mapping-matrix.md                             # ルール一覧とマッピング
│   ├── effort-guideline.md                                # Effort とカテゴリの基準
│   └── known-limitations.md                               # 既知の制約事項
│
└── examples/                                              # サンプル・期待結果
    ├── sample-input-notes.md
    └── expected-incidents.md
```

**注**:
- すべてのルールファイル（*.windup.yaml）は ruleset.yaml と同じ階層に配置されています（MTA の要件）
- ファイル名は `{番号}-{カテゴリ}-{連番}-{説明}.windup.yaml` の形式で統一されています
- 番号順にソートすると、元のサブフォルダ構成の順序で表示されます

## ルールカテゴリ

### 優先度：高（Effort: 3〜5, Category: mandatory）

Spring Boot から Quarkus への移行で、**設計レベルの見直しが必要**な箇所を検出します。

- **データアクセス層**:
  - `JpaRepository`, `CrudRepository` インターフェース継承
  - `Specification`, `Pageable`, `Sort` の使用
- **Web 層（Controller）**:
  - `@RestController`, `@RequestMapping`
  - Spring MVC の HTTP メソッドマッピング (`@GetMapping`, `@PostMapping` など)
  - パラメータバインディング (`@PathVariable`, `@RequestParam`, `@RequestBody`)
- **pom.xml**:
  - Spring Boot Parent POM
  - Spring Boot Starter 依存関係
  - `spring-boot-maven-plugin`

### 優先度：中（Effort: 1〜2, Category: mandatory）

**設定ファイルの変更**が必要な箇所を検出します。

- `application.properties`:
  - `server.port` → `quarkus.http.port`
  - `spring.datasource.*` → `quarkus.datasource.*`
  - `spring.jpa.*` → `quarkus.hibernate-orm.*`
  - `logging.*` → `quarkus.log.*`
  - `management.*` → `quarkus.micrometer.*` / `quarkus-smallrye-health`
  - `springdoc.*` → `quarkus.smallrye-openapi.*` / `quarkus.swagger-ui.*`

### 優先度：低（Effort: 1, Category: optional）

**軽微な変更・確認**が必要な箇所を検出します。

- ステレオタイプアノテーション:
  - `@Service`, `@Repository`, `@Component` → `@ApplicationScoped`
- 依存性注入:
  - `@Autowired` → `@Inject`
  - `@Value` → `@ConfigProperty`
- その他:
  - `@SpringBootApplication` (通常、削除可能)
  - Spring `@Transactional` → Jakarta `@Transactional`

## 使い方

### 前提条件

- MTA CLI がインストールされていること
- 分析対象の Spring Boot アプリケーション

### 基本的な実行方法

```bash
mta-cli analyze \
  --input /path/to/springboot-application \
  --output /path/to/report-output \
  --rules ./springboot-to-quarkus-ruleset \
  --source springboot \
  --target quarkus \
  --overwrite
```

### カスタムルールセットのみで実行（デフォルトルールを無効化）

```bash
mta-cli analyze \
  --input /path/to/springboot-application \
  --output /path/to/report-output \
  --rules ./springboot-to-quarkus-ruleset \
  --source springboot \
  --target quarkus \
  --enable-default-rulesets=false \
  --overwrite
```

### 実行例（Todo アプリケーション）

```bash
# Spring Boot Todo アプリを分析
mta-cli analyze \
  --input ./spring-todo \
  --output ./mta-report \
  --rules ./for-mta/springboot-to-quarkus-ruleset \
  --source springboot \
  --target quarkus \
  --overwrite

# レポート確認
open ./mta-report/static-report/index.html
```

## 出力される情報

各検出箇所（incident）には、以下の情報が含まれます:

- **検出内容**: 何が見つかったか
- **理由**: なぜ見直しが必要か
- **Quarkus での代替方法**: 具体的な置き換え先・変更例
- **参考リンク**: 公式ドキュメントへのリンク
- **Effort**: 修正に必要な工数（1〜5）
- **Category**: mandatory / potential / optional

## ルール開発・カスタマイズ

### ルールの追加

1. ルールセットのルートディレクトリに新しい `.windup.yaml` ファイルを作成
2. ファイル名は `kebab-case.windup.yaml` 形式（例: `custom-feature.windup.yaml`）
3. `ruleID` は `springboot-to-quarkus-<category>-<topic>-<nnn>` 形式
4. `docs/rule-mapping-matrix.md` にエントリを追加

ルールファイルの雛形:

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
  customVariables: []
  when:
    <provider>:
      <condition>
  message: >-
    <具体的な移行ヒントを含むメッセージ>
  tag:
    - "springboot"
    - "quarkus"
    - "<topic-tag>"
  links:
    - title: "<参考ドキュメントのタイトル>"
      url: "<URL>"
```

### ルールのテスト

```bash
# ルールセット全体をテスト
mta-cli analyze \
  --input ./test-app \
  --output ./test-report \
  --rules ./springboot-to-quarkus-ruleset \
  --source springboot \
  --target quarkus \
  --overwrite
```

## 関連ドキュメント

- [ルール一覧とマッピング](docs/rule-mapping-matrix.md)
- [Effort とカテゴリの基準](docs/effort-guideline.md)
- [既知の制約事項](docs/known-limitations.md)
- [comparison.md](../comparison.md) - Spring Boot と Quarkus の詳細比較

## 参考リンク

- [Red Hat Migration Toolkit for Applications](https://developers.redhat.com/products/mta/overview)
- [Quarkus Migration Guide](https://quarkus.io/guides/migration-guide)
- [Quarkus Guides](https://quarkus.io/guides/)

## ライセンス

このルールセットは、プロジェクト固有のマイグレーション支援用に作成されたものです。

## 作成情報

- **作成日**: 2026-03-27
- **対象バージョン**: Spring Boot 3.3.0 → Quarkus 3.17.0
- **ベース資料**: comparison.md（Spring Boot と Quarkus の詳細比較分析）
