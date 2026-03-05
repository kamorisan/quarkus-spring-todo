#!/bin/bash

if [ $# -lt 1 ]; then
    echo "Usage: $0 <ready_url> [log_file] [app_type]"
    echo "Example: $0 http://localhost:8081/health/ready logs/quarkus-native.log quarkus"
    echo ""
    echo "Arguments:"
    echo "  ready_url  - Health check URL (required)"
    echo "  log_file   - Application log file path (optional, for detailed breakdown)"
    echo "  app_type   - Application type: quarkus or spring (optional)"
    exit 1
fi

READY_URL=$1
LOG_FILE=$2
APP_TYPE=$3
MAX_WAIT=120
INTERVAL=0.5

echo "Waiting for application to be ready at $READY_URL..."
START_TIME=$(date +%s.%N)

elapsed=0
while [ $(echo "$elapsed < $MAX_WAIT" | bc) -eq 1 ]; do
    if curl -sf "$READY_URL" > /dev/null 2>&1; then
        END_TIME=$(date +%s.%N)
        DURATION=$(echo "$END_TIME - $START_TIME" | bc)
        DURATION_MS=$(echo "$DURATION * 1000" | bc | cut -d. -f1)
        echo "Application ready in ${DURATION_MS}ms (${DURATION}s)"

        # Detailed breakdown if log file is provided
        if [ -n "$LOG_FILE" ] && [ -f "$LOG_FILE" ]; then
            echo ""
            echo "--- Startup Time Analysis ---"

            # 1. Extract framework initialization time from log
            FRAMEWORK_TIME_S=""
            if [ "$APP_TYPE" = "spring" ]; then
                FRAMEWORK_TIME_S=$(grep "Started SpringTodoApplication in" "$LOG_FILE" | tail -1 | sed 's/.*Started SpringTodoApplication in \([0-9.]*\) seconds.*/\1/')
            else
                # Default to quarkus
                FRAMEWORK_TIME_S=$(grep "started in" "$LOG_FILE" | tail -1 | sed 's/.*started in \([0-9.]*\)s.*/\1/')
            fi

            if [ -n "$FRAMEWORK_TIME_S" ]; then
                FRAMEWORK_TIME_MS=$(echo "$FRAMEWORK_TIME_S * 1000" | bc | cut -d. -f1)
                echo "  Framework Initialization (from app log): ${FRAMEWORK_TIME_MS}ms"

                # 2. Measure HTTP request overhead (measure single request time)
                HTTP_START=$(date +%s.%N)
                curl -sf "$READY_URL" > /dev/null 2>&1
                HTTP_END=$(date +%s.%N)
                HTTP_TIME=$(echo "$HTTP_END - $HTTP_START" | bc)
                HTTP_TIME_MS=$(echo "$HTTP_TIME * 1000" | bc | cut -d. -f1)
                echo "  HTTP Request/Connection Time: ${HTTP_TIME_MS}ms"

                echo "  ----------------------------------------"
                echo "  Wait-Ready Script Time: ${DURATION_MS}ms"
                echo ""
                echo "  Note: Framework Initialization time is measured from"
                echo "        application start, while Wait-Ready Script time"
                echo "        is measured from when this script started checking."
                echo "        These are different time windows and cannot be"
                echo "        directly compared."
            fi
        fi

        exit 0
    fi
    sleep $INTERVAL
    elapsed=$(echo "$(date +%s.%N) - $START_TIME" | bc)
done

echo "Timeout waiting for application to be ready"
exit 1
