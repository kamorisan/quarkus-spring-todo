# ローカル環境デモ実施手順

このガイドでは、ローカル環境でQuarkus vs Spring Bootの比較デモを実施する手順を説明します。

## 📋 前提条件

以下がインストール済みであることを確認してください：

- **OpenJDK 21**
- **Maven 3.8+**
- **Docker** (PostgreSQLとNative Imageビルド用)
- **curl, bc, jq** (ベンチマークとテスト用)

### 確認コマンド

```bash
java -version    # openjdk version "21.x.x"
mvn -version     # Apache Maven 3.8.x以上
docker --version # Docker version 20.x以上
bc --version     # bc コマンドが使える
jq --version     # jq コマンドが使える
```

## 🚀 デモ手順

### ステップ 1: PostgreSQLの起動

```bash
# PostgreSQLコンテナを起動
docker run -d \
  --name todo-postgres \
  -e POSTGRES_DB=tododb \
  -e POSTGRES_USER=todouser \
  -e POSTGRES_PASSWORD=todopass123 \
  -p 5432:5432 \
  postgres:15-alpine

# 起動確認
docker ps | grep todo-postgres

# ログ確認（データベースが起動完了するまで待つ）
docker logs todo-postgres
# "database system is ready to accept connections" が表示されればOK
```

### ステップ 2: アプリケーションのビルド

#### 2.1 JVMモードのビルド

```bash
# Quarkus Todoアプリ
cd quarkus-todo
mvn clean package -DskipTests
cd ..

# Spring Boot Todoアプリ
cd spring-todo
mvn clean package -DskipTests
cd ..
```

**所要時間**: 各1-2分

#### 2.2 Native Imageのビルド（オプション）

```bash
# Dockerを使用したNative Imageビルド
./build_native.sh

# または手動で
cd quarkus-todo
mvn clean package -Pnative -Dquarkus.native.container-build=true -DskipTests
cd ..
```

**所要時間**: 5-10分（初回は依存関係ダウンロードで更に時間がかかる）

**注意**: Native Imageビルドをスキップした場合、ベンチマークは2-Way比較（Quarkus JVM vs Spring Boot JVM）になります。

### ステップ 3: ビルド成果物の確認

```bash
# Quarkus Native Image
ls -lh quarkus-todo/target/*-runner
# 実行ファイルが存在することを確認

# Quarkus JVM
ls -lh quarkus-todo/target/quarkus-app/quarkus-run.jar

# Spring Boot JVM
ls -lh spring-todo/target/spring-todo-*.jar
```

### ステップ 4: ベンチマーク実行

#### 4.1 自動ベンチマーク（推奨）

```bash
# 3-Way自動ベンチマーク（Native, Quarkus JVM, Spring JVM）
./bench/run_benchmark.sh
```

**実行内容**:
1. Quarkus Native Image: 起動時間測定 → アイドル状態60秒測定 → 停止
2. Quarkus JVM: 起動時間測定 → アイドル状態60秒測定 → 停止
3. Spring Boot JVM: 起動時間測定 → アイドル状態60秒測定 → 停止
4. 結果サマリー表示

**所要時間**: 約5-6分

**出力例**:
```
=========================================
  Quarkus vs Spring Boot Benchmark Summary
  (3-Way Comparison)
=========================================

Quarkus Native Startup Time: 22ms
Quarkus JVM Startup Time: 1087ms
Spring Boot JVM Startup Time: 2737ms

-----------------------------------------
Memory Usage (Idle)
-----------------------------------------
Quarkus Native Max RSS: 67.00 MB
Quarkus JVM Max RSS: 234.54 MB
Spring Boot JVM Max RSS: 324.98 MB

-----------------------------------------
Summary Comparison:
-----------------------------------------
Startup Time:
  Quarkus Native: 22ms (1.0x baseline)
  Quarkus JVM:    1087ms (49.4x slower)
  Spring JVM:     2737ms (124.4x slower)

Memory Savings:
  Native saves 71.4% vs Quarkus JVM
  Native saves 79.4% vs Spring JVM
=========================================
```

#### 4.2 結果の再確認

