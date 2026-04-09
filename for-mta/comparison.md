# Spring Boot → Quarkus マイグレーション比較分析

このドキュメントは、Red Hat Migration Toolkit for Applications (MTA) のカスタムルール作成のために、Spring Boot TodoアプリケーションとQuarkus Todoアプリケーションの詳細な比較を提供します。

## 目次
1. [プロジェクト構成とビルド設定](#1-プロジェクト構成とビルド設定)
2. [設定ファイル](#2-設定ファイル)
3. [メインクラス](#3-メインクラス)
4. [エンティティ](#4-エンティティ)
5. [リポジトリ層](#5-リポジトリ層)
6. [サービス層](#6-サービス層)
7. [コントローラ層](#7-コントローラ層)
8. [DTO](#8-dto)
9. [ヘルスチェック](#9-ヘルスチェック)
10. [マイグレーション概要](#10-マイグレーション概要)

---

## 1. プロジェクト構成とビルド設定

### 1.1 pom.xml

#### Spring Boot版
```xml
<parent>
    <groupId>org.springframework.boot</groupId>
    <artifactId>spring-boot-starter-parent</artifactId>
    <version>3.3.0</version>
</parent>

<dependencies>
    <!-- Spring Boot Web -->
    <dependency>
        <groupId>org.springframework.boot</groupId>
        <artifactId>spring-boot-starter-web</artifactId>
    </dependency>

    <!-- Spring Data JPA -->
    <dependency>
        <groupId>org.springframework.boot</groupId>
        <artifactId>spring-boot-starter-data-jpa</artifactId>
    </dependency>

    <!-- Validation -->
    <dependency>
        <groupId>org.springframework.boot</groupId>
        <artifactId>spring-boot-starter-validation</artifactId>
    </dependency>

    <!-- Actuator -->
    <dependency>
        <groupId>org.springframework.boot</groupId>
        <artifactId>spring-boot-starter-actuator</artifactId>
    </dependency>

    <!-- Micrometer Prometheus -->
    <dependency>
        <groupId>io.micrometer</groupId>
        <artifactId>micrometer-registry-prometheus</artifactId>
    </dependency>

    <!-- OpenAPI -->
    <dependency>
        <groupId>org.springdoc</groupId>
        <artifactId>springdoc-openapi-starter-webmvc-ui</artifactId>
        <version>2.5.0</version>
    </dependency>
</dependencies>
```

#### Quarkus版
```xml
<dependencyManagement>
    <dependencies>
        <dependency>
            <groupId>io.quarkus.platform</groupId>
            <artifactId>quarkus-bom</artifactId>
            <version>3.17.0</version>
            <type>pom</type>
            <scope>import</scope>
        </dependency>
    </dependencies>
</dependencyManagement>

<dependencies>
    <!-- REST (Spring Webに相当) -->
    <dependency>
        <groupId>io.quarkus</groupId>
        <artifactId>quarkus-rest</artifactId>
    </dependency>
    <dependency>
        <groupId>io.quarkus</groupId>
        <artifactId>quarkus-rest-jackson</artifactId>
    </dependency>

    <!-- JPA + PostgreSQL (Spring Data JPAに相当) -->
    <dependency>
        <groupId>io.quarkus</groupId>
        <artifactId>quarkus-hibernate-orm</artifactId>
    </dependency>
    <dependency>
        <groupId>io.quarkus</groupId>
        <artifactId>quarkus-jdbc-postgresql</artifactId>
    </dependency>

    <!-- Validation -->
    <dependency>
        <groupId>io.quarkus</groupId>
        <artifactId>quarkus-hibernate-validator</artifactId>
    </dependency>

    <!-- OpenAPI -->
    <dependency>
        <groupId>io.quarkus</groupId>
        <artifactId>quarkus-smallrye-openapi</artifactId>
    </dependency>

    <!-- Metrics (Actuator相当) -->
    <dependency>
        <groupId>io.quarkus</groupId>
        <artifactId>quarkus-micrometer-registry-prometheus</artifactId>
    </dependency>

    <!-- Health (Actuator Health相当) -->
    <dependency>
        <groupId>io.quarkus</groupId>
        <artifactId>quarkus-smallrye-health</artifactId>
    </dependency>

    <!-- Arc (CDI - DIコンテナ) -->
    <dependency>
        <groupId>io.quarkus</groupId>
        <artifactId>quarkus-arc</artifactId>
    </dependency>
</dependencies>
```

#### 変更理由
- **Spring Boot Parent → Quarkus BOM**: QuarkusはSpringのようなparent POMを使わず、dependencyManagementでBOMをimport
- **starter形式**: Spring Bootの`spring-boot-starter-*`から、Quarkusの`quarkus-*`に変更
- **Web層**: `spring-boot-starter-web` (Spring MVC) → `quarkus-rest` (RESTEasy Reactive/JAX-RS)
- **データアクセス**: `spring-boot-starter-data-jpa` → `quarkus-hibernate-orm` + `quarkus-jdbc-postgresql`
  - Spring Data JPAの抽象化は使わず、JPA EntityManagerを直接使用
- **CDI**: Quarkusでは明示的に`quarkus-arc`を追加 (QuarkusのCDI実装)
- **ビルドプラグイン**: `spring-boot-maven-plugin` → `quarkus-maven-plugin`

#### MTA検出パターン
```xml
<!-- 検出: Spring Boot starter依存関係 -->
<dependency>
    <groupId>org.springframework.boot</groupId>
    <artifactId>spring-boot-starter-*</artifactId>
</dependency>

<!-- 提案: Quarkus Extension -->
<dependency>
    <groupId>io.quarkus</groupId>
    <artifactId>quarkus-{対応する機能}</artifactId>
</dependency>
```

#### マッピングテーブル
| Spring Boot Starter | Quarkus Extension | 説明 |
|---------------------|-------------------|------|
| `spring-boot-starter-web` | `quarkus-rest` + `quarkus-rest-jackson` | RESTful Web API |
| `spring-boot-starter-data-jpa` | `quarkus-hibernate-orm` + `quarkus-jdbc-postgresql` | JPA/Hibernate ORM |
| `spring-boot-starter-validation` | `quarkus-hibernate-validator` | Bean Validation |
| `spring-boot-starter-actuator` | `quarkus-smallrye-health` + `quarkus-micrometer-registry-prometheus` | ヘルスチェック・メトリクス |
| `springdoc-openapi-starter-webmvc-ui` | `quarkus-smallrye-openapi` | OpenAPI/Swagger |

---

## 2. 設定ファイル

### 2.1 application.properties

#### Spring Boot版
```properties
# Server Port
server.port=8082

# Datasource - PostgreSQL
spring.datasource.url=${POSTGRESQL_URL:jdbc:postgresql://localhost:5432/tododb}
spring.datasource.driver-class-name=org.postgresql.Driver
spring.datasource.username=${POSTGRESQL_USER:todouser}
spring.datasource.password=${POSTGRESQL_PASSWORD:todopass123}

# JPA/Hibernate
spring.jpa.hibernate.ddl-auto=${HIBERNATE_DDL_AUTO:update}
spring.jpa.show-sql=false
spring.jpa.properties.hibernate.format_sql=false
spring.jpa.hibernate.naming.physical-strategy=org.hibernate.boot.model.naming.CamelCaseToUnderscoresNamingStrategy

# Logging
logging.level.root=INFO
logging.pattern.console=%d{yyyy-MM-dd HH:mm:ss.SSS} %-5level [%logger{36}] - %msg%n

# Actuator
management.endpoints.web.exposure.include=health,prometheus,info,metrics
management.endpoint.health.show-details=always
management.metrics.export.prometheus.enabled=true
management.endpoint.health.probes.enabled=true
management.health.readiness.enabled=true
management.health.liveness.enabled=true

# OpenAPI
springdoc.api-docs.path=/openapi
springdoc.swagger-ui.path=/swagger-ui
```

#### Quarkus版
```properties
# HTTP Port
quarkus.http.port=8081

# Datasource - PostgreSQL
quarkus.datasource.db-kind=postgresql
quarkus.datasource.jdbc.url=${POSTGRESQL_URL:jdbc:postgresql://localhost:5432/tododb}
quarkus.datasource.username=${POSTGRESQL_USER:todouser}
quarkus.datasource.password=${POSTGRESQL_PASSWORD:todopass123}

# Hibernate
quarkus.hibernate-orm.database.generation=${HIBERNATE_GENERATION:update}
quarkus.hibernate-orm.log.sql=false
quarkus.hibernate-orm.physical-naming-strategy=org.hibernate.boot.model.naming.CamelCaseToUnderscoresNamingStrategy

# Logging
quarkus.log.level=INFO
quarkus.log.console.format=%d{yyyy-MM-dd HH:mm:ss.SSS} %-5p [%c{2.}] %s%e%n

# OpenAPI
quarkus.smallrye-openapi.path=/openapi
quarkus.swagger-ui.always-include=true
quarkus.swagger-ui.path=/swagger-ui

# Metrics
quarkus.micrometer.export.prometheus.enabled=true
quarkus.micrometer.export.prometheus.path=/q/metrics
```

#### 変更理由
- **プレフィックスの統一**: Springは機能ごとに異なるプレフィックス(`server.`, `spring.`, `management.`)を使うが、Quarkusはすべて`quarkus.`で統一
- **サーバーポート**: `server.port` → `quarkus.http.port`
- **データソース設定**:
  - `spring.datasource.*` → `quarkus.datasource.*`
  - Quarkusでは`db-kind`で明示的にDBタイプを指定
  - `driver-class-name`は不要（db-kindから自動推論）
- **Hibernate設定**:
  - `spring.jpa.hibernate.*` → `quarkus.hibernate-orm.*`
  - `ddl-auto` → `database.generation`
- **ロギング**:
  - `logging.*` → `quarkus.log.*`
  - フォーマット文法が若干異なる
- **Actuator/Health**:
  - Spring Actuatorの詳細設定は不要
  - Quarkusは`quarkus-smallrye-health`をdependencyに追加するだけで自動的に`/q/health`エンドポイントが有効化
- **メトリクス**:
  - `management.metrics.*` → `quarkus.micrometer.*`
  - パスは`/q/metrics`に標準化

#### MTA検出パターン
```properties
# 検出パターン
server.port=.*
spring.datasource.*
spring.jpa.*
management.*
logging.*
springdoc.*

# 提案される変更
quarkus.http.port=
quarkus.datasource.*
quarkus.hibernate-orm.*
quarkus.micrometer.*
quarkus.log.*
quarkus.smallrye-openapi.*
```

#### プロパティマッピング
| Spring Boot Property | Quarkus Property | 備考 |
|----------------------|------------------|------|
| `server.port` | `quarkus.http.port` | HTTPポート |
| `spring.datasource.url` | `quarkus.datasource.jdbc.url` | DB接続URL |
| `spring.datasource.driver-class-name` | (不要) | `quarkus.datasource.db-kind`から推論 |
| `spring.datasource.username` | `quarkus.datasource.username` | 同じ |
| `spring.datasource.password` | `quarkus.datasource.password` | 同じ |
| `spring.jpa.hibernate.ddl-auto` | `quarkus.hibernate-orm.database.generation` | スキーマ生成戦略 |
| `spring.jpa.show-sql` | `quarkus.hibernate-orm.log.sql` | SQL出力 |
| `logging.level.root` | `quarkus.log.level` | ログレベル |
| `management.endpoints.web.exposure.include` | (不要) | Quarkusは自動的に有効化 |
| `springdoc.api-docs.path` | `quarkus.smallrye-openapi.path` | OpenAPI JSON path |
| `springdoc.swagger-ui.path` | `quarkus.swagger-ui.path` | Swagger UI path |

---

## 3. メインクラス

### 3.1 アプリケーションエントリポイント

#### Spring Boot版
```java
package com.demo;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

@SpringBootApplication
public class SpringTodoApplication {

    public static void main(String[] args) {
        SpringApplication.run(SpringTodoApplication.class, args);
    }
}
```

#### Quarkus版
**メインクラスは不要**

#### 変更理由
- **@SpringBootApplication**: Springでは`@Configuration`、`@EnableAutoConfiguration`、`@ComponentScan`を組み合わせたアノテーション
- **Quarkusではmainクラス不要**:
  - Quarkus Arcが自動的にCDI Beanをスキャン・登録
  - アプリケーション起動はQuarkusランタイムが管理
  - `quarkus-maven-plugin`が自動的にエントリポイントを生成
- **理由**: Quarkusはビルド時最適化（AOTコンパイル）を行うため、実行時のクラスパススキャンを回避し、起動時間を最小化

#### MTA検出パターン
```java
// 検出: Spring Bootメインクラス
@SpringBootApplication
public class *Application {
    public static void main(String[] args) {
        SpringApplication.run(*.class, args);
    }
}

// 提案: このクラスはQuarkusでは不要（削除可能）
// 説明: Quarkusでは自動的にアプリケーションを起動します
```

---

## 4. エンティティ

### 4.1 Todo Entity

#### Spring Boot版とQuarkus版
**完全に同じコード（変更なし）**

```java
package com.demo.entity;

import jakarta.persistence.*;
import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

@Entity
@Table(name = "todos")
public class Todo {

    @Id
    private UUID id;

    @Column(nullable = false, length = 120)
    private String title;

    @Column(length = 1000)
    private String description;

    @Column(nullable = false)
    private Boolean completed = false;

    @Column
    private LocalDate dueDate;

    @Column(nullable = false, updatable = false)
    private Instant createdAt;

    @Column(nullable = false)
    private Instant updatedAt;

    @PrePersist
    protected void onCreate() {
        if (id == null) {
            id = UUID.randomUUID();
        }
        createdAt = Instant.now();
        updatedAt = Instant.now();
    }

    @PreUpdate
    protected void onUpdate() {
        updatedAt = Instant.now();
    }

    // Getters and Setters...
}
```

#### 変更理由
**変更なし** - Jakarta Persistence (JPA) 標準アノテーションを使用しているため、SpringとQuarkus間で互換性あり

#### 重要ポイント
- `jakarta.persistence.*` パッケージ（JPA 3.0+、Jakarta EE）を使用
- `@Entity`, `@Table`, `@Id`, `@Column`: JPA標準アノテーションはそのまま利用可能
- `@PrePersist`, `@PreUpdate`: ライフサイクルコールバックもJPA標準
- Spring Data JPAの独自アノテーション（`@CreatedDate`, `@LastModifiedDate`など）を使用していないため、変更不要

#### MTA検出パターン
```java
// エンティティクラスは基本的に変更不要
// ただし、以下の場合は注意:
// 1. Spring Data JPA固有のアノテーション使用時
@CreatedDate  // → @PrePersist メソッドで対応
@LastModifiedDate  // → @PreUpdate メソッドで対応
@CreatedBy  // → カスタム実装が必要
@LastModifiedBy  // → カスタム実装が必要
```

---

## 5. リポジトリ層

### 5.1 TodoRepository

#### Spring Boot版
```java
package com.demo.repository;

import com.demo.entity.Todo;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;
import org.springframework.stereotype.Repository;

import java.util.UUID;

@Repository
public interface TodoRepository extends JpaRepository<Todo, UUID>, JpaSpecificationExecutor<Todo> {
}
```

#### Quarkus版
```java
package com.demo.repository;

import com.demo.entity.Todo;
import jakarta.enterprise.context.ApplicationScoped;
import jakarta.persistence.EntityManager;
import jakarta.persistence.PersistenceContext;
import jakarta.persistence.criteria.CriteriaBuilder;
import jakarta.persistence.criteria.CriteriaQuery;
import jakarta.persistence.criteria.Predicate;
import jakarta.persistence.criteria.Root;
import jakarta.transaction.Transactional;

import java.util.ArrayList;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

@ApplicationScoped
public class TodoRepository {

    @PersistenceContext
    EntityManager em;

    @Transactional
    public Todo save(Todo todo) {
        if (todo.getId() == null) {
            em.persist(todo);
            return todo;
        } else {
            return em.merge(todo);
        }
    }

    public Optional<Todo> findById(UUID id) {
        Todo todo = em.find(Todo.class, id);
        return Optional.ofNullable(todo);
    }

    public List<Todo> findAll(Boolean completed, String query, int page, int size, String sort) {
        CriteriaBuilder cb = em.getCriteriaBuilder();
        CriteriaQuery<Todo> cq = cb.createQuery(Todo.class);
        Root<Todo> root = cq.from(Todo.class);

        List<Predicate> predicates = new ArrayList<>();

        if (completed != null) {
            predicates.add(cb.equal(root.get("completed"), completed));
        }

        if (query != null && !query.trim().isEmpty()) {
            predicates.add(cb.like(cb.lower(root.get("title")), "%" + query.toLowerCase() + "%"));
        }

        if (!predicates.isEmpty()) {
            cq.where(predicates.toArray(new Predicate[0]));
        }

        // Simple sorting (default: updatedAt desc)
        if (sort != null && sort.contains("updatedAt")) {
            if (sort.contains("asc")) {
                cq.orderBy(cb.asc(root.get("updatedAt")));
            } else {
                cq.orderBy(cb.desc(root.get("updatedAt")));
            }
        } else {
            cq.orderBy(cb.desc(root.get("updatedAt")));
        }

        return em.createQuery(cq)
                .setFirstResult(page * size)
                .setMaxResults(size)
                .getResultList();
    }

    @Transactional
    public void delete(Todo todo) {
        em.remove(em.contains(todo) ? todo : em.merge(todo));
    }
}
```

#### 変更理由

**Spring Data JPAの高レベル抽象化からJPA EntityManagerへの移行**

1. **インターフェース → クラス**:
   - Spring: `interface` + `extends JpaRepository` → Springが実装を自動生成
   - Quarkus: 通常の`class`で明示的に実装

2. **アノテーション**:
   - `@Repository` (Spring) → `@ApplicationScoped` (CDI)
   - CDIスコープアノテーションでBean管理

3. **メソッド実装**:
   - Spring Data JPAが提供する`save()`, `findById()`, `findAll()`, `delete()`を手動実装
   - `JpaSpecificationExecutor`の機能をCriteria APIで実装

4. **トランザクション管理**:
   - Springはサービス層で管理することが多いが、Quarkusではリポジトリ層でも`@Transactional`を付与

5. **EntityManager**:
   - `@PersistenceContext`でEntityManagerをインジェクト
   - SpringとQuarkusで同じJakarta EE標準アノテーション

#### Spring Data JPA vs JPA EntityManager
| Spring Data JPA | JPA EntityManager | 説明 |
|-----------------|-------------------|------|
| `repository.save(entity)` | `em.persist(entity)` (新規) / `em.merge(entity)` (更新) | エンティティの保存 |
| `repository.findById(id)` | `Optional.ofNullable(em.find(Entity.class, id))` | IDで検索 |
| `repository.findAll()` | Criteria APIまたはJPQL | 全件取得 |
| `repository.delete(entity)` | `em.remove(entity)` | 削除 |
| `Specification` | `CriteriaBuilder` + `CriteriaQuery` | 動的クエリ |
| `Pageable` | `setFirstResult()` + `setMaxResults()` | ページネーション |

#### MTA検出パターン
```java
// 検出: Spring Data JPA Repository
@Repository
public interface *Repository extends JpaRepository<*, *> {
}

// または
public interface *Repository extends CrudRepository<*, *> {
}

// 提案: JPA EntityManagerベースの実装に変更
@ApplicationScoped
public class *Repository {
    @PersistenceContext
    EntityManager em;

    // メソッドを手動実装
}
```

#### カスタムクエリメソッド
Spring Data JPAのカスタムクエリメソッド（例: `findByTitle`, `findByCompletedTrue`）は、Quarkusでは以下のように変換:

```java
// Spring Data JPA
public interface TodoRepository extends JpaRepository<Todo, UUID> {
    List<Todo> findByCompleted(Boolean completed);
    List<Todo> findByTitleContainingIgnoreCase(String title);
}

// Quarkus (Criteria API)
@ApplicationScoped
public class TodoRepository {
    @PersistenceContext
    EntityManager em;

    public List<Todo> findByCompleted(Boolean completed) {
        return em.createQuery("SELECT t FROM Todo t WHERE t.completed = :completed", Todo.class)
                 .setParameter("completed", completed)
                 .getResultList();
    }

    public List<Todo> findByTitleContainingIgnoreCase(String title) {
        return em.createQuery("SELECT t FROM Todo t WHERE LOWER(t.title) LIKE :title", Todo.class)
                 .setParameter("title", "%" + title.toLowerCase() + "%")
                 .getResultList();
    }
}
```

#### Quarkus Panache（代替アプローチ）
**注意**: このサンプルでは使用していませんが、Quarkusには`Panache`というSpring Data JPAライクな抽象化レイヤーがあります:

```java
// Panacheを使用した場合（ActiveRecordパターン）
@Entity
public class Todo extends PanacheEntity {
    // フィールド定義のみ
}

// 使用例
List<Todo> todos = Todo.find("completed", true).list();
Todo todo = Todo.findById(id);
todo.persist();
todo.delete();
```

Panacheを使うと移行が容易ですが、このサンプルではJPA標準の`EntityManager`を使用して、より汎用的なアプローチを採用しています。

---

## 6. サービス層

### 6.1 TodoService

#### Spring Boot版
```java
package com.demo.service;

import com.demo.dto.*;
import com.demo.entity.Todo;
import com.demo.repository.TodoRepository;
import jakarta.persistence.EntityNotFoundException;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.UUID;
import java.util.stream.Collectors;

@Service
public class TodoService {

    private final TodoRepository todoRepository;

    public TodoService(TodoRepository todoRepository) {
        this.todoRepository = todoRepository;
    }

    @Transactional
    public TodoResponse create(CreateTodoRequest request) {
        // ...実装...
    }

    @Transactional(readOnly = true)
    public List<TodoResponse> findAll(Boolean completed, String query, int page, int size, String sort) {
        Specification<Todo> spec = Specification.where(null);

        if (completed != null) {
            spec = spec.and((root, criteriaQuery, cb) ->
                    cb.equal(root.get("completed"), completed));
        }

        if (query != null && !query.trim().isEmpty()) {
            spec = spec.and((root, criteriaQuery, cb) ->
                    cb.like(cb.lower(root.get("title")), "%" + query.toLowerCase() + "%"));
        }

        Sort sortObj = Sort.by(Sort.Direction.DESC, "updatedAt");
        Pageable pageable = PageRequest.of(page, size, sortObj);

        return todoRepository.findAll(spec, pageable)
                .stream()
                .map(TodoResponse::new)
                .collect(Collectors.toList());
    }

    // ... その他のメソッド ...
}
```

#### Quarkus版
```java
package com.demo.service;

import com.demo.dto.*;
import com.demo.entity.Todo;
import com.demo.repository.TodoRepository;
import jakarta.enterprise.context.ApplicationScoped;
import jakarta.inject.Inject;
import jakarta.transaction.Transactional;
import jakarta.ws.rs.NotFoundException;

import java.util.List;
import java.util.UUID;
import java.util.stream.Collectors;

@ApplicationScoped
public class TodoService {

    @Inject
    TodoRepository todoRepository;

    @Transactional
    public TodoResponse create(CreateTodoRequest request) {
        // ...実装...（ほぼ同じ）
    }

    public List<TodoResponse> findAll(Boolean completed, String query, int page, int size, String sort) {
        return todoRepository.findAll(completed, query, page, size, sort)
                .stream()
                .map(TodoResponse::new)
                .collect(Collectors.toList());
    }

    // ... その他のメソッド ...
}
```

#### 変更理由

1. **アノテーション**:
   - `@Service` (Spring) → `@ApplicationScoped` (CDI)
   - Spring独自の`@Service`からJakarta EE標準のCDIスコープへ

2. **依存性注入**:
   - Spring: コンストラクタインジェクション（推奨）
     ```java
     private final TodoRepository todoRepository;
     public TodoService(TodoRepository todoRepository) {
         this.todoRepository = todoRepository;
     }
     ```
   - Quarkus: フィールドインジェクション（`@Inject`）
     ```java
     @Inject
     TodoRepository todoRepository;
     ```
   - **理由**: どちらも動作するが、Quarkusではフィールドインジェクションが一般的（より簡潔）

3. **トランザクション**:
   - `org.springframework.transaction.annotation.Transactional` → `jakarta.transaction.Transactional`
   - Spring独自から Jakarta EE標準へ
   - `@Transactional(readOnly = true)`はQuarkusでは通常省略（読み取り専用は明示不要）

4. **例外クラス**:
   - `jakarta.persistence.EntityNotFoundException` (Spring) → `jakarta.ws.rs.NotFoundException` (Quarkus)
   - **理由**: QuarkusはJAX-RSベースのため、JAX-RS標準例外を使用
   - **影響**: JAX-RS例外は自動的にHTTPステータスコードにマッピング（`NotFoundException` → 404）

5. **Spring Data JPA固有機能の削除**:
   - `Specification<Todo>`: Springの動的クエリビルダー → リポジトリ層でCriteria APIに実装済み
   - `Pageable`: Springのページネーション → リポジトリ層で`setFirstResult/setMaxResults`に実装済み
   - サービス層はシンプルになり、リポジトリ層に委譲

#### アノテーションマッピング
| Spring | Quarkus (CDI) | スコープ |
|--------|---------------|----------|
| `@Service` | `@ApplicationScoped` | アプリケーション全体で1インスタンス（シングルトン相当） |
| `@Component` | `@ApplicationScoped` | 同上 |
| `@Repository` | `@ApplicationScoped` | 同上 |
| `@Controller` / `@RestController` | JAX-RS (`@Path`) | リクエストごとに異なるインスタンス |
| `@Scope("prototype")` | `@Dependent` | 使用されるたびに新しいインスタンス |
| `@RequestScope` | `@RequestScoped` | HTTPリクエストごとに1インスタンス |

#### トランザクションマッピング
| Spring | Quarkus |
|--------|---------|
| `@Transactional` | `@Transactional` (Jakarta) |
| `@Transactional(readOnly = true)` | （通常省略、またはメソッド名で判断） |
| `@Transactional(propagation = Propagation.REQUIRES_NEW)` | `@Transactional(Transactional.TxType.REQUIRES_NEW)` |
| `@Transactional(isolation = Isolation.READ_COMMITTED)` | （Quarkusでは未サポート、DBレベルで設定） |

#### MTA検出パターン
```java
// 検出: Springサービスクラス
@Service
public class *Service {
    // コンストラクタインジェクション
    public *Service(* dependency) {
        this.dependency = dependency;
    }
}

// 提案: Quarkusサービスクラス
@ApplicationScoped
public class *Service {
    // フィールドインジェクション
    @Inject
    * dependency;
}

// 検出: Spring例外
throw new EntityNotFoundException(...)

// 提案: JAX-RS例外
throw new NotFoundException(...)

// 検出: Spring Data JPA Specification
Specification<*> spec = ...
repository.findAll(spec, pageable)

// 提案: リポジトリメソッドに委譲
repository.findAll(params...)
```

---

## 7. コントローラ層

### 7.1 TodoController

#### Spring Boot版
```java
package com.demo.controller;

import com.demo.dto.*;
import com.demo.service.TodoService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/todos")
@Tag(name = "Todo", description = "Todo CRUD operations")
public class TodoController {

    private final TodoService todoService;

    public TodoController(TodoService todoService) {
        this.todoService = todoService;
    }

    @PostMapping
    @Operation(summary = "Create a new todo")
    public ResponseEntity<TodoResponse> create(@Valid @RequestBody CreateTodoRequest request) {
        TodoResponse response = todoService.create(request);
        return ResponseEntity.status(HttpStatus.CREATED).body(response);
    }

    @GetMapping
    @Operation(summary = "Get all todos")
    public ResponseEntity<List<TodoResponse>> getAll(
            @RequestParam(required = false) Boolean completed,
            @RequestParam(required = false) String q,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size,
            @RequestParam(defaultValue = "updatedAt,desc") String sort) {
        List<TodoResponse> todos = todoService.findAll(completed, q, page, size, sort);
        return ResponseEntity.ok(todos);
    }

    @GetMapping("/{id}")
    @Operation(summary = "Get a todo by ID")
    public ResponseEntity<TodoResponse> getById(@PathVariable UUID id) {
        TodoResponse response = todoService.findById(id);
        return ResponseEntity.ok(response);
    }

    @PutMapping("/{id}")
    @Operation(summary = "Update a todo")
    public ResponseEntity<TodoResponse> update(@PathVariable UUID id, @Valid @RequestBody UpdateTodoRequest request) {
        TodoResponse response = todoService.update(id, request);
        return ResponseEntity.ok(response);
    }

    @PatchMapping("/{id}")
    @Operation(summary = "Partially update a todo")
    public ResponseEntity<TodoResponse> patch(@PathVariable UUID id, @Valid @RequestBody PatchTodoRequest request) {
        TodoResponse response = todoService.patch(id, request);
        return ResponseEntity.ok(response);
    }

    @DeleteMapping("/{id}")
    @Operation(summary = "Delete a todo")
    public ResponseEntity<Void> delete(@PathVariable UUID id) {
        todoService.delete(id);
        return ResponseEntity.noContent().build();
    }
}
```

#### Quarkus版
```java
package com.demo.controller;

import com.demo.dto.*;
import com.demo.service.TodoService;
import jakarta.inject.Inject;
import jakarta.validation.Valid;
import jakarta.ws.rs.*;
import jakarta.ws.rs.core.MediaType;
import jakarta.ws.rs.core.Response;
import org.eclipse.microprofile.openapi.annotations.Operation;
import org.eclipse.microprofile.openapi.annotations.tags.Tag;

import java.util.List;
import java.util.UUID;

@Path("/api/todos")
@Produces(MediaType.APPLICATION_JSON)
@Consumes(MediaType.APPLICATION_JSON)
@Tag(name = "Todo", description = "Todo CRUD operations")
public class TodoController {

    @Inject
    TodoService todoService;

    @POST
    @Operation(summary = "Create a new todo")
    public Response create(@Valid CreateTodoRequest request) {
        TodoResponse response = todoService.create(request);
        return Response.status(Response.Status.CREATED).entity(response).build();
    }

    @GET
    @Operation(summary = "Get all todos")
    public List<TodoResponse> getAll(
            @QueryParam("completed") Boolean completed,
            @QueryParam("q") String query,
            @QueryParam("page") @DefaultValue("0") int page,
            @QueryParam("size") @DefaultValue("20") int size,
            @QueryParam("sort") @DefaultValue("updatedAt,desc") String sort) {
        return todoService.findAll(completed, query, page, size, sort);
    }

    @GET
    @Path("/{id}")
    @Operation(summary = "Get a todo by ID")
    public TodoResponse getById(@PathParam("id") UUID id) {
        return todoService.findById(id);
    }

    @PUT
    @Path("/{id}")
    @Operation(summary = "Update a todo")
    public TodoResponse update(@PathParam("id") UUID id, @Valid UpdateTodoRequest request) {
        return todoService.update(id, request);
    }

    @PATCH
    @Path("/{id}")
    @Operation(summary = "Partially update a todo")
    public TodoResponse patch(@PathParam("id") UUID id, @Valid PatchTodoRequest request) {
        return todoService.patch(id, request);
    }

    @DELETE
    @Path("/{id}")
    @Operation(summary = "Delete a todo")
    public Response delete(@PathParam("id") UUID id) {
        todoService.delete(id);
        return Response.noContent().build();
    }
}
```

#### 変更理由

**Spring MVC → JAX-RS (RESTEasy Reactive)**

1. **クラスレベルアノテーション**:
   - `@RestController` → `@Path`
   - `@RequestMapping("/path")` → `@Path("/path")`
   - Spring MVC独自 → Jakarta EE標準JAX-RS

2. **メディアタイプ宣言**:
   - Spring: 自動的にJSON（Jackson）
   - JAX-RS: クラスレベルで明示的に宣言
     ```java
     @Produces(MediaType.APPLICATION_JSON)
     @Consumes(MediaType.APPLICATION_JSON)
     ```

3. **HTTPメソッドアノテーション**:
   - `@GetMapping` → `@GET`
   - `@PostMapping` → `@POST`
   - `@PutMapping` → `@PUT`
   - `@PatchMapping` → `@PATCH`
   - `@DeleteMapping` → `@DELETE`

4. **パスパラメータ**:
   - `@PathVariable` → `@PathParam`

5. **クエリパラメータ**:
   - `@RequestParam` → `@QueryParam`
   - `@RequestParam(required = false)` → `@QueryParam` (デフォルトでOptional)
   - `@RequestParam(defaultValue = "...")` → `@DefaultValue("...")`

6. **リクエストボディ**:
   - `@RequestBody` → アノテーション不要（JAX-RSが自動認識）
   - `@Valid`はそのまま使用可能

7. **レスポンス**:
   - `ResponseEntity<T>` → `Response` または直接型を返す
   - Spring:
     ```java
     return ResponseEntity.ok(data);
     return ResponseEntity.status(HttpStatus.CREATED).body(data);
     ```
   - Quarkus:
     ```java
     return data;  // 200 OK
     return Response.status(Response.Status.CREATED).entity(data).build();
     ```

8. **OpenAPI アノテーション**:
   - `io.swagger.v3.oas.annotations.*` (Springdoc) → `org.eclipse.microprofile.openapi.annotations.*` (MicroProfile)
   - パッケージは異なるが、ほとんどのアノテーション名は同じ

#### アノテーションマッピング（詳細）
| Spring MVC | JAX-RS | 説明 |
|------------|--------|------|
| `@RestController` | `@Path` | RESTエンドポイント定義 |
| `@RequestMapping(value="/path", method=RequestMethod.GET)` | `@GET @Path("/path")` | GETエンドポイント |
| `@GetMapping("/path")` | `@GET @Path("/path")` | 同上（短縮形） |
| `@PostMapping` | `@POST` | POSTエンドポイント |
| `@PutMapping` | `@PUT` | PUTエンドポイント |
| `@PatchMapping` | `@PATCH` | PATCHエンドポイント |
| `@DeleteMapping` | `@DELETE` | DELETEエンドポイント |
| `@PathVariable("id")` | `@PathParam("id")` | パスパラメータ |
| `@RequestParam("q")` | `@QueryParam("q")` | クエリパラメータ |
| `@RequestParam(required=false)` | `@QueryParam` | Optional（デフォルト） |
| `@RequestParam(defaultValue="10")` | `@QueryParam @DefaultValue("10")` | デフォルト値 |
| `@RequestBody` | （不要） | リクエストボディ |
| `@Valid` | `@Valid` | Validationは同じ |
| `ResponseEntity<T>` | `Response` または `T` | HTTPレスポンス |
| `@RequestHeader` | `@HeaderParam` | HTTPヘッダー |
| `@CookieValue` | `@CookieParam` | Cookie |

#### レスポンス構築パターン
| Spring MVC | JAX-RS (Quarkus) | HTTPステータス |
|------------|------------------|----------------|
| `ResponseEntity.ok(data)` | `return data;` または `Response.ok(data).build()` | 200 OK |
| `ResponseEntity.status(HttpStatus.CREATED).body(data)` | `Response.status(Response.Status.CREATED).entity(data).build()` | 201 Created |
| `ResponseEntity.noContent().build()` | `Response.noContent().build()` | 204 No Content |
| `ResponseEntity.notFound().build()` | `throw new NotFoundException()` | 404 Not Found |

#### MTA検出パターン
```java
// 検出: Spring MVCコントローラ
@RestController
@RequestMapping("/path")
public class *Controller {

    @GetMapping
    public ResponseEntity<*> method(@RequestParam String param) {
        return ResponseEntity.ok(data);
    }

    @PostMapping
    public ResponseEntity<*> create(@Valid @RequestBody * request) {
        return ResponseEntity.status(HttpStatus.CREATED).body(data);
    }

    @GetMapping("/{id}")
    public ResponseEntity<*> getById(@PathVariable * id) {
        return ResponseEntity.ok(data);
    }
}

// 提案: JAX-RSコントローラ
@Path("/path")
@Produces(MediaType.APPLICATION_JSON)
@Consumes(MediaType.APPLICATION_JSON)
public class *Controller {

    @GET
    public * method(@QueryParam("param") String param) {
        return data;
    }

    @POST
    public Response create(@Valid * request) {
        return Response.status(Response.Status.CREATED).entity(data).build();
    }

    @GET
    @Path("/{id}")
    public * getById(@PathParam("id") * id) {
        return data;
    }
}
```

#### 依存性注入
```java
// Spring: コンストラクタインジェクション
private final *Service service;
public *Controller(*Service service) {
    this.service = service;
}

// Quarkus: フィールドインジェクション
@Inject
*Service service;
```

---

## 8. DTO

### 8.1 CreateTodoRequest / UpdateTodoRequest / PatchTodoRequest / TodoResponse

#### Spring Boot版とQuarkus版
**完全に同じコード（変更なし）**

```java
package com.demo.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import java.time.LocalDate;

public class CreateTodoRequest {

    @NotBlank(message = "Title is required")
    @Size(max = 120, message = "Title must not exceed 120 characters")
    private String title;

    @Size(max = 1000, message = "Description must not exceed 1000 characters")
    private String description;

    private Boolean completed = false;

    private LocalDate dueDate;

    // Getters and Setters...
}
```

#### 変更理由
**変更なし** - Jakarta Bean Validation標準アノテーションを使用しているため、SpringとQuarkus間で互換性あり

#### 重要ポイント
- `jakarta.validation.constraints.*`パッケージ（Bean Validation 3.0+、Jakarta EE）
- `@NotBlank`, `@NotNull`, `@Size`, `@Min`, `@Max`, `@Email`, `@Pattern`などは全て使用可能
- Spring固有のValidationアノテーション（`@Validated`など）を使用していないため、変更不要

#### MTA検出パターン
```java
// DTOクラスは基本的に変更不要
// ただし、Spring固有のValidationを使用している場合は注意

// Spring固有のValidation
@Validated  // → Quarkusでは不要（@Validのみで十分）

// Spring固有のJSON設定
@JsonNaming(PropertyNamingStrategy.SnakeCaseStrategy.class)  // → Quarkusでも動作するが、Jacksonの設定で統一推奨
```

---

## 9. ヘルスチェック

### 9.1 ReadinessService

#### Spring Boot版
```java
package com.demo.health;

import jakarta.persistence.EntityManager;
import jakarta.persistence.PersistenceContext;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Service;

@Service
public class ReadinessService {

    private static final Logger LOG = LoggerFactory.getLogger(ReadinessService.class);

    @PersistenceContext
    private EntityManager em;

    private volatile boolean ready = false;
    private long startTime;
    private long readyTime;

    public ReadinessService() {
        this.startTime = System.currentTimeMillis();
    }

    @EventListener(ApplicationReadyEvent.class)
    public void onApplicationReady() {
        LOG.info("Application ready event received");

        try {
            em.createNativeQuery("SELECT 1").getSingleResult();
            ready = true;
            readyTime = System.currentTimeMillis();
            long duration = readyTime - startTime;
            LOG.info("APP_READY_MS={}", duration);
        } catch (Exception e) {
            LOG.error("Failed to connect to database", e);
            ready = false;
        }
    }

    public boolean isReady() {
        return ready;
    }

    public long getStartupTimeMs() {
        return ready ? (readyTime - startTime) : -1;
    }
}
```

#### Quarkus版
```java
package com.demo.health;

import io.quarkus.runtime.StartupEvent;
import jakarta.enterprise.context.ApplicationScoped;
import jakarta.enterprise.event.Observes;
import jakarta.inject.Inject;
import jakarta.persistence.EntityManager;
import org.jboss.logging.Logger;

@ApplicationScoped
public class ReadinessService {

    private static final Logger LOG = Logger.getLogger(ReadinessService.class);

    @Inject
    EntityManager em;

    private volatile boolean ready = false;
    private long startTime;
    private long readyTime;

    void onStart(@Observes StartupEvent ev) {
        startTime = System.currentTimeMillis();
        LOG.info("Application starting...");

        try {
            em.createNativeQuery("SELECT 1").getSingleResult();
            ready = true;
            readyTime = System.currentTimeMillis();
            long duration = readyTime - startTime;
            LOG.infof("APP_READY_MS=%d", duration);
        } catch (Exception e) {
            LOG.error("Failed to connect to database", e);
            ready = false;
        }
    }

    public boolean isReady() {
        return ready;
    }

    public long getStartupTimeMs() {
        return ready ? (readyTime - startTime) : -1;
    }
}
```

#### 変更理由

1. **アノテーション**:
   - `@Service` → `@ApplicationScoped`

2. **イベントリスニング**:
   - Spring: `@EventListener(ApplicationReadyEvent.class)`
   - Quarkus: CDI Observerパターン `void onStart(@Observes StartupEvent ev)`
   - **理由**: Jakarta EE標準のCDIイベント機構を使用

3. **ロガー**:
   - Spring: `org.slf4j.Logger` + `LoggerFactory.getLogger()`
   - Quarkus: `org.jboss.logging.Logger` + `Logger.getLogger()`
   - **理由**: QuarkusはJBoss Loggingをデフォルト使用（SLF4Jも利用可能だが、JBoss Loggingが推奨）
   - ログ出力メソッド:
     - Spring: `LOG.info("Message={}", value)`
     - Quarkus: `LOG.infof("Message=%d", value)` (C言語スタイルのフォーマット)

4. **依存性注入**:
   - Spring: `@PersistenceContext` (フィールドインジェクション)
   - Quarkus: `@Inject` (フィールドインジェクション)
   - **理由**: QuarkusではCDIの`@Inject`を統一的に使用（`@PersistenceContext`も動作するが、`@Inject`推奨）

### 9.2 HealthController

#### Spring Boot版
```java
package com.demo.health;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.Map;

@RestController
@RequestMapping("/health")
public class HealthController {

    private final ReadinessService readinessService;

    public HealthController(ReadinessService readinessService) {
        this.readinessService = readinessService;
    }

    @GetMapping("/live")
    public ResponseEntity<Map<String, Object>> liveness() {
        return ResponseEntity.ok(Map.of("status", "UP"));
    }

    @GetMapping("/ready")
    public ResponseEntity<Map<String, Object>> readiness() {
        if (readinessService.isReady()) {
            return ResponseEntity.ok(Map.of(
                    "status", "UP",
                    "startupTimeMs", readinessService.getStartupTimeMs()
            ));
        } else {
            return ResponseEntity.status(HttpStatus.SERVICE_UNAVAILABLE)
                    .body(Map.of("status", "DOWN"));
        }
    }
}
```

#### Quarkus版
```java
package com.demo.health;

import jakarta.inject.Inject;
import jakarta.ws.rs.GET;
import jakarta.ws.rs.Path;
import jakarta.ws.rs.Produces;
import jakarta.ws.rs.core.MediaType;
import jakarta.ws.rs.core.Response;

import java.util.Map;

@Path("/health")
@Produces(MediaType.APPLICATION_JSON)
public class HealthController {

    @Inject
    ReadinessService readinessService;

    @GET
    @Path("/live")
    public Response liveness() {
        return Response.ok(Map.of("status", "UP")).build();
    }

    @GET
    @Path("/ready")
    public Response readiness() {
        if (readinessService.isReady()) {
            return Response.ok(Map.of(
                    "status", "UP",
                    "startupTimeMs", readinessService.getStartupTimeMs()
            )).build();
        } else {
            return Response.status(Response.Status.SERVICE_UNAVAILABLE)
                    .entity(Map.of("status", "DOWN"))
                    .build();
        }
    }
}
```

#### 変更理由
コントローラの変更理由は[7. コントローラ層](#7-コントローラ層)と同じです。

#### 補足: MicroProfile Health
Quarkusでは、`quarkus-smallrye-health`を使用することで、標準的なヘルスチェックエンドポイントが自動的に生成されます:

- `/q/health` - 全体のヘルスチェック
- `/q/health/live` - Liveness Probe（Kubernetes）
- `/q/health/ready` - Readiness Probe（Kubernetes）

カスタムヘルスチェックを実装する場合:

```java
import org.eclipse.microprofile.health.HealthCheck;
import org.eclipse.microprofile.health.HealthCheckResponse;
import org.eclipse.microprofile.health.Readiness;

@Readiness
@ApplicationScoped
public class DatabaseHealthCheck implements HealthCheck {

    @Inject
    EntityManager em;

    @Override
    public HealthCheckResponse call() {
        try {
            em.createNativeQuery("SELECT 1").getSingleResult();
            return HealthCheckResponse.up("Database");
        } catch (Exception e) {
            return HealthCheckResponse.down("Database");
        }
    }
}
```

このサンプルでは、カスタムヘルスチェックコントローラを実装していますが、本番環境ではMicroProfile Healthの使用が推奨されます。

#### MTA検出パターン
```java
// 検出: Springイベントリスナー
@EventListener(ApplicationReadyEvent.class)
public void onApplicationReady() {
    // ...
}

// 提案: CDI Observer
void onStart(@Observes StartupEvent ev) {
    // ...
}

// 検出: SLF4J Logger
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
private static final Logger LOG = LoggerFactory.getLogger(*class*.class);

// 提案: JBoss Logging
import org.jboss.logging.Logger;
private static final Logger LOG = Logger.getLogger(*class*.class);

// ログ出力
LOG.info("Message={}", value);  // Spring/SLF4J
LOG.infof("Message=%s", value); // Quarkus/JBoss Logging
```

---

## 10. マイグレーション概要

### 10.1 変更サマリー

| レイヤー | Spring Boot | Quarkus | 変更レベル |
|---------|-------------|---------|-----------|
| **pom.xml** | `spring-boot-starter-*` | `quarkus-*` | 大 |
| **application.properties** | `spring.*`, `server.*`, `management.*` | `quarkus.*` | 中 |
| **メインクラス** | `@SpringBootApplication` | 不要 | 小（削除） |
| **エンティティ** | JPA標準 | JPA標準 | なし |
| **リポジトリ** | `JpaRepository` (interface) | `EntityManager` (class) | 大 |
| **サービス** | `@Service`, Spring `@Transactional` | `@ApplicationScoped`, Jakarta `@Transactional` | 中 |
| **コントローラ** | `@RestController`, Spring MVC | `@Path`, JAX-RS | 大 |
| **DTO** | Bean Validation | Bean Validation | なし |
| **ヘルスチェック** | Spring Event, SLF4J | CDI Observer, JBoss Logging | 中 |

### 10.2 アノテーション変換マトリクス

#### クラスレベル
| Spring | Quarkus | 用途 |
|--------|---------|------|
| `@SpringBootApplication` | （削除） | メインクラス |
| `@Configuration` | `@ApplicationScoped` + `@Produces` | Bean定義 |
| `@Service` | `@ApplicationScoped` | サービス層 |
| `@Repository` | `@ApplicationScoped` | リポジトリ層 |
| `@Component` | `@ApplicationScoped` | 汎用Bean |
| `@RestController` | `@Path` + `@Produces` + `@Consumes` | RESTエンドポイント |
| `@RequestMapping("/path")` | `@Path("/path")` | ベースパス |

#### メソッドレベル
| Spring | Quarkus | 用途 |
|--------|---------|------|
| `@GetMapping` | `@GET` | GETエンドポイント |
| `@PostMapping` | `@POST` | POSTエンドポイント |
| `@PutMapping` | `@PUT` | PUTエンドポイント |
| `@PatchMapping` | `@PATCH` | PATCHエンドポイント |
| `@DeleteMapping` | `@DELETE` | DELETEエンドポイント |
| `@Transactional` (Spring) | `@Transactional` (Jakarta) | トランザクション |
| `@EventListener(ApplicationReadyEvent.class)` | `void method(@Observes StartupEvent ev)` | 起動イベント |
| `@Bean` | `@Produces` | Bean生成メソッド |

#### パラメータレベル
| Spring | Quarkus | 用途 |
|--------|---------|------|
| `@PathVariable` | `@PathParam` | パスパラメータ |
| `@RequestParam` | `@QueryParam` | クエリパラメータ |
| `@RequestBody` | （不要） | リクエストボディ |
| `@RequestHeader` | `@HeaderParam` | HTTPヘッダー |
| `@CookieValue` | `@CookieParam` | Cookie |
| `@Valid` | `@Valid` | Validation（同じ） |

#### フィールドレベル
| Spring | Quarkus | 用途 |
|--------|---------|------|
| `@Autowired` | `@Inject` | 依存性注入 |
| `@Value("${property}")` | `@ConfigProperty(name="property")` | プロパティ注入 |
| `@PersistenceContext` | `@Inject` | EntityManager注入 |

### 10.3 パッケージ変換

| Spring | Quarkus | 説明 |
|--------|---------|------|
| `org.springframework.stereotype.*` | `jakarta.enterprise.context.*` | Bean定義 |
| `org.springframework.web.bind.annotation.*` | `jakarta.ws.rs.*` | REST API |
| `org.springframework.http.*` | `jakarta.ws.rs.core.*` | HTTPレスポンス |
| `org.springframework.transaction.annotation.Transactional` | `jakarta.transaction.Transactional` | トランザクション |
| `org.springframework.data.jpa.repository.JpaRepository` | `jakarta.persistence.EntityManager` | データアクセス |
| `org.springframework.boot.context.event.ApplicationReadyEvent` | `io.quarkus.runtime.StartupEvent` | 起動イベント |
| `org.slf4j.Logger` | `org.jboss.logging.Logger` | ロギング |
| `io.swagger.v3.oas.annotations.*` | `org.eclipse.microprofile.openapi.annotations.*` | OpenAPI |

### 10.4 主な技術スタック比較

| 機能 | Spring Boot | Quarkus | 標準仕様 |
|------|-------------|---------|----------|
| **依存性注入** | Spring DI | CDI (Arc) | Jakarta CDI |
| **REST API** | Spring MVC | JAX-RS (RESTEasy Reactive) | Jakarta RESTful Web Services |
| **データアクセス** | Spring Data JPA | Hibernate ORM + JPA | Jakarta Persistence |
| **トランザクション** | Spring Transaction | JTA | Jakarta Transactions |
| **Validation** | Hibernate Validator | Hibernate Validator | Jakarta Bean Validation |
| **ヘルスチェック** | Spring Boot Actuator | MicroProfile Health | MicroProfile |
| **メトリクス** | Micrometer | Micrometer | MicroProfile Metrics対応 |
| **OpenAPI** | Springdoc | SmallRye OpenAPI | MicroProfile OpenAPI |
| **ロギング** | SLF4J + Logback | JBoss Logging | - |

### 10.5 マイグレーション戦略

#### ステップ1: 依存関係の移行
1. `pom.xml`の`<parent>`を削除
2. Quarkus BOMを`<dependencyManagement>`に追加
3. `spring-boot-starter-*`を`quarkus-*`に置き換え
4. `quarkus-maven-plugin`を追加

#### ステップ2: 設定ファイルの移行
1. `application.properties`のプレフィックスを`quarkus.*`に変更
2. Spring固有の設定を削除または変換

#### ステップ3: コードの移行（推奨順序）
1. **DTO/Entity**: 変更不要（確認のみ）
2. **コントローラ**: Spring MVC → JAX-RS
3. **サービス**: `@Service` → `@ApplicationScoped`、例外クラス変更
4. **リポジトリ**: `JpaRepository` → `EntityManager`ベース実装
5. **ヘルスチェック**: イベントリスナー → CDI Observer
6. **メインクラス**: 削除

#### ステップ4: テストとビルド
1. `./mvnw quarkus:dev` で開発モード起動
2. エンドポイントのテスト
3. `./mvnw package` でJARビルド
4. `./mvnw package -Dnative` でネイティブイメージビルド（オプション）

### 10.6 MTAカスタムルール作成のポイント

#### 検出すべきパターン
1. **pom.xml**:
   - `<parent>` に `spring-boot-starter-parent`
   - `<dependency>` に `spring-boot-starter-*`
   - `<plugin>` に `spring-boot-maven-plugin`

2. **Javaクラス**:
   - `@SpringBootApplication`
   - `@RestController`, `@Controller`
   - `@Service`, `@Repository`, `@Component`
   - `@Autowired`
   - `extends JpaRepository`, `extends CrudRepository`
   - `@GetMapping`, `@PostMapping`など
   - `@PathVariable`, `@RequestParam`, `@RequestBody`
   - `org.springframework.*` import文

3. **application.properties**:
   - `spring.*`, `server.*`, `management.*` プレフィックス

#### 提案すべき変更
1. **pom.xml**: 上記マッピングテーブルに基づく依存関係変更
2. **アノテーション**: 上記変換マトリクスに基づく置き換え
3. **リポジトリ**: Spring Data JPAからEntityManagerへの実装例を提示
4. **設定**: プロパティマッピングテーブルに基づく変換

#### ルールの優先順位
1. **高**: アーキテクチャ変更（リポジトリ層、コントローラ層）
2. **中**: 設定変更（pom.xml、application.properties）
3. **低**: 細かいアノテーション変更（`@Autowired` → `@Inject`など）

---

## 11. 参考リソース

### 公式ドキュメント
- [Quarkus Migration Guide](https://quarkus.io/guides/migration-guide)
- [Red Hat Migration Toolkit for Applications](https://developers.redhat.com/products/mta/overview)
- [Spring to Quarkus Guide](https://quarkus.io/blog/tag/migration/)

### 主要な違い
- **起動時間**: Quarkusは圧倒的に速い（特にネイティブビルド）
- **メモリ使用量**: Quarkusの方が少ない
- **標準準拠**: Quarkusは Jakarta EE / MicroProfile準拠
- **開発体験**: どちらもホットリロード対応、Quarkusは`quarkus:dev`が強力

### このドキュメントの使い方
1. **MTAカスタムルール作成**: 上記のパターンマッチングとマッピングテーブルを使用
2. **手動マイグレーション**: 各セクションの比較を参照しながらコード変更
3. **学習**: Spring BootとQuarkusの設計思想の違いを理解

---

**作成日**: 2026-03-27
**対象バージョン**: Spring Boot 3.3.0, Quarkus 3.17.0
