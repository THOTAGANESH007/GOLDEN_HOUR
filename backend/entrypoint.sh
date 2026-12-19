#!/bin/sh
set -e

echo "[Golden Hour] Ensuring uploads directory exists..."
mkdir -p /app/uploads

echo "[Golden Hour] Running database migrations..."
alembic upgrade head

echo "[Golden Hour] Starting Celery worker (with beat scheduler) in background..."
# -B runs the beat scheduler inside this worker so the beat_schedule jobs in
# app/tasks/celery_app.py actually fire. Only safe with a single worker node.
celery -A app.tasks.celery_app worker -B --schedule /tmp/celerybeat-schedule --loglevel=info -c 2 &

echo "[Golden Hour] Starting Uvicorn web server..."
exec uvicorn app.main:app --host 0.0.0.0 --port "${PORT:-8000}"
