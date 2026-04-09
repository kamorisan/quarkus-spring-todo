# Sample Input Notes

このドキュメントでは、ルールセットのテスト・検証に使用できるサンプル入力のパターンをまとめています。

---

## 検証用サンプルアプリケーション

このリポジトリ内の以下のアプリケーションを使用して、ルールセットの動作を検証できます:

### spring-todo

Spring Boot 3.3.0 で実装された Todo アプリケーション

**検証ポイント**:
- Spring Boot Parent POM
- `spring-boot-starter-web`, `spring-boot-starter-data-jpa` などの starter
- `spring-boot-maven-plugin`
- `@SpringBootApplication`, `@RestController`, `@Service`, `@Repository`
- `JpaRepository` の使用
- `@RequestMapping`, `@GetMapping`, `@PostMapping` など
- `@PathVariable`, `@RequestParam`, `@RequestBody`
- `ResponseEntity` の使用
- `application.properties` の設定（`server.port`, `spring.datasource.*`, `spring.jpa.*` など）
- `@EventListener(ApplicationReadyEvent.class)`
- SLF4J Logger

### 実行例

```bash
# spring-todo を分析
mta-cli analyze \
  --input ./spring-todo \
  --output ./mta-report-spring-todo \
  --rules ./for-mta/springboot-to-quarkus-ruleset \
  --source springboot \
  --target quarkus \
  --overwrite

# レポート確認
open ./mta-report-spring-todo/static-report/index.html
```

---

## 期待される検出パターン

### 01. pom.xml

以下の incident が検出されるはずです:

- `springboot-to-quarkus-pom-parent-001`: Spring Boot parent POM
- `springboot-to-quarkus-pom-starter-web-001`: `spring-boot-starter-web`
- `springboot-to-quarkus-pom-starter-data-jpa-001`: `spring-boot-starter-data-jpa`
- `springboot-to-quarkus-pom-starter-validation-001`: `spring-boot-starter-validation`
- `springboot-to-quarkus-pom-starter-actuator-001`: `spring-boot-starter-actuator`
- `springboot-to-quarkus-pom-micrometer-prometheus-001`: `micrometer-registry-prometheus`
- `springboot-to-quarkus-pom-spring-boot-plugin-001`: `spring-boot-maven-plugin`
- `springboot-to-quarkus-pom-springdoc-openapi-001`: `springdoc-openapi-starter-webmvc-ui`

### 02. application.properties

以下の incident が検出されるはずです:

- `springboot-to-quarkus-config-server-port-001`: `server.port`
- `springboot-to-quarkus-config-datasource-001`: `spring.datasource.*`
- `springboot-to-quarkus-config-jpa-hibernate-ddl-auto-001`: `spring.jpa.hibernate.ddl-auto`
- `springboot-to-quarkus-config-jpa-show-sql-001`: `spring.jpa.show-sql`
- `springboot-to-quarkus-config-jpa-naming-strategy-001`: `spring.jpa.hibernate.naming.physical-strategy`
- `springboot-to-quarkus-config-logging-level-001`: `logging.level.*`
- `springboot-to-quarkus-config-logging-pattern-001`: `logging.pattern.console`
- `springboot-to-quarkus-config-management-endpoints-001`: `management.endpoints.*`
- `springboot-to-quarkus-config-management-metrics-001`: `management.metrics.*`
- `springboot-to-quarkus-config-springdoc-api-docs-001`: `springdoc.api-docs.path`
- `springboot-to-quarkus-config-springdoc-swagger-ui-001`: `springdoc.swagger-ui.path`

### 03. Java コア

以下の incident が検出されるはずです:

- `springboot-to-quarkus-java-springbootapplication-001`: `@SpringBootApplication`（`SpringTodoApplication.java`）
- `springboot-to-quarkus-java-springapplication-run-001`: `SpringApplication.run()`
- `springboot-to-quarkus-java-service-001`: `@Service`（`TodoService.java`）
- `springboot-to-quarkus-java-repository-001`: `@Repository`（`TodoRepository.java`）
- `springboot-to-quarkus-java-transactional-001`: Spring `@Transactional`（`TodoService.java`）
- `springboot-to-quarkus-java-persistencecontext-001`: `@PersistenceContext`（`ReadinessService.java`）

