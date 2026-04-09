# Expected Incidents

このドキュメントでは、`spring-todo` アプリケーションを分析した際に**期待される incident（検出結果）の一覧**をまとめています。

---

## 期待される Incident 総数

**推定**: 約 **50〜70 件**の incident が検出されるはず

内訳:
- **pom.xml**: 8 件
- **application.properties**: 10〜12 件
- **Java コア**: 5〜10 件
- **Java Web**: 20〜30 件
- **Java Data**: 4 件
- **Java Health**: 3〜5 件

---

## ファイル別の期待 Incident

### 1. pom.xml

| Rule ID | 検出箇所 | 期待される検出内容 |
|---------|---------|------------------|
| `springboot-to-quarkus-pom-parent-001` | `<parent>` セクション | Spring Boot parent POM 検出 |
| `springboot-to-quarkus-pom-starter-web-001` | `<dependencies>` | `spring-boot-starter-web` 検出 |
| `springboot-to-quarkus-pom-starter-data-jpa-001` | `<dependencies>` | `spring-boot-starter-data-jpa` 検出 |
| `springboot-to-quarkus-pom-starter-validation-001` | `<dependencies>` | `spring-boot-starter-validation` 検出 |
| `springboot-to-quarkus-pom-starter-actuator-001` | `<dependencies>` | `spring-boot-starter-actuator` 検出 |
| `springboot-to-quarkus-pom-micrometer-prometheus-001` | `<dependencies>` | `micrometer-registry-prometheus` 検出 |
| `springboot-to-quarkus-pom-spring-boot-plugin-001` | `<build><plugins>` | `spring-boot-maven-plugin` 検出 |
| `springboot-to-quarkus-pom-springdoc-openapi-001` | `<dependencies>` | `springdoc-openapi-starter-webmvc-ui` 検出 |

### 2. application.properties

| Rule ID | 検出箇所 | 期待される検出内容 |
|---------|---------|------------------|
| `springboot-to-quarkus-config-server-port-001` | `server.port=8082` | サーバーポート設定検出 |
| `springboot-to-quarkus-config-datasource-001` | `spring.datasource.*` | データソース設定検出（複数行） |
| `springboot-to-quarkus-config-jpa-hibernate-ddl-auto-001` | `spring.jpa.hibernate.ddl-auto` | Hibernate DDL 設定検出 |
| `springboot-to-quarkus-config-jpa-show-sql-001` | `spring.jpa.show-sql` | SQL ログ設定検出 |
| `springboot-to-quarkus-config-jpa-naming-strategy-001` | `spring.jpa.hibernate.naming.physical-strategy` | Naming Strategy 設定検出 |
| `springboot-to-quarkus-config-logging-level-001` | `logging.level.root` | ログレベル設定検出 |
| `springboot-to-quarkus-config-logging-pattern-001` | `logging.pattern.console` | ログフォーマット設定検出 |
| `springboot-to-quarkus-config-management-endpoints-001` | `management.endpoints.*` | Actuator エンドポイント設定検出 |
| `springboot-to-quarkus-config-management-metrics-001` | `management.metrics.*` | メトリクス設定検出 |
| `springboot-to-quarkus-config-springdoc-api-docs-001` | `springdoc.api-docs.path` | OpenAPI パス設定検出 |
| `springboot-to-quarkus-config-springdoc-swagger-ui-001` | `springdoc.swagger-ui.path` | Swagger UI パス設定検出 |

### 3. SpringTodoApplication.java

| Rule ID | 検出箇所 | 期待される検出内容 |
|---------|---------|------------------|
| `springboot-to-quarkus-java-springbootapplication-001` | `@SpringBootApplication` | メインアノテーション検出 |
| `springboot-to-quarkus-java-springapplication-run-001` | `SpringApplication.run()` | アプリケーション起動メソッド検出 |

### 4. TodoService.java

| Rule ID | 検出箇所 | 期待される検出内容 |
|---------|---------|------------------|
| `springboot-to-quarkus-java-service-001` | `@Service` | サービスアノテーション検出 |
| `springboot-to-quarkus-java-transactional-001` | `@Transactional` (Spring) | トランザクションアノテーション検出（複数箇所） |
| `springboot-to-quarkus-data-specification-001` | `Specification<Todo>` | Specification 使用検出 |
| `springboot-to-quarkus-data-pageable-001` | `Pageable` | Pageable 使用検出 |
| `springboot-to-quarkus-data-sort-001` | `Sort` | Sort 使用検出 |
| `springboot-to-quarkus-web-entitynotfoundexception-001` | `EntityNotFoundException` | 例外クラス検出（複数箇所） |

### 5. TodoRepository.java

| Rule ID | 検出箇所 | 期待される検出内容 |
|---------|---------|------------------|
| `springboot-to-quarkus-java-repository-001` | `@Repository` | リポジトリアノテーション検出 |
| `springboot-to-quarkus-data-jparepository-001` | `extends JpaRepository` | JpaRepository 継承検出 |

### 6. TodoController.java