```bash
# サマリーを再表示
./bench/summary.sh

# CSVファイルで詳細確認
cat results/quarkus-native_idle.csv
cat results/quarkus_idle.csv
cat results/spring_idle.csv
```

### ステップ 5: 個別アプリケーションの動作確認

ベンチマーク後、個別にアプリケーションを起動してAPIテストができます。

#### 5.1 Quarkus Native Image

```bash
# 起動
./bench/run_quarkus_native.sh

# 別ターミナルでAPIテスト
./bench/smoke_test.sh 8081

# 停止
kill $(cat bench/quarkus-native.pid)
```

#### 5.2 Quarkus JVM

```bash
# 起動
./bench/run_quarkus.sh

# 別ターミナルでAPIテスト
./bench/smoke_test.sh 8081

# 停止
kill $(cat bench/quarkus.pid)
```

#### 5.3 Spring Boot JVM

```bash
# 起動
./bench/run_spring.sh

# 別ターミナルでAPIテスト
./bench/smoke_test.sh 8082

# 停止
kill $(cat bench/spring.pid)
```

### ステップ 6: 詳細APIテスト

#### 6.1 スモークテスト（クイックテスト）

```bash
# Quarkusをテスト（ポート8081）
./bench/smoke_test.sh 8081

# Spring Bootをテスト（ポート8082）
./bench/smoke_test.sh 8082
```

**所要時間**: 約2秒
**テスト内容**: Health check、CRUD基本操作、バリデーション

#### 6.2 全CRUD操作テスト

```bash
# Quarkus詳細テスト
./bench/test_api.sh 8081

# Spring Boot詳細テスト
./bench/test_api.sh 8082
```

**所要時間**: 約5秒
**テスト内容**: 全CRUD操作、検索、バリデーション、エラーハンドリング

#### 6.3 手動curlテスト

```bash
# Health Check
curl http://localhost:8081/q/health/ready | jq .

# Todo作成
curl -X POST http://localhost:8081/api/todos \
  -H "Content-Type: application/json" \
  -d '{"title":"デモTodo","description":"ローカルデモ","completed":false}' | jq .

# 一覧取得
curl http://localhost:8081/api/todos | jq .

# Swagger UI（ブラウザで開く）
open http://localhost:8081/swagger-ui
```

### ステップ 7: メトリクス確認

#### Prometheus メトリクス

```bash
# Quarkus
curl http://localhost:8081/q/metrics

# Spring Boot
curl http://localhost:8082/actuator/prometheus
```

#### Health Endpoints

```bash
# Quarkus Liveness
curl http://localhost:8081/q/health/live | jq .

# Quarkus Readiness
curl http://localhost:8081/q/health/ready | jq .

# Spring Boot Liveness
curl http://localhost:8082/actuator/health/liveness | jq .

# Spring Boot Readiness
curl http://localhost:8082/actuator/health/readiness | jq .
```

### ステップ 8: データベース確認

```bash
# PostgreSQLに接続
docker exec -it todo-postgres psql -U todouser -d tododb

# SQL実行
SELECT * FROM todos;

# テーブル構造確認
\d todos

# 終了
\q
```

## 🧹 クリーンアップ

### アプリケーション停止

```bash
# 全プロセスを停止
pkill -f quarkus-todo
pkill -f spring-todo

# または個別に
kill $(cat bench/quarkus-native.pid) 2>/dev/null
kill $(cat bench/quarkus.pid) 2>/dev/null
kill $(cat bench/spring.pid) 2>/dev/null
```

### PostgreSQL停止・削除

```bash
# PostgreSQLコンテナ停止
docker stop todo-postgres

# コンテナ削除（データも削除）
docker rm todo-postgres

# ボリュームも削除（完全クリーンアップ）
docker volume prune
```

### ビルド成果物削除

```bash
# Mavenクリーン
cd quarkus-todo && mvn clean && cd ..
cd spring-todo && mvn clean && cd ..

# データディレクトリ削除
rm -rf data/

# ログ削除
rm -f logs/*.log

# PIDファイル削除
rm -f bench/*.pid

# 測定結果削除
rm -f results/*.csv
```

## 🎯 デモシナリオ例

### シナリオ 1: 起動時間比較デモ

