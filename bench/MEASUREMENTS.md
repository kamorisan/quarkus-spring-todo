# Startup Time Measurements

This document explains the different startup time measurements used in the benchmark.

## Three Types of Measurements

### 1. Framework-Reported Startup Time (Now Used in Summary)

This is the official startup time reported by each framework in their logs:

- **Quarkus**: Extracted from log line `started in X.XXXs`
- **Spring Boot**: Extracted from log line `Started SpringTodoApplication in X.XXX seconds`

**Example from logs:**
```
[io.quarkus] quarkus-todo 1.0.0-SNAPSHOT native started in 0.022s
[com.demo.SpringTodoApplication] Started SpringTodoApplication in 2.737 seconds
```

**What it measures:**
- Complete application initialization from framework perspective
- JVM/native process startup
- Bean/component initialization
- Most accurate representation of framework startup performance

**Current results:**
- Quarkus Native: 22ms
- Quarkus JVM: 1087ms
- Spring Boot JVM: 2737ms

---

### 2. APP_READY_MS (Previously Used - Inaccurate)

This was a custom measurement implemented in ReadinessService:

- **Quarkus**: Time from `StartupEvent` to database check completion
- **Spring**: Time from constructor to `ApplicationReadyEvent` + database check

**Why it was inaccurate:**
- `StartupEvent` fires AFTER most Quarkus initialization is complete
- Only captured a small portion of actual startup time
- Not comparable across frameworks

**Previous incorrect results:**
- Quarkus Native: 1ms (missed 21ms of actual startup)
- Quarkus JVM: 48ms (missed 1039ms of actual startup)
- Spring Boot JVM: 739ms (missed 1998ms of actual startup)

---

### 3. Wall-Clock Time (wait_ready.sh)

This measures the total time from script execution to first successful HTTP health check:

**What it includes:**
- Process spawn time
- All framework initialization
- Time for HTTP server to start accepting requests
- Time for first health check request to complete

**Results:**
- Quarkus Native: 58ms
- Quarkus JVM: 98ms
- Spring Boot JVM: 1159ms

**Why it differs from framework-reported time:**
- Includes bash script overhead
- Includes time to establish HTTP connection
- Includes any delays in health endpoint responsiveness
- Most realistic "time to first request" metric

---

## Recommendation

For fair framework comparison, use **Framework-Reported Startup Time** (now used in summary.sh).

For real-world deployment scenarios, consider **Wall-Clock Time** as it represents actual time-to-ready from user perspective.
