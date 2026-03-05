# OpenShiftデモ実施手順

このガイドでは、OpenShift環境でQuarkus vs Spring Bootの比較デモを実施する手順を説明します。

## 📋 前提条件

### 必要なツール

- **OpenShift CLI (`oc`)** 4.x以上
- **Git**
- **curl, jq** (APIテスト用)

### 確認コマンド

```bash
oc version      # OpenShift CLI version 4.x
git --version   # git version 2.x
curl --version  # curl 7.x以上
jq --version    # jq 1.6以上
```

### OpenShiftクラスタアクセス

```bash
# OpenShiftにログイン（URLとトークンは環境に応じて変更）
oc login https://api.cluster-xxxx.sandbox.opentlc.com:6443 --token=sha256~xxxxx

# ログイン確認
oc whoami
oc cluster-info
```

## 🚀 デモ手順

### ステップ 1: Namespace（プロジェクト）の準備

```bash
# Namespace名を設定（デフォルト: demo-apps）
export OPENSHIFT_NAMESPACE=demo-apps

# Namespaceを作成または切り替え
oc new-project $OPENSHIFT_NAMESPACE || oc project $OPENSHIFT_NAMESPACE

# 確認
oc project
```

### ステップ 2: PostgreSQLのデプロイ

PostgreSQLは**最初に**デプロイする必要があります。

```bash
cd openshift/postgresql

# PostgreSQLをデプロイ
./deploy.sh

# デプロイ確認
oc get pods -l app=postgresql

# Podが起動するまで待機（最大5分）
oc wait --for=condition=ready pod -l app=postgresql --timeout=300s

# ログ確認
oc logs -l app=postgresql --tail=20

# Serviceの確認
oc get svc postgresql
```

**期待される出力**:
```
NAME         TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)    AGE
postgresql   ClusterIP   172.30.123.45   <none>        5432/TCP   1m
```

### ステップ 3: バックエンドアプリケーションのデプロイ

#### 3.1 Quarkus Native (Standard)

```bash
cd ../quarkus-native

# デプロイ
./deploy.sh

# ビルド進捗確認（5-10分かかる）
oc logs -f bc/quarkus-todo-native

# Pod起動確認
oc wait --for=condition=ready pod -l app=quarkus-todo-native --timeout=300s

# Route（外部URL）確認
oc get route quarkus-todo-native
```

#### 3.2 Quarkus JVM (Standard)

```bash
cd ../quarkus-jvm

# デプロイ
./deploy.sh

# ビルド進捗確認（2-3分）
oc logs -f bc/quarkus-todo-jvm

# Pod起動確認
oc wait --for=condition=ready pod -l app=quarkus-todo-jvm --timeout=300s

# Route確認
oc get route quarkus-todo-jvm
```

#### 3.3 Spring Boot JVM (Standard)

```bash
cd ../spring-jvm

# デプロイ
./deploy.sh

# ビルド進捗確認（2-3分）
oc logs -f bc/spring-todo-jvm

# Pod起動確認
oc wait --for=condition=ready pod -l app=spring-todo-jvm --timeout=300s

# Route確認
oc get route spring-todo-jvm
```

### ステップ 4: フロントエンドUI（todo-ui）のデプロイ

```bash
cd ../todo-ui

# Quarkus Nativeバックエンドに接続するUIをデプロイ
./deploy.sh quarkus-todo-native quarkus

# ビルド進捗確認（2-3分）
oc logs -f bc/todo-ui

# Pod起動確認
oc wait --for=condition=ready pod -l app=todo-ui --timeout=300s

# Route確認
oc get route todo-ui
```

**別のバックエンドに接続する場合**:

```bash
# Quarkus JVMバックエンド
./deploy.sh quarkus-todo-jvm quarkus

# Spring Bootバックエンド
./deploy.sh spring-todo-jvm spring
```

### ステップ 5: デプロイ状態の確認

#### 5.1 全体確認

```bash
# 全Pod確認
oc get pods

# 全Service確認
oc get svc

# 全Route確認
oc get routes

# 全DeploymentConfig/Deployment確認
oc get dc,deployment
```

