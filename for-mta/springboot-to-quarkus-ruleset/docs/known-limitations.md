# 既知の制約事項

このドキュメントでは、Spring Boot → Quarkus 移行ルールセットの**既知の制約事項**と**注意点**をまとめています。

---

## 1. ルールセットの目的と範囲

### 1.1 このルールセットができること

- Spring Boot 特有の実装・設定・依存関係を**検出**する
- Quarkus への移行時に見直すべき箇所を**報告**する
- 具体的な移行ヒント・置き換え例を**提供**する

### 1.2 このルールセットができないこと

- **自動修正（Auto-fix）は行わない**
  - MTA はコード解析と報告が主目的であり、自動的なコード変換は行いません
  - 報告された incident を基に、手動でコードを修正する必要があります

- **完全な移行保証はできない**
  - アプリケーション固有のロジックやカスタム実装は、個別に判断・対応が必要です
  - ルールセットは一般的なパターンを検出しますが、全てのケースを網羅しているわけではありません

- **実行時の動作保証はしない**
  - 静的解析のため、実行時エラーやパフォーマンス問題は検出できません
  - 移行後は必ず統合テストを実施してください

---

## 2. Spring Data JPA 関連の制約

### 2.1 JpaRepository / CrudRepository

**制約事項**:

- Spring Data JPA の `JpaRepository`, `CrudRepository` などのインターフェースベースのリポジトリは、Quarkus には標準では存在しません
- **一律の自動変換はできません**

**対応方法**:

1. **EntityManager ベースの実装に書き換え**（推奨）
   - インターフェースからクラスへ変更
   - `save()`, `findById()`, `findAll()`, `delete()` メソッドを手動実装

2. **Quarkus Panache を使用**（オプション）
   - Spring Data JPA ライクな API
   - ただし、完全互換ではない

### 2.2 派生クエリメソッド

**制約事項**:

- `findByTitle`, `findByCompletedTrue` などの**派生クエリメソッド**は、Quarkus では自動生成されません

**対応方法**:

- JPQL または Criteria API で明示的にクエリを実装する必要があります

例:
```java
// Spring Data JPA
List<Todo> findByCompleted(Boolean completed);

// Quarkus
public List<Todo> findByCompleted(Boolean completed) {
    return em.createQuery("SELECT t FROM Todo t WHERE t.completed = :completed", Todo.class)
             .setParameter("completed", completed)
             .getResultList();
}
```

### 2.3 Specification / Pageable / Sort

**制約事項**:

- Spring Data JPA の高レベル抽象化（`Specification`, `Pageable`, `Sort`）は、Quarkus には存在しません
- **一律の置き換えパターンはありません**

**対応方法**:

- JPA Criteria API を使用した動的クエリの実装
- `setFirstResult()` / `setMaxResults()` によるページネーション
- `CriteriaQuery.orderBy()` によるソート

---

## 3. ResponseEntity と例外処理

### 3.1 ResponseEntity

**制約事項**:

- Spring MVC の `ResponseEntity<T>` は、Quarkus（JAX-RS）では `Response` または直接型を返すことができます
- **API 設計次第で、最適な方法が異なります**

**対応方法**:

1. **200 OK で問題ない場合**: 直接型を返す
2. **ステータスコードを制御したい場合**: `Response` を使用

### 3.2 例外処理

**制約事項**:

- Spring の `@ControllerAdvice` / `@ExceptionHandler` は、Quarkus では JAX-RS の `ExceptionMapper` に相当します
- **このルールセットでは `ExceptionMapper` への移行ルールは未実装**

**対応方法**:

- JAX-RS 標準例外（`NotFoundException`, `BadRequestException` など）を使用
- カスタム例外マッピングが必要な場合は、`ExceptionMapper` を実装

---

## 4. 設定ファイル

### 4.1 プロパティ名の単純変換だけでは不十分

**制約事項**:

- プロパティ名を変更しても、依存関係が正しく設定されていないと動作しません
- 例: `spring.datasource.url` → `quarkus.datasource.jdbc.url` に変更しても、`quarkus-jdbc-postgresql` がないと動作しない

