#!/bin/bash

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OPENSHIFT_NAMESPACE="${OPENSHIFT_NAMESPACE:-demo-apps}"

echo "========================================="
echo "  PostgreSQL Deployment to OpenShift"
echo "========================================="
echo ""

echo "Target Namespace: $OPENSHIFT_NAMESPACE"
echo ""

# Switch to target namespace
echo "Switching to namespace: $OPENSHIFT_NAMESPACE"
oc project $OPENSHIFT_NAMESPACE || {
    echo "Creating namespace: $OPENSHIFT_NAMESPACE"
    oc new-project $OPENSHIFT_NAMESPACE
}
echo ""

# Deploy resources
echo "Deploying PostgreSQL Secret..."
oc apply -f "$SCRIPT_DIR/secret.yaml" -n $OPENSHIFT_NAMESPACE

echo "Deploying PostgreSQL PersistentVolumeClaim..."
oc apply -f "$SCRIPT_DIR/pvc.yaml" -n $OPENSHIFT_NAMESPACE

echo "Deploying PostgreSQL Deployment..."
oc apply -f "$SCRIPT_DIR/deployment.yaml" -n $OPENSHIFT_NAMESPACE

echo "Deploying PostgreSQL Service..."
oc apply -f "$SCRIPT_DIR/service.yaml" -n $OPENSHIFT_NAMESPACE

echo ""
echo "========================================="
echo "  Deployment Complete"
echo "========================================="
echo ""

echo "PostgreSQL is being deployed..."
echo ""
echo "Check deployment status:"
echo "  oc get pods -n $OPENSHIFT_NAMESPACE -l app=postgresql"
echo ""
echo "Wait for pod to be ready:"
echo "  oc wait --for=condition=ready pod -l app=postgresql -n $OPENSHIFT_NAMESPACE --timeout=300s"
echo ""
echo "Connection information:"
echo "  Host: postgresql.$OPENSHIFT_NAMESPACE.svc.cluster.local"
echo "  Port: 5432"
echo "  Database: tododb"
echo "  User: todouser"
echo "  Password: (stored in postgresql-secret)"
echo ""
echo "Internal service URL (within same namespace):"
echo "  postgresql:5432"
echo ""
