#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# Golden Hour — production server deploy script (single VM, plain `docker run`)
#
# Usage (on the server, as the `ubuntu` user):
#   ~/GOLDEN_HOUR/deploy/server-deploy.sh deploy     # pull main, build, migrate, swap
#   ~/GOLDEN_HOUR/deploy/server-deploy.sh deploy --dry-run # every check (build, migrations on a copy), no swap
#   ~/GOLDEN_HOUR/deploy/server-deploy.sh deploy --force   # redeploy even if commit unchanged
#   ~/GOLDEN_HOUR/deploy/server-deploy.sh status     # what is running right now
#   ~/GOLDEN_HOUR/deploy/server-deploy.sh rollback   # switch back to the previous API container
#   ~/GOLDEN_HOUR/deploy/server-deploy.sh backup     # database + uploads + .env backup only
#
# What `deploy` does, in order (it stops at the first failure):
#   1. Pre-flight: lock, clean git tree, disk space, containers present
#   2. Backup: pg_dump + uploads + backend/.env  → ~/backups
#   3. git pull --ff-only origin main
#   4. docker build → golden-hour-api:<commit>   (live API untouched)
#   5. Smoke test: the new image imports app.main
#   6. If there are pending migrations: rehearse them on a throwaway COPY of the DB
#   7. Swap: stop current API (kept as golden-hour-api-prev), start the new one
#   8. Wait for /health; if it never comes up → automatic rollback to the previous container
#
# The API container is the only thing this script restarts. Postgres and Redis
# are left running. Postgres runs each `alembic upgrade` as one transaction,
# so a failed migration leaves the database unchanged.
# ─────────────────────────────────────────────────────────────────────────────

# Re-exec from a temporary copy: `git pull` rewrites this file while it runs,
# and bash reads scripts incrementally.
if [[ -z "${GH_DEPLOY_REEXEC:-}" ]]; then
  tmp="$(mktemp /tmp/gh-deploy.XXXXXX.sh)"
  cp "$0" "$tmp"
  GH_DEPLOY_REEXEC=1 GH_DEPLOY_ORIG="$(readlink -f "$0")" exec bash "$tmp" "$@"
fi
trap 'rm -f "$0"' EXIT

set -Eeuo pipefail

# ── Configuration (matches the current server setup) ────────────────────────
REPO_DIR="${REPO_DIR:-$HOME/GOLDEN_HOUR}"
BRANCH="${BRANCH:-main}"
ENV_FILE="$REPO_DIR/backend/.env"
UPLOADS_DIR="${UPLOADS_DIR:-$HOME/documents_data}"
BACKUP_DIR="${BACKUP_DIR:-$HOME/backups}"
NETWORK="golden-net"
API="golden-hour-api"
API_PREV="golden-hour-api-prev"
DB="golden-hour-db"
REDIS="golden-hour-redis"
IMAGE="golden-hour-api"
PORT_BIND="127.0.0.1:8000:8000"        # public traffic arrives via Caddy on 443
HEALTH_URL="http://localhost:8000/health"
HEALTH_TIMEOUT=120                      # seconds (migrations run before uvicorn starts)
KEEP_DUMPS=14                           # database dumps to keep
KEEP_IMAGES=3                           # golden-hour-api:<commit> images to keep
MIN_FREE_GB=3
TEST_DB="gh_migtest"
COMMIT_LABEL="org.goldenhour.commit"

# ── Helpers ──────────────────────────────────────────────────────────────────
c_blue=$'\e[34m'; c_green=$'\e[32m'; c_yellow=$'\e[33m'; c_red=$'\e[31m'; c_off=$'\e[0m'
step() { echo; echo "${c_blue}==> $*${c_off}"; }
ok()   { echo "${c_green}✔ $*${c_off}"; }
warn() { echo "${c_yellow}! $*${c_off}"; }
die()  { echo "${c_red}✘ $*${c_off}" >&2; exit 1; }

exists()  { docker inspect "$1" >/dev/null 2>&1; }
running() { [[ "$(docker inspect -f '{{.State.Running}}' "$1" 2>/dev/null)" == "true" ]]; }
db_user() { docker exec "$DB" printenv POSTGRES_USER; }
db_name() { docker exec "$DB" printenv POSTGRES_DB; }
psql_q()  { docker exec "$DB" psql -U "$(db_user)" -d "${2:-$(db_name)}" -tAc "$1"; }

