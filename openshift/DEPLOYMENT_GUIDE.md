# OpenShift Deployment Guide

This guide explains how to deploy the Todo applications with PostgreSQL database on OpenShift.

## Architecture Overview

```
┌─────────────────────────────────────────────────────┐
│                  OpenShift Cluster                  │
│                                                     │
│  ┌──────────────┐  ┌──────────────┐               │
│  │              │  │              │               │
│  │ Quarkus Todo │  │ Spring Todo  │               │
│  │              │  │              │               │
│  │  (Native or  │  │    (JVM)     │               │
│  │    JVM)      │  │              │               │
│  │              │  │              │               │
│  └──────┬───────┘  └──────┬───────┘               │
│         │                 │                        │
│         └────────┬────────┘                        │
│                  │                                 │
│                  ▼                                 │
│         ┌────────────────┐                         │
│         │                │                         │
│         │   PostgreSQL   │                         │
│         │   Database     │                         │
│         │                │                         │
│         │  (Persistent)  │                         │
│         │                │                         │
│         └────────────────┘                         │
│                                                     │
└─────────────────────────────────────────────────────┘
```

## Deployment Order

**IMPORTANT**: Deploy PostgreSQL **first**, before deploying any application.

### 1. Deploy PostgreSQL

```bash
cd openshift/postgresql
./deploy.sh
```

Wait for PostgreSQL to be ready:

```bash
oc wait --for=condition=ready pod -l app=postgresql --timeout=300s
```

### 2. Deploy Applications

After PostgreSQL is running, deploy the applications in any order:

#### Quarkus Native (Standard)
```bash
cd openshift/quarkus-native
./deploy.sh
```

#### Quarkus JVM (Standard)
```bash
cd openshift/quarkus-jvm
./deploy.sh
```

#### Spring Boot JVM (Standard)
```bash
cd openshift/spring-jvm
./deploy.sh
```

#### Serverless Deployments

For serverless deployments (Knative):

```bash
# Quarkus Native Serverless
cd openshift/quarkus-native
./deploy.sh serverless

# Quarkus JVM Serverless
cd openshift/quarkus-jvm
./deploy.sh serverless

# Spring Boot JVM Serverless
cd openshift/spring-jvm
./deploy.sh serverless
```

## Database Configuration

All applications connect to the same PostgreSQL database using the following configuration:

### Connection Details

- **Host**: `postgresql` (Service name within the same namespace)
- **Port**: `5432`
- **Database**: `tododb`
- **User**: `todouser`
- **Password**: Stored in `postgresql-secret`

### Environment Variables

Applications receive the database configuration through environment variables:

```yaml
env:
  - name: POSTGRESQL_URL
    value: "jdbc:postgresql://postgresql:5432/tododb"
  - name: POSTGRESQL_USER
    valueFrom:
      secretKeyRef:
        name: postgresql-secret
        key: database-user
  - name: POSTGRESQL_PASSWORD
    valueFrom:
      secretKeyRef:
        name: postgresql-secret
        key: database-password
```

### Schema Management

- **Mode**: `update` (Hibernate auto-updates schema on application start)
- **Behavior**: Each application creates/updates its own `todos` table
- **Data**: Shared across all applications (same database)

## Data Persistence

### Storage

PostgreSQL uses a PersistentVolumeClaim (PVC) for data storage:

- **Name**: `postgresql-data`
- **Size**: 1Gi
- **Access Mode**: ReadWriteOnce

### Data Lifecycle

- **Pod deletion**: Data persists (stored in PVC)
- **Application updates**: Data persists
- **PVC deletion**: Data is permanently lost

### Backup Considerations

For production environments:
1. Implement regular database backups
2. Use snapshot capabilities of your storage provider
3. Consider using PostgreSQL WAL archiving
4. Test restore procedures regularly

## Verification

### Check PostgreSQL Status

```bash
# Check pod
oc get pods -l app=postgresql

# Check service
oc get svc postgresql

# Check PVC
oc get pvc postgresql-data

# View logs
oc logs -l app=postgresql
```

### Test Database Connection

Create a temporary client pod:

```bash
oc run -it --rm postgres-client --image=postgres:15-alpine --restart=Never -- sh

# Inside the pod
psql -h postgresql -U todouser -d tododb
# Password: todopass123

# List tables
\dt

# Query todos
SELECT * FROM todos;

# Exit
\q
```

### Check Application Connectivity

```bash
# View application logs
oc logs -l app=quarkus-todo-native

# Look for database connection messages
oc logs -l app=quarkus-todo-native | grep -i postgres
```

## Troubleshooting

### Application Cannot Connect to Database

**Symptoms**: Application pod shows connection errors in logs

**Solutions**:
1. Verify PostgreSQL is running:
   ```bash
   oc get pods -l app=postgresql
   ```

2. Check if postgresql-secret exists:
   ```bash
   oc get secret postgresql-secret
   ```

3. Verify service exists:
   ```bash
   oc get svc postgresql
   ```

4. Check application environment variables:
   ```bash
   oc describe pod -l app=quarkus-todo-native | grep -A 10 Environment
   ```

### PostgreSQL Pod Not Starting

