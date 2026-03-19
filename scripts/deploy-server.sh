#!/usr/bin/env bash
# Run ON the Kubernetes server (after SSH login).
# Builds local Docker images and applies k8s/ manifests.
set -euo pipefail

REPO_URL="${REPO_URL:-http://10.23.68.200:10023/mega/messenger-app.git}"
BRANCH="${BRANCH:-dev}"
APP_DIR="${APP_DIR:-messenger-app}"

if [[ ! -d "${APP_DIR}/.git" ]]; then
  git clone "${REPO_URL}" "${APP_DIR}"
fi

cd "${APP_DIR}"
git fetch origin
git checkout "${BRANCH}"
git pull origin "${BRANCH}"

echo "== docker build: messenger-backend =="
( cd backend && docker build -t messenger-backend . )

echo "== docker build: messenger-frontend =="
( cd frontend && docker build -t messenger-frontend . )

echo "== kubectl apply =="
kubectl apply -f k8s/

echo "== pods =="
kubectl get pods -n messenger

echo "== services =="
kubectl get svc -n messenger

echo ""
echo "Backend health:  http://10.23.68.200:30080/health"
echo "Frontend (UI):   http://10.23.68.200:30030"