### 04. Java Web

以下の incident が検出されるはずです:

- `springboot-to-quarkus-web-restcontroller-001`: `@RestController`（`TodoController.java`, `HealthController.java`）
- `springboot-to-quarkus-web-requestmapping-001`: `@RequestMapping`（`TodoController.java`, `HealthController.java`）
- `springboot-to-quarkus-web-getmapping-001`: `@GetMapping`（複数箇所）
- `springboot-to-quarkus-web-postmapping-001`: `@PostMapping`（`TodoController.java`）
- `springboot-to-quarkus-web-putmapping-001`: `@PutMapping`（`TodoController.java`）
- `springboot-to-quarkus-web-patchmapping-001`: `@PatchMapping`（`TodoController.java`）
- `springboot-to-quarkus-web-deletemapping-001`: `@DeleteMapping`（`TodoController.java`）
- `springboot-to-quarkus-web-pathvariable-001`: `@PathVariable`（複数箇所）
- `springboot-to-quarkus-web-requestparam-001`: `@RequestParam`（`TodoController.java`）
- `springboot-to-quarkus-web-requestbody-001`: `@RequestBody`（複数箇所）
- `springboot-to-quarkus-web-responseentity-001`: `ResponseEntity`（複数箇所）
- `springboot-to-quarkus-web-httpstatus-001`: `HttpStatus`（`HealthController.java`）
- `springboot-to-quarkus-web-entitynotfoundexception-001`: `EntityNotFoundException`（`TodoService.java`）

### 05. Java Data

以下の incident が検出されるはずです:

- `springboot-to-quarkus-data-jparepository-001`: `JpaRepository`（`TodoRepository.java`）
- `springboot-to-quarkus-data-specification-001`: `Specification`（`TodoService.java`）
- `springboot-to-quarkus-data-pageable-001`: `Pageable`（`TodoService.java`）
- `springboot-to-quarkus-data-sort-001`: `Sort`（`TodoService.java`）

### 06. Java Health

以下の incident が検出されるはずです:

- `springboot-to-quarkus-health-eventlistener-001`: `@EventListener`（`ReadinessService.java`）
- `springboot-to-quarkus-health-applicationreadyevent-001`: `ApplicationReadyEvent`（`ReadinessService.java`）
- `springboot-to-quarkus-health-slf4j-logger-001`: SLF4J `Logger`（複数箇所）

---

## 検証チェックリスト

### ルールの網羅性確認

- [ ] pom.xml のすべての検出パターンが機能する
- [ ] application.properties のすべての検出パターンが機能する
- [ ] Java コアのアノテーション検出が機能する
- [ ] Java Web の REST API 関連検出が機能する
- [ ] Java Data の JPA 関連検出が機能する
- [ ] Java Health のイベント・ロギング検出が機能する

### 誤検知の確認

- [ ] Quarkus のコード（`quarkus-todo`）を分析しても、Spring Boot 関連の incident が検出されない
- [ ] DTO や Entity など、変更不要なクラスが incident として報告されない

### メッセージの確認

- [ ] 各 incident のメッセージが具体的で、移行ヒントを含んでいる
- [ ] リンクが正しく機能する

---

## トラブルシューティング

### ルールが検出されない場合

1. **labels の確認**:
   - `--source springboot --target quarkus` を指定しているか
   - ruleset.yaml に `konveyor.io/source=springboot` と `konveyor.io/target=quarkus` が含まれているか

2. **when 条件の確認**:
   - パターンが正しく記述されているか
   - ファイルパスやパッケージ名が間違っていないか

3. **MTA のバージョン確認**:
   - MTA CLI のバージョンが最新か（8.0.1 以上推奨）

### 誤検知が発生する場合

1. **パターンの精度向上**:
   - Java アノテーション検出は FQN ベースを使用
   - ファイルパターンを適切に絞る

2. **category の見直し**:
   - 誤検知が多い場合は `category: potential` または `optional` に変更

---

## まとめ

- `spring-todo` アプリケーションで、57ルール中の多くが検出されるはず
- 期待される incident の詳細は `expected-incidents.md` を参照
- 実際の検出結果と期待値を比較して、ルールセットの品質を確認してください