**Symptoms**: PostgreSQL pod in CrashLoopBackOff or Pending state

**Solutions**:
1. Check pod events:
   ```bash
   oc describe pod -l app=postgresql
   ```

2. Check logs:
   ```bash
   oc logs -l app=postgresql
   ```

3. Verify PVC is bound:
   ```bash
   oc get pvc postgresql-data
   ```

4. Check storage class availability:
   ```bash
   oc get storageclass
   ```

### Data Loss After Pod Restart

**Symptoms**: Database is empty after PostgreSQL pod restarts

**Solutions**:
1. Verify PVC is still bound:
   ```bash
   oc get pvc postgresql-data
   ```

2. Check if PVC was accidentally deleted

3. Verify PGDATA environment variable points to correct path:
   ```bash
   oc get deployment postgresql -o yaml | grep PGDATA
   ```

### Schema Migration Issues

**Symptoms**: Application fails to start with schema errors

**Solutions**:
1. Check Hibernate DDL setting:
   - `update`: Safe for production, adds new columns/tables
   - `create-drop`: Recreates tables (only for development)

2. Manually drop and recreate schema if needed:
   ```bash
   oc run -it --rm postgres-client --image=postgres:15-alpine --restart=Never -- sh
   psql -h postgresql -U todouser -d tododb
   DROP TABLE IF EXISTS todos CASCADE;
   \q
   ```

3. Restart application to trigger schema recreation

## Security Considerations

### Credentials

**Development/Demo**:
- Default password: `todopass123`
- Stored in plaintext in `secret.yaml`

**Production**:
1. Use strong, randomly generated passwords
2. Store secrets in external secret management (Vault, etc.)
3. Enable PostgreSQL SSL/TLS
4. Use network policies to restrict access

### Network Security

Current setup:
- PostgreSQL service is ClusterIP (internal only)
- No external access to database
- Applications connect via internal service name

For additional security:
1. Implement NetworkPolicies
2. Enable Pod Security Standards
3. Use separate namespaces with controlled access

## Cleanup

### Remove All Resources

```bash
# Remove applications
oc delete -f openshift/quarkus-native/deployment.yaml
oc delete -f openshift/quarkus-jvm/deployment.yaml
oc delete -f openshift/spring-jvm/deployment.yaml

# Remove PostgreSQL (WARNING: This deletes all data)
cd openshift/postgresql
oc delete -f service.yaml
oc delete -f deployment.yaml
oc delete -f pvc.yaml
oc delete -f secret.yaml
```

**WARNING**: Deleting the PVC permanently deletes all database data.

### Cleanup Script

```bash
#!/bin/bash
# cleanup.sh

NAMESPACE="${OPENSHIFT_NAMESPACE:-demo-apps}"

echo "Removing applications from namespace: $NAMESPACE"
oc delete deployment quarkus-todo-native quarkus-todo-jvm spring-todo-jvm -n $NAMESPACE
oc delete service quarkus-todo-native quarkus-todo-jvm spring-todo-jvm -n $NAMESPACE
oc delete route quarkus-todo-native quarkus-todo-jvm spring-todo-jvm -n $NAMESPACE

echo "WARNING: About to delete PostgreSQL and ALL DATA"
read -p "Continue? (yes/no): " confirm
if [ "$confirm" = "yes" ]; then
    oc delete deployment postgresql -n $NAMESPACE
    oc delete service postgresql -n $NAMESPACE
    oc delete pvc postgresql-data -n $NAMESPACE
    oc delete secret postgresql-secret -n $NAMESPACE
    echo "Cleanup complete"
else
    echo "Cancelled"
fi
```

## Migration from H2 to PostgreSQL

### For Existing Deployments

If you have existing applications running with H2:

1. **Backup any important data** (H2 was file-based, data will not migrate automatically)

2. **Deploy PostgreSQL**:
   ```bash
   cd openshift/postgresql
   ./deploy.sh
   ```

3. **Update application deployments**:
   ```bash
   # For each application
   cd openshift/quarkus-native
   oc apply -f deployment.yaml
   ```

4. **Verify new pods are using PostgreSQL**:
   ```bash
   oc logs -l app=quarkus-todo-native | grep postgres
   ```

### Schema Compatibility

Applications should work without code changes because:
- PostgreSQL JDBC driver is compatible
- Hibernate handles dialect automatically
- UUID/String ID types work with PostgreSQL

## Performance Tuning

### PostgreSQL Configuration

For production, consider tuning:

```yaml
env:
  - name: POSTGRES_MAX_CONNECTIONS
    value: "100"
  - name: POSTGRES_SHARED_BUFFERS
    value: "128MB"
  - name: POSTGRES_EFFECTIVE_CACHE_SIZE
    value: "256MB"
```

### Connection Pooling

Applications use default connection pooling:
- **Quarkus**: Agroal (built-in)
- **Spring Boot**: HikariCP (built-in)

Tune via environment variables if needed.

## References

- [PostgreSQL OpenShift Documentation](./postgresql/README.md)
- [Quarkus Native Deployment](./quarkus-native/README.md)
- [Quarkus JVM Deployment](./quarkus-jvm/README.md)
- [Spring Boot JVM Deployment](./spring-jvm/README.md)