**期待される出力**:
```
NAME                                   READY   STATUS    AGE
pod/postgresql-xxx                     1/1     Running   5m
pod/quarkus-todo-native-xxx            1/1     Running   3m
pod/quarkus-todo-jvm-xxx               1/1     Running   2m
pod/spring-todo-jvm-xxx                1/1     Running   2m
pod/todo-ui-xxx                        1/1     Running   1m

NAME                          HOST/PORT
route/quarkus-todo-native     quarkus-todo-native-demo-apps.apps.cluster...
route/quarkus-todo-jvm        quarkus-todo-jvm-demo-apps.apps.cluster...
route/spring-todo-jvm         spring-todo-jvm-demo-apps.apps.cluster...
route/todo-ui                 todo-ui-demo-apps.apps.cluster...
```

#### 5.2 詳細確認

```bash
# 特定Podの詳細
oc describe pod -l app=quarkus-todo-native

# ログ確認
oc logs -l app=quarkus-todo-native --tail=50

# リソース使用量
oc adm top pods

# Events確認
oc get events --sort-by='.lastTimestamp' | tail -20
```

### ステップ 6: 動作確認

#### 6.1 Health Check

```bash
# Route URLを取得
QUARKUS_NATIVE_URL=$(oc get route quarkus-todo-native -o jsonpath='{.spec.host}')
QUARKUS_JVM_URL=$(oc get route quarkus-todo-jvm -o jsonpath='{.spec.host}')
SPRING_URL=$(oc get route spring-todo-jvm -o jsonpath='{.spec.host}')
TODO_UI_URL=$(oc get route todo-ui -o jsonpath='{.spec.host}')

# Health Check（Quarkus Native）
curl -s https://$QUARKUS_NATIVE_URL/q/health/ready | jq .

# Health Check（Spring Boot）
curl -s https://$SPRING_URL/actuator/health/readiness | jq .

# レスポンス時間測定付きHealth Check
time curl -s https://$QUARKUS_NATIVE_URL/q/health/ready
```

#### 6.2 API動作確認

```bash
# Todo作成（Quarkus Native）
curl -X POST https://$QUARKUS_NATIVE_URL/api/todos \
  -H "Content-Type: application/json" \
  -d '{"title":"OpenShiftデモ","description":"Quarkus Native on OpenShift","completed":false}' | jq .

# 一覧取得
curl -s https://$QUARKUS_NATIVE_URL/api/todos | jq .

# Todo作成（Spring Boot）
curl -X POST https://$SPRING_URL/api/todos \
  -H "Content-Type: application/json" \
  -d '{"title":"Spring Bootデモ","description":"Spring Boot on OpenShift","completed":false}' | jq .

# 一覧取得（同じデータベースを共有）
curl -s https://$SPRING_URL/api/todos | jq .
```

#### 6.3 UIアクセス

```bash
# UIのURL表示
echo "Todo UI URL: https://$TODO_UI_URL"

# ブラウザで開く（macOS）
open "https://$TODO_UI_URL"
```

ブラウザでUIにアクセスし、以下を確認：
- バックエンドタイプ表示（QUARKUS / SPRING）
- バックエンドステータス（UP）
- Todo作成・更新・削除機能

### ステップ 7: 自動テストスクリプト実行

openshift配下の各ディレクトリに`curl-script.sh`があります。

#### 7.1 Quarkus Nativeテスト

```bash
cd openshift/quarkus-native

# SERVICE_URL変数を設定
export SERVICE_URL=https://$(oc get route quarkus-todo-native -o jsonpath='{.spec.host}')

# テスト実行
./curl-script.sh
```

**実行内容**:
1. Health Check（レスポンス時間測定）
2. Todo作成
3. 一覧取得
4. 特定Todo取得
5. Todo更新
6. Todo削除
7. 最終確認

#### 7.2 Spring Bootテスト

```bash
cd ../spring-jvm

export SERVICE_URL=https://$(oc get route spring-todo-jvm -o jsonpath='{.spec.host}')
./curl-script.sh
```

### ステップ 8: 起動時間・レスポンス比較デモ

#### 8.1 Cold Start（初回起動）時間

```bash
# Quarkus Nativeの起動時間をログから確認
oc logs -l app=quarkus-todo-native | grep "started in"
# 出力例: started in 0.022s

# Quarkus JVMの起動時間
oc logs -l app=quarkus-todo-jvm | grep "started in"
# 出力例: started in 1.087s

# Spring Bootの起動時間
oc logs -l app=spring-todo-jvm | grep "Started"
# 出力例: Started SpringTodoApplication in 2.737 seconds
```

#### 8.2 HTTPレスポンス時間比較

