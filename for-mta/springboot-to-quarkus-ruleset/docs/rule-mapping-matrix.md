# Rule Mapping Matrix

このドキュメントは、Spring Boot → Quarkus 移行ルールセットに含まれる全ルールの一覧と、それぞれの検出対象・推奨アクションをまとめたものです。

## 凡例

- **Category**:
  - `M` = mandatory（必須）
  - `P` = potential（設計判断必要）
  - `O` = optional（任意）
- **Effort**: 1〜5（修正に必要な工数）
- **Priority**: 優先度（高/中/低）

---

## 01. pom.xml（Maven 依存関係・プラグイン）

| Rule ID | 検出内容 | 推奨アクション | Category | Effort | Priority |
|---------|---------|--------------|----------|--------|----------|
| `springboot-to-quarkus-pom-parent-001` | Spring Boot parent POM | `<parent>` 削除、Quarkus BOM を `<dependencyManagement>` で import | M | 2 | 高 |
| `springboot-to-quarkus-pom-starter-web-001` | `spring-boot-starter-web` | `quarkus-rest` + `quarkus-rest-jackson` に置き換え | M | 2 | 高 |
| `springboot-to-quarkus-pom-starter-data-jpa-001` | `spring-boot-starter-data-jpa` | `quarkus-hibernate-orm` + `quarkus-jdbc-postgresql` に置き換え | M | 2 | 高 |
| `springboot-to-quarkus-pom-starter-validation-001` | `spring-boot-starter-validation` | `quarkus-hibernate-validator` に置き換え | M | 1 | 中 |
| `springboot-to-quarkus-pom-starter-actuator-001` | `spring-boot-starter-actuator` | `quarkus-smallrye-health` + `quarkus-micrometer-registry-prometheus` に置き換え | M | 2 | 中 |
| `springboot-to-quarkus-pom-micrometer-prometheus-001` | `micrometer-registry-prometheus` | `quarkus-micrometer-registry-prometheus` に置き換え | M | 1 | 中 |
| `springboot-to-quarkus-pom-spring-boot-plugin-001` | `spring-boot-maven-plugin` | `quarkus-maven-plugin` に置き換え | M | 2 | 高 |
| `springboot-to-quarkus-pom-springdoc-openapi-001` | `springdoc-openapi-*` | `quarkus-smallrye-openapi` に置き換え | M | 2 | 中 |

---

## 02. application.properties（設定ファイル）

| Rule ID | 検出内容 | 推奨アクション | Category | Effort | Priority |
|---------|---------|--------------|----------|--------|----------|
| `springboot-to-quarkus-config-server-port-001` | `server.port` | `quarkus.http.port` に変更 | M | 1 | 中 |
| `springboot-to-quarkus-config-application-name-001` | `spring.application.name` | `quarkus.application.name` に変更 | O | 1 | 低 |
| `springboot-to-quarkus-config-datasource-001` | `spring.datasource.*` | `quarkus.datasource.*` に変更、`db-kind` を明示 | M | 2 | 高 |
| `springboot-to-quarkus-config-jpa-hibernate-ddl-auto-001` | `spring.jpa.hibernate.ddl-auto` | `quarkus.hibernate-orm.database.generation` に変更 | M | 1 | 中 |
| `springboot-to-quarkus-config-jpa-show-sql-001` | `spring.jpa.show-sql` | `quarkus.hibernate-orm.log.sql` に変更 | M | 1 | 低 |
| `springboot-to-quarkus-config-jpa-naming-strategy-001` | `spring.jpa.hibernate.naming.physical-strategy` | `quarkus.hibernate-orm.physical-naming-strategy` に変更 | M | 1 | 低 |
| `springboot-to-quarkus-config-logging-level-001` | `logging.level.*` | `quarkus.log.level` / `quarkus.log.category."<category>".level` に変更 | M | 1 | 中 |
| `springboot-to-quarkus-config-logging-pattern-001` | `logging.pattern.console` | `quarkus.log.console.format` に変更（フォーマット文法注意） | O | 2 | 低 |
| `springboot-to-quarkus-config-management-endpoints-001` | `management.endpoints.*` | Quarkus では自動有効化（詳細設定通常不要） | P | 2 | 中 |
| `springboot-to-quarkus-config-management-metrics-001` | `management.metrics.*` | `quarkus.micrometer.*` に変更 | M | 1 | 中 |
| `springboot-to-quarkus-config-springdoc-api-docs-001` | `springdoc.api-docs.path` | `quarkus.smallrye-openapi.path` に変更 | M | 1 | 中 |
| `springboot-to-quarkus-config-springdoc-swagger-ui-001` | `springdoc.swagger-ui.path` | `quarkus.swagger-ui.path` に変更 | M | 1 | 中 |

