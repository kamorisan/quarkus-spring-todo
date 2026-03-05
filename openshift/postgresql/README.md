# PostgreSQL Deployment for OpenShift

This directory contains resources to deploy PostgreSQL database on OpenShift for the Todo applications.

## Overview

- **Database**: PostgreSQL 15 (Alpine Linux)
- **Storage**: 1Gi PersistentVolume
- **Purpose**: Shared database for Quarkus and Spring Boot Todo applications

## Resources

### 1. secret.yaml
Database credentials stored as a Kubernetes Secret:
- Database name: `tododb`
- Database user: `todouser`
- Database password: `todopass123`

**Security Note**: In production, use stronger passwords and consider using external secret management solutions.

### 2. pvc.yaml
PersistentVolumeClaim for database storage:
- Size: 1Gi
- Access Mode: ReadWriteOnce

### 3. deployment.yaml
PostgreSQL Deployment:
- Image: `postgres:15-alpine`
- Replicas: 1
- Health checks: Liveness and Readiness probes
- Resources: 256Mi-512Mi memory, 250m-500m CPU

### 4. service.yaml
ClusterIP Service for internal access:
- Port: 5432
- Service name: `postgresql`

## Deployment

### Prerequisites
- OpenShift CLI (`oc`) installed and logged in
- Target namespace (default: `demo-apps`)

### Deploy PostgreSQL

```bash
# Set namespace (optional, default is demo-apps)
export OPENSHIFT_NAMESPACE=demo-apps

# Run deployment script
./deploy.sh
```

### Verify Deployment

```bash
# Check pod status
oc get pods -l app=postgresql

# Wait for pod to be ready
oc wait --for=condition=ready pod -l app=postgresql --timeout=300s

# Check logs
oc logs -l app=postgresql

# Check service
oc get svc postgresql
```

## Connection Information

### From within the same namespace:
```
Host: postgresql
Port: 5432
Database: tododb
User: todouser
Password: todopass123
```

### From another namespace:
```
Host: postgresql.demo-apps.svc.cluster.local
Port: 5432
Database: tododb
User: todouser
Password: todopass123
```

### JDBC URL Examples

**Quarkus (application.properties)**:
```properties
quarkus.datasource.jdbc.url=jdbc:postgresql://postgresql:5432/tododb
quarkus.datasource.username=todouser
quarkus.datasource.password=todopass123
```

**Spring Boot (application.properties)**:
```properties
spring.datasource.url=jdbc:postgresql://postgresql:5432/tododb
spring.datasource.username=todouser
spring.datasource.password=todopass123
```

## Testing Connection

### Connect using psql from a test pod:

```bash
# Create a test pod
oc run -it --rm postgres-client --image=postgres:15-alpine --restart=Never -- sh

# Inside the pod, connect to PostgreSQL
psql -h postgresql -U todouser -d tododb
# Password: todopass123

# List tables
\dt

# Exit
\q
```

### Port forward for local access (optional):

```bash
# Forward port to localhost
oc port-forward svc/postgresql 5432:5432

# Connect from local machine
psql -h localhost -U todouser -d tododb
```

## Data Persistence

Data is stored in a PersistentVolume mounted at `/var/lib/postgresql/data/pgdata`.

The data persists even if the pod is deleted or recreated, as long as the PVC is not deleted.

## Cleanup

To remove all PostgreSQL resources:

```bash
oc delete -f service.yaml
oc delete -f deployment.yaml
oc delete -f pvc.yaml
oc delete -f secret.yaml
```

**Warning**: Deleting the PVC will permanently delete all database data.

## Troubleshooting

### Pod not starting
```bash
# Check pod events
oc describe pod -l app=postgresql

# Check logs
oc logs -l app=postgresql
```

### Connection refused
- Verify service is running: `oc get svc postgresql`
- Check pod is ready: `oc get pods -l app=postgresql`
- Verify network policies allow connections

### Storage issues
- Check PVC status: `oc get pvc postgresql-data`
- Ensure storage class is available: `oc get storageclass`

## Security Considerations

1. **Credentials**: Change default password in production
2. **Network**: PostgreSQL service is only accessible within the cluster (ClusterIP)
3. **Encryption**: Consider enabling SSL/TLS for database connections in production
4. **Backups**: Implement regular backup strategy for production data