running_commit() {
  exists "$API" || { echo "none"; return; }
  local img; img="$(docker inspect -f '{{.Image}}' "$API")"
  local c; c="$(docker image inspect -f "{{index .Config.Labels \"$COMMIT_LABEL\"}}" "$img" 2>/dev/null || true)"
  [[ -n "$c" && "$c" != "<no value>" ]] && echo "$c" || echo "unknown"
}

# Secret files that are git-ignored, so they are NOT in the image (it is built
# from a clean `git archive`). They are mounted read-only from the server repo.
# FIREBASE_CREDENTIALS_JSON in .env may be inline JSON or a path relative to /app.
# Fills the global SECRET_MOUNTS array. Runs in the main shell (never in a
# subshell) so that `die` really aborts the deploy when a key file is missing.
SECRET_MOUNTS=()
secret_mounts() {
  SECRET_MOUNTS=()
  local fb
  fb="$(grep -E '^FIREBASE_CREDENTIALS_JSON=' "$ENV_FILE" | cut -d= -f2- | tr -d '"'"'"'' || true)"
  if [[ -n "$fb" && "$fb" != \{* ]]; then
    local rel="${fb#./}"
    [[ "$rel" == /app/* ]] && rel="${rel#/app/}"
    local host="$REPO_DIR/backend/$rel"
    [[ -f "$host" ]] || die "FIREBASE_CREDENTIALS_JSON points to $fb but $host does not exist on this server"
    SECRET_MOUNTS=(-v "$host:/app/$rel:ro")
  fi
}

# The ONE place the API container's run options live.
run_api() {
  local image="$1"
  secret_mounts
  docker run -d \
    --name "$API" \
    --network "$NETWORK" \
    --restart always \
    -p "$PORT_BIND" \
    -v "$UPLOADS_DIR:/app/uploads" \
    "${SECRET_MOUNTS[@]}" \
    --env-file "$ENV_FILE" \
    "$image" >/dev/null
}

wait_healthy() {
  local deadline=$(( $(date +%s) + HEALTH_TIMEOUT ))
  while (( $(date +%s) < deadline )); do
    if curl -sf -m 3 "$HEALTH_URL" >/dev/null; then return 0; fi
    sleep 3
  done
  return 1
}

# ── Commands ─────────────────────────────────────────────────────────────────
cmd_backup() {
  step "Backing up database, uploads and .env → $BACKUP_DIR"
  mkdir -p "$BACKUP_DIR"
  local ts; ts="$(date +%Y%m%d-%H%M%S)"
  local dump="$BACKUP_DIR/goldenhour-predeploy-$ts.dump"
  docker exec "$DB" pg_dump -U "$(db_user)" -d "$(db_name)" -Fc > "$dump"
  # Prove the dump is readable before trusting it
  docker exec -i "$DB" pg_restore -l < "$dump" >/dev/null || die "Backup $dump is not readable"
  ok "Database: $dump ($(du -h "$dump" | cut -f1))"

  if [[ -d "$UPLOADS_DIR" ]]; then
    local up="$BACKUP_DIR/documents_data-$ts.tgz"
    tar czf "$up" -C "$(dirname "$UPLOADS_DIR")" "$(basename "$UPLOADS_DIR")" 2>/dev/null \
      || sudo tar czf "$up" -C "$(dirname "$UPLOADS_DIR")" "$(basename "$UPLOADS_DIR")"
    ok "Uploads:  $up"
  fi
  install -m 600 "$ENV_FILE" "$BACKUP_DIR/backend.env-$ts"
  ok "Env:      $BACKUP_DIR/backend.env-$ts"

  # Retention: keep the newest $KEEP_DUMPS of each kind
  local pat
  for pat in 'goldenhour-predeploy-*.dump' 'documents_data-*.tgz' 'backend.env-*'; do
    find "$BACKUP_DIR" -maxdepth 1 -name "$pat" -printf '%T@ %p\n' | sort -rn \
      | tail -n +"$((KEEP_DUMPS + 1))" | cut -d' ' -f2- | xargs -r rm -f
  done
  LAST_DUMP="$dump"
}

cmd_status() {
  step "Status"
  echo "Running commit : $(running_commit)"
  echo "Repo commit    : $(git -C "$REPO_DIR" log -1 --format='%h %s')"
  echo "DB migration   : $(psql_q 'select version_num from alembic_version' 2>/dev/null || echo '?')"
  echo "Health         : $(curl -s -m 5 "$HEALTH_URL" || echo 'UNREACHABLE')"
  echo
  docker ps -a --filter "name=golden-hour" --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
  echo
  free -m | sed -n '1,3p'
  df -h / | tail -1
}

rehearse_migrations() {
  local image="$1"
  local pending_head current
  pending_head="$(docker run --rm --entrypoint alembic "$image" heads 2>/dev/null | awk '{print $1}' | head -1)"
  current="$(psql_q 'select version_num from alembic_version')"
  if [[ "$pending_head" == "$current" ]]; then
    ok "No pending migrations (database at $current)"
    return 0
  fi
  step "Rehearsing migrations $current → $pending_head on a copy of the database"
  local user; user="$(db_user)"
  docker exec "$DB" dropdb -U "$user" --if-exists "$TEST_DB"
  docker exec "$DB" createdb -U "$user" "$TEST_DB"
  # shellcheck disable=SC2064
  trap "docker exec $DB dropdb -U $user --if-exists $TEST_DB >/dev/null 2>&1 || true; rm -f '$0'" EXIT
  docker exec -i "$DB" pg_restore -U "$user" -d "$TEST_DB" --no-owner < "$LAST_DUMP"

  local prod_url test_url
  prod_url="$(grep -E '^DATABASE_URL=' "$ENV_FILE" | cut -d= -f2-)"
  test_url="$(sed -E "s#/[^/?]+(\?.*)?\$#/$TEST_DB\1#" <<<"$prod_url")"
  [[ "$test_url" == *"/$TEST_DB"* ]] || die "Could not build a test DATABASE_URL"

  if docker run --rm --network "$NETWORK" --env-file "$ENV_FILE" -e DATABASE_URL="$test_url" \
       --entrypoint alembic "$image" upgrade head; then
    local got; got="$(psql_q 'select version_num from alembic_version' "$TEST_DB")"
    [[ "$got" == "$pending_head" ]] || die "Rehearsal ended at $got, expected $pending_head"
    ok "Migrations rehearsed successfully on the copy"
  else
    die "Migrations FAILED on the database copy — production not touched. Fix the migration and redeploy."
  fi
  docker exec "$DB" dropdb -U "$user" --if-exists "$TEST_DB"
  [[ "$current" == "$(psql_q 'select version_num from alembic_version')" ]] || die "Production DB version changed unexpectedly"
}

cmd_deploy() {
  local force=0 dry=0 arg
  for arg in "$@"; do
    case "$arg" in
      --force)   force=1 ;;
      --dry-run) dry=1 ;;
      *) die "Unknown option: $arg" ;;
    esac
  done

  step "Pre-flight checks"
  exec 9>/tmp/golden-hour-deploy.lock
  flock -n 9 || die "Another deploy is already running"
  [[ -f "$ENV_FILE" ]] || die "Missing $ENV_FILE"
  secret_mounts   # aborts here if a referenced key file is missing
  for c in "$DB" "$REDIS"; do running "$c" || die "Container $c is not running"; done
  [[ -z "$(git -C "$REPO_DIR" status --porcelain --untracked-files=no)" ]] \
    || die "Server repo has local changes to tracked files — commit or discard them first:
$(git -C "$REPO_DIR" status --short --untracked-files=no)"
  local free_gb; free_gb="$(df -BG --output=avail / | tail -1 | tr -dc '0-9')"
  (( free_gb >= MIN_FREE_GB )) || die "Only ${free_gb}G free on / (need ${MIN_FREE_GB}G)"
  ok "Lock acquired, repo clean, ${free_gb}G free"

  step "Fetching $BRANCH"
  git -C "$REPO_DIR" fetch --quiet origin "$BRANCH"
  local target running
  target="$(git -C "$REPO_DIR" rev-parse --short "origin/$BRANCH")"
  running="$(running_commit)"
  echo "Running: $running   Target: $target"
  if [[ "$running" == "$target" && $force -eq 0 ]]; then
    ok "Already running $target — nothing to do (use --force to redeploy)"
    return 0
  fi

  cmd_backup

  step "Building $IMAGE:$target from origin/$BRANCH (live API keeps running)"
  git -C "$REPO_DIR" log -1 --format='%h %s' "origin/$BRANCH"
  local ctx; ctx="$(mktemp -d /tmp/gh-build.XXXXXX)"
  git -C "$REPO_DIR" archive "origin/$BRANCH" backend | tar -x -C "$ctx"
  docker build -q --label "$COMMIT_LABEL=$target" -t "$IMAGE:$target" "$ctx/backend" >/dev/null \
    || { rm -rf "$ctx"; die "docker build failed — production not touched"; }
  rm -rf "$ctx"
  ok "Built $IMAGE:$target"

  step "Smoke test: import the app and load secrets"
  secret_mounts
  docker run --rm --network "$NETWORK" "${SECRET_MOUNTS[@]}" --env-file "$ENV_FILE" --entrypoint python "$IMAGE:$target" \
    -c 'import app.main, os
from app.config import get_settings
s = get_settings()
print("import OK, production =", s.is_production)
fb = s.firebase_credentials_json
if fb and not fb.strip().startswith("{"):
    assert os.path.isfile(fb), "Firebase key file missing in container: " + fb
    import json; json.load(open(fb))
    print("Firebase key present:", fb)
from app.services.notification_service import _ensure_firebase_initialized
assert _ensure_firebase_initialized(), "Firebase Admin SDK failed to initialise"
print("Firebase Admin SDK initialised")' \
    || die "Smoke test failed — production not touched"

  rehearse_migrations "$IMAGE:$target"

  if (( dry )); then
    ok "Dry run complete: $target builds, imports and migrates cleanly. Live API was not touched."
    return 0
  fi

  step "Updating server checkout to $target"
  git -C "$REPO_DIR" checkout --quiet "$BRANCH"
  git -C "$REPO_DIR" pull --quiet --ff-only origin "$BRANCH"

  step "Swapping API container"
  if exists "$API_PREV"; then docker rm -f "$API_PREV" >/dev/null; fi
  local started; started=$(date +%s)
  if exists "$API"; then
    docker update --restart=no "$API" >/dev/null
    docker stop "$API" >/dev/null
    docker rename "$API" "$API_PREV"
  fi
  run_api "$IMAGE:$target"

  if wait_healthy; then
    ok "Healthy after $(( $(date +%s) - started ))s: $(curl -s -m 5 "$HEALTH_URL")"
  else
    warn "New API did not become healthy within ${HEALTH_TIMEOUT}s — last log lines:"
    docker logs --tail 40 "$API" 2>&1 | grep -v 'sqlalchemy.engine' || true
    auto_rollback "$target"
    die "Deploy of $target FAILED and was rolled back."
  fi

  docker tag "$IMAGE:$target" "$IMAGE:latest"
  echo "DB migration now: $(psql_q 'select version_num from alembic_version')"
  if docker exec "$API" celery -A app.tasks.celery_app inspect ping -t 10 >/dev/null 2>&1; then
    ok "Celery worker online"
  else
    warn "Celery worker did not answer ping yet — check: docker logs $API | grep celery"
  fi

  step "Pruning old images (keeping $KEEP_IMAGES newest + anything in use)"
  local in_use; in_use="$(docker ps -a --format '{{.Image}}' | sort -u)"
  docker images "$IMAGE" --format '{{.CreatedAt}}\t{{.Repository}}:{{.Tag}}' \
    | grep -vE ':(latest|<none>|new|rollback-.*)$' | sort -r | tail -n +"$((KEEP_IMAGES + 1))" | cut -f2 \
    | while read -r img; do
        grep -qxF "$img" <<<"$in_use" || docker rmi "$img" >/dev/null 2>&1 || true
      done
  docker image prune -f >/dev/null

  ok "Deployed $target. Previous container kept as $API_PREV (run '$SELF rollback' if needed)."
}

auto_rollback() {
  local failed="$1"
  step "Rolling back"
  docker update --restart=no "$API" >/dev/null 2>&1 || true
  docker stop "$API" >/dev/null 2>&1 || true
  docker rm -f "$API-failed" >/dev/null 2>&1 || true
  docker rename "$API" "$API-failed" 2>/dev/null || true
  if exists "$API_PREV"; then
    docker rename "$API_PREV" "$API"
    docker update --restart=always "$API" >/dev/null
    docker start "$API" >/dev/null
    if wait_healthy; then ok "Previous version is back and healthy"; else warn "Previous version is NOT healthy — investigate now"; fi
  else
    warn "No previous container to roll back to"
  fi
  warn "Failed container kept as $API-failed for debugging (docker logs $API-failed)"
  warn "DB migration version is now: $(psql_q 'select version_num from alembic_version'). If $failed's migrations ran but the app failed, the old code usually still works (migrations are additive); otherwise restore $LAST_DUMP."
}

cmd_rollback() {
  exec 9>/tmp/golden-hour-deploy.lock
  flock -n 9 || die "A deploy is running"
  exists "$API_PREV" || die "No $API_PREV container to roll back to"
  step "Rolling back to $API_PREV"
  warn "Database schema is NOT rolled back (now at $(psql_q 'select version_num from alembic_version'))."
  docker update --restart=no "$API" >/dev/null
  docker stop "$API" >/dev/null
  docker rename "$API" "$API-rolledback-$(date +%Y%m%d-%H%M%S)"
  docker rename "$API_PREV" "$API"
  docker update --restart=always "$API" >/dev/null
  docker start "$API" >/dev/null
  wait_healthy && ok "Rolled back: $(curl -s -m 5 "$HEALTH_URL")" || die "Rolled-back API is not healthy"
}

LAST_DUMP=""
SELF="${GH_DEPLOY_ORIG:-$0}"
case "${1:-}" in
  deploy)   shift; cmd_deploy "$@" ;;
  status)   cmd_status ;;
  rollback) cmd_rollback ;;
  backup)   cmd_backup ;;
  *) sed -n '2,13p' "$SELF"; exit 1 ;;
esac