```bash
# Quarkus Native
curl -w "\nTime: %{time_total}s\n" -s https://$QUARKUS_NATIVE_URL/q/health/ready -o /dev/null

# Quarkus JVM
curl -w "\nTime: %{time_total}s\n" -s https://$QUARKUS_JVM_URL/q/health/ready -o /dev/null

# Spring Boot
curl -w "\nTime: %{time_total}s\n" -s https://$SPRING_URL/actuator/health/readiness -o /dev/null
```

#### 8.3 メモリ使用量比較

```bash
# リソース使用量を確認
oc adm top pods

# 出力例:
# NAME                              CPU(cores)   MEMORY(bytes)
# quarkus-todo-native-xxx           1m           45Mi
# quarkus-todo-jvm-xxx              5m           210Mi
# spring-todo-jvm-xxx               8m           310Mi
```

### ステップ 9: スケーリングテスト

#### 9.1 手動スケーリング

```bash
# Quarkus Nativeを3レプリカにスケール
oc scale deployment quarkus-todo-native --replicas=3

# スケール確認
oc get pods -l app=quarkus-todo-native

# 待機
oc wait --for=condition=ready pod -l app=quarkus-todo-native --timeout=60s

# スケールダウン
oc scale deployment quarkus-todo-native --replicas=1
```

#### 9.2 オートスケーリング設定

```bash
# HPA（Horizontal Pod Autoscaler）設定
oc autoscale deployment quarkus-todo-native \
  --min=1 \
  --max=10 \
  --cpu-percent=80

# HPA確認
oc get hpa

# 削除
oc delete hpa quarkus-todo-native
```

### ステップ 10: データベース確認

```bash
# PostgreSQL Podに接続
POSTGRES_POD=$(oc get pod -l app=postgresql -o jsonpath='{.items[0].metadata.name}')

# psqlでデータベースに接続
oc exec -it $POSTGRES_POD -- psql -U todouser -d tododb

# SQL実行
SELECT * FROM todos;
\dt
\q

# または1行で
oc exec -it $POSTGRES_POD -- psql -U todouser -d tododb -c "SELECT * FROM todos;"
```

### ステップ 11: Serverlessデプロイ（オプション）

Knative Servingが有効な環境では、Serverlessデプロイも試せます。

```bash
# Quarkus Native Serverlessデプロイ
cd openshift/quarkus-native
./deploy.sh serverless

# Knative Service確認
oc get ksvc quarkus-todo-native

# URLを取得
oc get ksvc quarkus-todo-native -o jsonpath='{.status.url}'

# 初回アクセス（Cold Start測定）
time curl -s https://$(oc get ksvc quarkus-todo-native -o jsonpath='{.status.url}')/q/health/ready

# Scale to Zero確認（30秒待機後）
sleep 40
oc get pods -l app=quarkus-todo-native
# Podが0になっていることを確認
```

## 🧹 クリーンアップ

### 個別リソース削除

```bash
# アプリケーション削除
oc delete all -l app=quarkus-todo-native
oc delete all -l app=quarkus-todo-jvm
oc delete all -l app=spring-todo-jvm
oc delete all -l app=todo-ui

# BuildConfig削除
oc delete bc quarkus-todo-native quarkus-todo-jvm spring-todo-jvm todo-ui

# ImageStream削除
oc delete is quarkus-todo-native quarkus-todo-jvm spring-todo-jvm todo-ui
```

### PostgreSQL削除（注意：データも削除されます）

```bash
cd openshift/postgresql

# 確認プロンプト
echo "WARNING: This will delete all database data!"
read -p "Continue? (yes/no): " confirm

if [ "$confirm" = "yes" ]; then
    oc delete -f service.yaml
    oc delete -f deployment.yaml
    oc delete -f pvc.yaml
    oc delete -f secret.yaml
    echo "PostgreSQL deleted"
fi
```

### Namespace全体削除

```bash
# 注意：全てのリソースが削除されます
oc delete project $OPENSHIFT_NAMESPACE
```

## 🎯 デモシナリオ例

### シナリオ 1: 基本デモ（15分）

```bash
# 1. PostgreSQLデプロイ（2分）
cd openshift/postgresql && ./deploy.sh

# 2. Quarkus Nativeデプロイ（7分）
cd ../quarkus-native && ./deploy.sh

# 3. Spring Bootデプロイ（5分）
cd ../spring-jvm && ./deploy.sh

# 4. 起動時間比較
oc logs -l app=quarkus-todo-native | grep "started in"
oc logs -l app=spring-todo-jvm | grep "Started"

# 5. メモリ使用量比較
oc adm top pods
```

