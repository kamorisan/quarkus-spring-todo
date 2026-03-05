#!/bin/bash

#SERVICE_URL=https://quarkus-todo-native-demo-serverless.apps.cluster-5rxv7.5rxv7.sandbox2408.opentlc.com
#SERVICE_URL=https://quarkus-todo-jvm-demo-serverless.apps.cluster-5rxv7.5rxv7.sandbox2408.opentlc.com
SERVICE_URL=https://spring-todo-jvm-demo-serverless.apps.cluster-5rxv7.5rxv7.sandbox2408.opentlc.com

echo "========================================="
echo "Testing Spring Boot on OpenShift"
echo "========================================="
echo ""

echo "1. Health Check (Ready):"
RESPONSE=$(curl -s -w "\n%{time_total}" $SERVICE_URL/actuator/health/readiness)
BODY=$(echo "$RESPONSE" | head -n -1)
TIME=$(echo "$RESPONSE" | tail -1)
TIME_MS=$(echo "$TIME * 1000" | bc | cut -d. -f1)
echo "$BODY" | jq .
echo "Response Time: ${TIME_MS}ms (${TIME}s)"
echo ""

echo "2. Get all todos (should be empty):"
curl -s $SERVICE_URL/api/todos | jq .
echo ""

echo "3. Create a todo:"
RESPONSE=$(curl -s -X POST $SERVICE_URL/api/todos \
  -H 'Content-Type: application/json' \
  -d '{"title":"Spring Boot Test","description":"Testing Spring Boot on OpenShift"}')
echo $RESPONSE | jq .
TODO_ID=$(echo $RESPONSE | jq -r '.id')
echo "Created TODO ID: $TODO_ID"
echo ""

echo "4. Get all todos (should show 1 item):"
curl -s $SERVICE_URL/api/todos | jq .
echo ""

echo "5. Get specific todo (ID=$TODO_ID):"
curl -s $SERVICE_URL/api/todos/$TODO_ID | jq .
echo ""

echo "6. Update todo:"
curl -s -X PUT $SERVICE_URL/api/todos/$TODO_ID \
  -H 'Content-Type: application/json' \
  -d '{"title":"Updated Spring Test","description":"Updated on OpenShift","completed":true}' | jq .
echo ""

echo "7. Delete todo:"
curl -s -X DELETE $SERVICE_URL/api/todos/$TODO_ID
echo ""

echo "8. Get all todos (should be empty again):"
curl -s $SERVICE_URL/api/todos | jq .
echo ""

echo "========================================="
echo "Test Complete!"
echo "========================================="