---

## 03. Java コア（アノテーション・DI・トランザクション）

| Rule ID | 検出内容 | 推奨アクション | Category | Effort | Priority |
|---------|---------|--------------|----------|--------|----------|
| `springboot-to-quarkus-java-springbootapplication-001` | `@SpringBootApplication` | 通常、クラスごと削除可能 | O | 1 | 低 |
| `springboot-to-quarkus-java-springapplication-run-001` | `SpringApplication.run()` | 通常、削除可能 | O | 1 | 低 |
| `springboot-to-quarkus-java-service-001` | `@Service` | `@ApplicationScoped` に変更 | O | 1 | 低 |
| `springboot-to-quarkus-java-repository-001` | `@Repository` | `@ApplicationScoped` に変更（ただし `JpaRepository` 使用時は設計見直し） | O | 1 | 低 |
| `springboot-to-quarkus-java-component-001` | `@Component` | `@ApplicationScoped` に変更 | O | 1 | 低 |
| `springboot-to-quarkus-java-configuration-001` | `@Configuration` | `@ApplicationScoped` + `@Produces` に変更 | P | 2 | 中 |
| `springboot-to-quarkus-java-autowired-001` | `@Autowired` | `@Inject` に変更 | O | 1 | 低 |
| `springboot-to-quarkus-java-value-001` | `@Value` | `@ConfigProperty` に変更 | M | 1 | 中 |
| `springboot-to-quarkus-java-qualifier-001` | `@Qualifier` | `@Named` に変更 | O | 1 | 低 |
| `springboot-to-quarkus-java-transactional-001` | Spring `@Transactional` | Jakarta `@Transactional` に変更 | M | 1 | 低 |
| `springboot-to-quarkus-java-persistencecontext-001` | `@PersistenceContext` | `@Inject` に変更（推奨） | O | 1 | 低 |

---

## 04. Java Web（Controller / REST API）

| Rule ID | 検出内容 | 推奨アクション | Category | Effort | Priority |
|---------|---------|--------------|----------|--------|----------|
| `springboot-to-quarkus-web-restcontroller-001` | `@RestController` | `@Path` + `@Produces` + `@Consumes` に変更 | M | 3 | 高 |
| `springboot-to-quarkus-web-controller-001` | `@Controller` | REST API なら `@Path` へ、View なら Qute 等へ移行 | M | 3 | 高 |
| `springboot-to-quarkus-web-requestmapping-001` | `@RequestMapping` | `@Path` に変更 | M | 2 | 高 |
| `springboot-to-quarkus-web-getmapping-001` | `@GetMapping` | `@GET` + `@Path` に変更 | M | 1 | 高 |
| `springboot-to-quarkus-web-postmapping-001` | `@PostMapping` | `@POST` に変更 | M | 1 | 高 |
| `springboot-to-quarkus-web-putmapping-001` | `@PutMapping` | `@PUT` に変更 | M | 1 | 高 |
| `springboot-to-quarkus-web-patchmapping-001` | `@PatchMapping` | `@PATCH` に変更 | M | 1 | 高 |
| `springboot-to-quarkus-web-deletemapping-001` | `@DeleteMapping` | `@DELETE` に変更 | M | 1 | 高 |
| `springboot-to-quarkus-web-pathvariable-001` | `@PathVariable` | `@PathParam` に変更 | M | 1 | 高 |
| `springboot-to-quarkus-web-requestparam-001` | `@RequestParam` | `@QueryParam` + `@DefaultValue` に変更 | M | 1 | 高 |
| `springboot-to-quarkus-web-requestbody-001` | `@RequestBody` | アノテーション不要 | M | 1 | 高 |
| `springboot-to-quarkus-web-requestheader-001` | `@RequestHeader` | `@HeaderParam` に変更 | M | 1 | 中 |
| `springboot-to-quarkus-web-cookievalue-001` | `@CookieValue` | `@CookieParam` に変更 | M | 1 | 中 |
| `springboot-to-quarkus-web-responseentity-001` | `ResponseEntity` | `Response` または直接型を返す | P | 2 | 高 |
| `springboot-to-quarkus-web-httpstatus-001` | `HttpStatus` | `Response.Status` に変更 | O | 1 | 低 |
| `springboot-to-quarkus-web-entitynotfoundexception-001` | `EntityNotFoundException` | JAX-RS 例外 (`NotFoundException` 等) に変更 | P | 1 | 中 |