| Rule ID | 検出箇所 | 期待される検出内容 |
|---------|---------|------------------|
| `springboot-to-quarkus-web-restcontroller-001` | `@RestController` | RestController アノテーション検出 |
| `springboot-to-quarkus-web-requestmapping-001` | `@RequestMapping("/api/todos")` | RequestMapping 検出 |
| `springboot-to-quarkus-web-getmapping-001` | `@GetMapping` | GetMapping 検出（複数箇所） |
| `springboot-to-quarkus-web-postmapping-001` | `@PostMapping` | PostMapping 検出 |
| `springboot-to-quarkus-web-putmapping-001` | `@PutMapping("/{id}")` | PutMapping 検出 |
| `springboot-to-quarkus-web-patchmapping-001` | `@PatchMapping("/{id}")` | PatchMapping 検出 |
| `springboot-to-quarkus-web-deletemapping-001` | `@DeleteMapping("/{id}")` | DeleteMapping 検出 |
| `springboot-to-quarkus-web-pathvariable-001` | `@PathVariable UUID id` | PathVariable 検出（複数箇所） |
| `springboot-to-quarkus-web-requestparam-001` | `@RequestParam` | RequestParam 検出（複数箇所） |
| `springboot-to-quarkus-web-requestbody-001` | `@RequestBody` | RequestBody 検出（複数箇所） |
| `springboot-to-quarkus-web-responseentity-001` | `ResponseEntity<*>` | ResponseEntity 使用検出（複数箇所） |

### 7. HealthController.java

| Rule ID | 検出箇所 | 期待される検出内容 |
|---------|---------|------------------|
| `springboot-to-quarkus-web-restcontroller-001` | `@RestController` | RestController アノテーション検出 |
| `springboot-to-quarkus-web-requestmapping-001` | `@RequestMapping("/health")` | RequestMapping 検出 |
| `springboot-to-quarkus-web-getmapping-001` | `@GetMapping` | GetMapping 検出（複数箇所） |
| `springboot-to-quarkus-web-responseentity-001` | `ResponseEntity<*>` | ResponseEntity 使用検出（複数箇所） |
| `springboot-to-quarkus-web-httpstatus-001` | `HttpStatus.SERVICE_UNAVAILABLE` | HttpStatus 使用検出 |

### 8. ReadinessService.java

| Rule ID | 検出箇所 | 期待される検出内容 |
|---------|---------|------------------|
| `springboot-to-quarkus-java-service-001` | `@Service` | サービスアノテーション検出 |
| `springboot-to-quarkus-java-persistencecontext-001` | `@PersistenceContext` | PersistenceContext 検出 |
| `springboot-to-quarkus-health-eventlistener-001` | `@EventListener(ApplicationReadyEvent.class)` | EventListener 検出 |
| `springboot-to-quarkus-health-applicationreadyevent-001` | `ApplicationReadyEvent` | ApplicationReadyEvent 使用検出 |
| `springboot-to-quarkus-health-slf4j-logger-001` | SLF4J `Logger` | SLF4J Logger 使用検出 |

### 9. DTO クラス（CreateTodoRequest.java など）

**期待される検出**: なし

- Jakarta Bean Validation のアノテーション（`@NotBlank`, `@Size` など）は、Spring と Quarkus で共通のため検出されない
- DTO クラスは変更不要

### 10. Todo.java（Entity）

**期待される検出**: なし

- JPA 標準アノテーション（`@Entity`, `@Table`, `@Column` など）は、Spring と Quarkus で共通のため検出されない
- Entity クラスは変更不要

---

## Incident の優先度別分類

### 高優先度（Effort 3〜5, Category: mandatory）

- `springboot-to-quarkus-data-jparepository-001`: `JpaRepository` 継承（Effort: 5）
- `springboot-to-quarkus-data-specification-001`: `Specification` 使用（Effort: 5）
- `springboot-to-quarkus-data-pageable-001`: `Pageable` 使用（Effort: 3）
- `springboot-to-quarkus-web-restcontroller-001`: `@RestController`（Effort: 3）
- `springboot-to-quarkus-web-requestmapping-001`: `@RequestMapping`（Effort: 2）
- その他、HTTP メソッドマッピング、パラメータバインディング

### 中優先度（Effort 1〜2, Category: mandatory）

- pom.xml の依存関係変更（全 8 件）
- application.properties の設定変更（全 10〜12 件）

### 低優先度（Effort 1, Category: optional）

- `@Service`, `@Repository`, `@Component` の変更
- `@Autowired` の変更
- `@SpringBootApplication` の削除

---

## 検証手順

### 1. 分析の実行

```bash
mta-cli analyze \
  --input ./spring-todo \
  --output ./mta-report-spring-todo \
  --rules ./for-mta/springboot-to-quarkus-ruleset \
  --source springboot \
  --target quarkus \
  --overwrite
```

### 2. レポートの確認

```bash
open ./mta-report-spring-todo/static-report/index.html
```

### 3. Incident 総数の確認

- レポートの **Issues** セクションで、検出された incident の総数を確認
- 期待値（50〜70 件）と大きく異なる場合は、ルール定義を確認

### 4. 個別 Incident の確認

- 各ファイルごとに、期待される incident が検出されているか確認
- メッセージ内容が適切か、リンクが機能するか確認

### 5. 誤検知の確認

- DTO や Entity など、変更不要なクラスが incident として報告されていないか確認

---

## トラブルシューティング

### 期待される Incident が検出されない

1. **ルール定義の確認**:
   - `when` 条件が正しく記述されているか
   - パターンマッチングが機能しているか

2. **labels の確認**:
   - `--source springboot --target quarkus` を指定しているか

3. **MTA のバージョン確認**:
   - MTA CLI のバージョンが 8.0.1 以上か

### Incident が多すぎる（誤検知）

1. **パターンの精度向上**:
   - Java アノテーション検出で FQN を使用
   - ファイルパターンを適切に絞る

2. **category の見直し**:
   - 誤検知が多いルールは `category: potential` または `optional` に変更

---

## まとめ

- `spring-todo` アプリケーションで、約 **50〜70 件**の incident が検出される見込み
- 各ファイルごとに、期待される検出パターンを確認してください
- 実際の検出結果と期待値を比較して、ルールセットの品質を改善してください
