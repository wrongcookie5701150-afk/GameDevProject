#!/usr/bin/env bash
set -e
exec python -m uvicorn backend_api.main:app --host 0.0.0.0 --port "${PORT:-8000}"