### シナリオ 2: UIを含む完全デモ（20分）

```bash
# 1. PostgreSQLデプロイ（2分）
cd openshift/postgresql && ./deploy.sh

# 2. バックエンド3種デプロイ（15分）
cd ../quarkus-native && ./deploy.sh &
cd ../quarkus-jvm && ./deploy.sh &
cd ../spring-jvm && ./deploy.sh &
wait

# 3. UIデプロイ（3分）
cd ../todo-ui && ./deploy.sh quarkus-todo-native quarkus

# 4. ブラウザでUIアクセス
open "https://$(oc get route todo-ui -o jsonpath='{.spec.host}')"
```

### シナリオ 3: Serverlessデモ（10分）

```bash
# 1. PostgreSQLデプロイ
cd openshift/postgresql && ./deploy.sh

# 2. Quarkus Native Serverless
cd ../quarkus-native && ./deploy.sh serverless

# 3. Cold Start測定
URL=$(oc get ksvc quarkus-todo-native -o jsonpath='{.status.url}')
sleep 60  # Scale to Zero待ち
time curl -s $URL/q/health/ready  # Cold Start

# 4. Warm Start測定
time curl -s $URL/q/health/ready  # Warm Start
```

## ❓ トラブルシューティング

### Podが起動しない

```bash
# Pod状態確認
oc get pods

# Pod詳細
oc describe pod <pod-name>

# ログ確認
oc logs <pod-name>

# Events確認
oc get events --sort-by='.lastTimestamp' | tail -20
```

### ビルドが失敗する

```bash
# BuildConfig確認
oc get bc

# ビルドログ確認
oc logs -f bc/<build-config-name>

# 再ビルド
oc start-build <build-config-name> --follow
```

### データベースに接続できない

```bash
# PostgreSQL Pod確認
oc get pods -l app=postgresql

# PostgreSQLログ確認
oc logs -l app=postgresql

# Secret確認
oc get secret postgresql-secret -o yaml

# Serviceエンドポイント確認
oc get endpoints postgresql
```

### Route（外部URL）にアクセスできない

```bash
# Route確認
oc get routes

# Route詳細
oc describe route <route-name>

# Pod → Service → Route の接続確認
oc get pods,svc,routes
```

### ImagePullエラー

```bash
# ImageStream確認
oc get is

# イメージタグ確認
oc get is <image-stream-name> -o yaml

# 再ビルド
oc start-build <build-config-name>
```

## 📊 パフォーマンス測定

### 起動時間

```bash
# 全アプリの起動時間を一括取得
echo "=== Startup Times ==="
echo -n "Quarkus Native: "
oc logs -l app=quarkus-todo-native | grep "started in" | tail -1

echo -n "Quarkus JVM: "
oc logs -l app=quarkus-todo-jvm | grep "started in" | tail -1

echo -n "Spring Boot: "
oc logs -l app=spring-todo-jvm | grep "Started SpringTodoApplication" | tail -1
```

### メモリ使用量

```bash
# 全Podのメモリ使用量
oc adm top pods --containers | grep -E 'NAME|quarkus|spring|postgres'
```

### レスポンス時間

```bash
# 各アプリのレスポンス時間測定スクリプト
cat > measure_response_time.sh << 'EOF'
#!/bin/bash
for app in quarkus-todo-native quarkus-todo-jvm spring-todo-jvm; do
    URL=$(oc get route $app -o jsonpath='{.spec.host}')
    if [[ "$app" == "spring-todo-jvm" ]]; then
        ENDPOINT="https://$URL/actuator/health/readiness"
    else
        ENDPOINT="https://$URL/q/health/ready"
    fi
    echo "=== $app ==="
    curl -w "Response Time: %{time_total}s\n" -s -o /dev/null $ENDPOINT
done
EOF

chmod +x measure_response_time.sh
./measure_response_time.sh
```

## 📚 参考資料

- [OpenShift Deployment Guide](openshift/DEPLOYMENT_GUIDE.md)
- [PostgreSQL README](openshift/postgresql/README.md)
- [Quarkus Native Deployment](openshift/quarkus-native/README.md)
- [Quarkus JVM Deployment](openshift/quarkus-jvm/README.md)
- [Spring Boot Deployment](openshift/spring-jvm/README.md)
- [Todo UI Deployment](openshift/todo-ui/README.md)