---

## 05. Java Data（JPA / Repository）

| Rule ID | 検出内容 | 推奨アクション | Category | Effort | Priority |
|---------|---------|--------------|----------|--------|----------|
| `springboot-to-quarkus-data-jparepository-001` | `JpaRepository` 継承 | `EntityManager` ベース実装または Panache へ移行 | M | 5 | 高 |
| `springboot-to-quarkus-data-crudrepository-001` | `CrudRepository` 継承 | `EntityManager` ベース実装または Panache へ移行 | M | 5 | 高 |
| `springboot-to-quarkus-data-paging-and-sorting-repository-001` | `PagingAndSortingRepository` 継承 | `EntityManager` ベース実装 | M | 5 | 高 |
| `springboot-to-quarkus-data-specification-001` | `Specification` 使用 | Criteria API で動的クエリを実装 | P | 5 | 高 |
| `springboot-to-quarkus-data-pageable-001` | `Pageable` 使用 | `setFirstResult()` + `setMaxResults()` で実装 | P | 3 | 高 |
| `springboot-to-quarkus-data-sort-001` | `Sort` 使用 | Criteria API の `orderBy()` で実装 | P | 3 | 高 |
| `springboot-to-quarkus-data-page-001` | `Page` 型 | `List` 返却またはカスタム DTO 作成 | P | 2 | 中 |

---

## 06. Java Health（ヘルスチェック・ライフサイクル）

| Rule ID | 検出内容 | 推奨アクション | Category | Effort | Priority |
|---------|---------|--------------|----------|--------|----------|
| `springboot-to-quarkus-health-eventlistener-001` | `@EventListener` | CDI Observer (`@Observes`) に変更 | P | 2 | 中 |
| `springboot-to-quarkus-health-applicationreadyevent-001` | `ApplicationReadyEvent` | `StartupEvent` に変更 | P | 2 | 中 |
| `springboot-to-quarkus-health-slf4j-logger-001` | SLF4J `Logger` | JBoss Logging 推奨（SLF4J も使用可） | O | 1 | 低 |

---

## ルール総数

- **pom.xml**: 8 ルール
- **application.properties**: 12 ルール
- **Java コア**: 11 ルール
- **Java Web**: 16 ルール
- **Java Data**: 7 ルール
- **Java Health**: 3 ルール

**合計**: 57 ルール

---

## 次に追加すべきルールの候補

### 高優先度

1. **OpenAPI アノテーション**: `io.swagger.v3.oas.annotations.*` → `org.eclipse.microprofile.openapi.annotations.*`
2. **派生クエリメソッド**: `findByTitle`, `findByCompletedTrue` などの検出と移行ヒント
3. **Spring Batch**: Batch 処理の移行（該当する場合）
4. **Spring Security**: セキュリティ実装の移行（該当する場合）

### 中優先度

1. **カスタム Validator**: Bean Validation カスタム実装の移行
2. **@Scheduled**: スケジュール実行の移行（`@Scheduled` → Quarkus Scheduler）
3. **RestTemplate / WebClient**: HTTP クライアントの移行（`RestClient` 等）
4. **ApplicationContext**: Spring コンテキスト直接操作の検出

### 低優先度

1. **プロファイル設定**: `application-{profile}.properties` の移行
2. **@ConditionalOnProperty**: 条件付き Bean 定義の移行
3. **カスタム例外ハンドラー**: `@ControllerAdvice` / `ExceptionHandler` の移行

---

## 参考

- [comparison.md](../../comparison.md) - Spring Boot と Quarkus の詳細比較
- [effort-guideline.md](effort-guideline.md) - Effort とカテゴリの基準
- [known-limitations.md](known-limitations.md) - 既知の制約事項