```bash
# 1. PostgreSQL起動
docker start todo-postgres || docker run -d --name todo-postgres \
  -e POSTGRES_DB=tododb -e POSTGRES_USER=todouser \
  -e POSTGRES_PASSWORD=todopass123 -p 5432:5432 postgres:15-alpine

# 2. ベンチマーク実行
./bench/run_benchmark.sh

# 3. 結果を説明
# - Quarkus Native: 約20ms（超高速起動）
# - Quarkus JVM: 約1秒（通常のJVMアプリより高速）
# - Spring Boot: 約2-3秒（従来のJVMアプリ）
```

### シナリオ 2: メモリ使用量比較デモ

```bash
# 1. 各アプリを起動して、htopやActivity Monitorで確認

# Quarkus Native起動
./bench/run_quarkus_native.sh
# → メモリ使用量: 約60-70MB

# Quarkus JVM起動（別ポート）
./bench/run_quarkus.sh
# → メモリ使用量: 約230-250MB

# Spring Boot起動（別ポート）
./bench/run_spring.sh
# → メモリ使用量: 約320-350MB
```

### シナリオ 3: API互換性デモ

```bash
# 全てのアプリで同じAPIが動作することを実証

# 1. 3つ全て起動
./bench/run_quarkus_native.sh  # ポート8081
./bench/run_quarkus.sh         # ポート8081（nativeと排他）
./bench/run_spring.sh          # ポート8082

# 2. 同じAPIリクエストを送信
curl -X POST http://localhost:8081/api/todos \
  -H "Content-Type: application/json" \
  -d '{"title":"Test","completed":false}'

curl -X POST http://localhost:8082/api/todos \
  -H "Content-Type: application/json" \
  -d '{"title":"Test","completed":false}'

# 3. レスポンス形式が同じことを確認
```

## ❓ トラブルシューティング

### PostgreSQLに接続できない

```bash
# PostgreSQLが起動しているか確認
docker ps | grep todo-postgres

# ポートが使用されているか確認
lsof -i :5432

# ログ確認
docker logs todo-postgres

# 再起動
docker restart todo-postgres
```

### ポートが既に使用されている

```bash
# ポート8081を使用しているプロセス確認
lsof -i :8081

# プロセスを停止
kill -9 <PID>
```

### Native Imageビルドが失敗する

```bash
# Dockerが起動しているか確認
docker ps

# メモリ不足の場合、Dockerのメモリ設定を増やす
# Docker Desktop → Preferences → Resources → Memory: 8GB以上推奨

# 再試行
cd quarkus-todo
mvn clean package -Pnative -Dquarkus.native.container-build=true -DskipTests
```

### データが消えた

PostgreSQLコンテナを削除すると、データも削除されます。

```bash
# データを永続化したい場合、ボリュームをマウント
docker run -d \
  --name todo-postgres \
  -e POSTGRES_DB=tododb \
  -e POSTGRES_USER=todouser \
  -e POSTGRES_PASSWORD=todopass123 \
  -p 5432:5432 \
  -v postgres-data:/var/lib/postgresql/data \
  postgres:15-alpine
```

## 📊 ベンチマーク結果の見方

### startup_time.txt（起動時間）

```
Quarkus Native: 22ms
Quarkus JVM: 1087ms
Spring Boot: 2737ms
```

- **Native**: サーバーレス、K8s環境に最適
- **Quarkus JVM**: 開発効率と性能のバランス
- **Spring Boot**: 既存資産活用、エコシステム

### *_idle.csv（リソース使用量）

```csv
timestamp,rss_kb,cpu_percent
1234567890,68608,0.4
1234567891,68582,0.0
```

- **RSS (KB)**: 実メモリ使用量
- **CPU (%)**: CPU使用率

### summary.sh出力

- **Startup Time Comparison**: 起動時間の比較
- **Memory Savings**: メモリ削減率
- **倍率表示**: ベースライン（Native）に対する比率

## 📚 参考資料

- [詳細実行ガイド](demo_exe.md)
- [手動テストガイド](MANUAL_TEST_GUIDE.md)
- [Quarkus詳細](quarkus-todo/README.md)
- [Spring Boot詳細](spring-todo/README.md)