**対応方法**:

- 設定変更と依存関係の変更を**セットで確認**してください

### 4.2 YAML 設定ファイル

**制約事項**:

- このルールセットは `application.properties` を前提としています
- `application.yml` / `application.yaml` にも対応していますが、YAML 特有の構造は考慮していません

**対応方法**:

- YAML ファイルも基本的に同じルールで検出されますが、構造が複雑な場合は手動確認が必要です

---

## 5. テスト関連

### 5.1 テストコードの移行

**制約事項**:

- このルールセットは**本番コードのみを対象**としています
- テストコード（`@SpringBootTest`, `MockMvc`, `@MockBean` など）の移行ルールは含まれていません

**対応方法**:

- テストコードは別途、Quarkus のテストフレームワーク（`@QuarkusTest`, `RestAssured` など）に手動で移行してください

---

## 6. その他の制約

### 6.1 Spring Boot の高度な機能

以下の Spring Boot 機能は、このルールセットでは**未対応**です:

- **Spring Batch**: バッチ処理の移行
- **Spring Security**: セキュリティ実装の移行
- **Spring Cloud**: マイクロサービス関連機能の移行
- **Spring Integration**: メッセージング統合の移行
- **WebSocket**: リアルタイム通信の移行

**対応方法**:

- これらの機能を使用している場合は、Quarkus の対応する extension を調査し、個別に移行計画を立ててください

### 6.2 カスタム実装・プロジェクト固有のコード

**制約事項**:

- プロジェクト固有のカスタム実装（独自 Validator, カスタム Converter, カスタムアノテーションなど）は検出できません

**対応方法**:

- カスタム実装は、Quarkus の仕組みに合わせて個別に見直してください

### 6.3 サードパーティライブラリ

**制約事項**:

- Spring 以外のサードパーティライブラリ（Apache Commons, Guava など）の互換性は、このルールセットではチェックしません

**対応方法**:

- Quarkus でも同じライブラリが使用可能かを個別に確認してください

---

## 7. 移行後に必要な作業

このルールセットで検出・報告された内容を修正しても、以下の作業が**別途必要**です:

### 7.1 統合テスト

- 移行後のアプリケーションが正しく動作するか、統合テストを実施してください
- 特に以下の観点でテストが重要です:
  - REST API のエンドポイント
  - データベースアクセス
  - トランザクション処理
  - ヘルスチェック・メトリクス

### 7.2 パフォーマンステスト

- Quarkus は起動時間・メモリ使用量で優れていますが、アプリケーション固有のパフォーマンス特性は異なる可能性があります
- 負荷テストを実施して、性能要件を満たしているか確認してください

### 7.3 ネイティブビルドの検証（オプション）

- Quarkus のネイティブビルド（GraalVM）を使用する場合は、別途検証が必要です
- リフレクション使用箇所やリソースファイルの読み込みなど、ネイティブビルド特有の制約があります

---

## 8. ルールセットの改善・フィードバック

### 8.1 検出漏れ・誤検知

このルールセットは、一般的なパターンを検出するように設計されていますが、**完璧ではありません**。

- **検出漏れ**: 一部のパターンは検出されない可能性があります
- **誤検知**: 無関係なコードが検出される可能性があります

### 8.2 フィードバック歓迎

- ルールの改善提案、追加ルールの提案は歓迎します
- プロジェクト固有のニーズに応じて、ルールをカスタマイズしてください

---

## まとめ

このルールセットは、**Spring Boot から Quarkus への移行を支援するツール**ですが、**完全自動化はできません**。

移行作業では、以下を念頭に置いてください:

1. ルールセットの報告内容を**参考資料として活用**する
2. アプリケーション固有のロジックは**個別に判断・対応**する
3. 移行後は**必ず統合テストを実施**する
4. 設計レベルの見直しが必要な箇所（`JpaRepository`, `Specification` など）は**時間を確保**する

計画的な移行作業を行うことで、Spring Boot から Quarkus への移行を成功させてください。
