#!/bin/zsh

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
LOG_DIR="$ROOT_DIR/.run/logs"
PID_DIR="$ROOT_DIR/.run/pids"
ROUTER_DIR="$ROOT_DIR/router"
SUPERGRAPH_FILE="$ROUTER_DIR/supergraph.graphql"
ROVER_CONFIG="$ROUTER_DIR/rover-config.yaml"
ROUTER_CONFIG="$ROUTER_DIR/router.yaml"
BUILD_SERVICES="${BUILD_SERVICES:-1}"
REUSE_SUPERGRAPH="${REUSE_SUPERGRAPH:-0}"
WAIT_FOR_SUBGRAPHS="${WAIT_FOR_SUBGRAPHS:-1}"
STARTING=0
STARTED_THIS_RUN=()

mkdir -p "$LOG_DIR" "$PID_DIR"

SERVICE_NAMES=(products accounts reviews inventory)
ALL_COMPONENTS=(products accounts reviews inventory router)
STOP_ORDER=(router inventory reviews accounts products)

typeset -A SERVICE_DIRS=(
  [products]="$ROOT_DIR/products"
  [accounts]="$ROOT_DIR/accounts"
  [reviews]="$ROOT_DIR/reviews"
  [inventory]="$ROOT_DIR/inventory"
)

typeset -A SERVICE_PORTS=(
  [products]=8081
  [accounts]=8082
  [reviews]=8083
  [inventory]=8084
)

typeset -A SERVICE_PATHS=(
  [products]=/products/graphql
  [accounts]=/accounts/graphql
  [reviews]=/reviews/graphql
  [inventory]=/inventory/graphql
)

log() {
  print -P "%F{cyan}==>%f $*"
}

warn() {
  print -P "%F{yellow}Warning:%f $*"
}

cleanup_started_this_run() {
  local name
  local started_name

  (( ${#STARTED_THIS_RUN[@]} == 0 )) && return 0

  for name in "${STOP_ORDER[@]}"; do
    for started_name in "${STARTED_THIS_RUN[@]}"; do
      if [[ "$started_name" == "$name" ]]; then
        stop_component "$name" >/dev/null 2>&1 || true
        break
      fi
    done
  done
}

fail() {
  print -P "%F{red}Error:%f $*" >&2
  if [[ "$STARTING" == "1" ]]; then
    warn "Start failed; stopping anything started during this run"
    cleanup_started_this_run
  fi
  exit 1
}

usage() {
  cat <<'EOF'
Usage:
  ./manage-stack.sh start [all|products|accounts|reviews|inventory|router ...]
  ./manage-stack.sh stop [all|products|accounts|reviews|inventory|router ...]
  ./manage-stack.sh restart [all|products|accounts|reviews|inventory|router ...]
  ./manage-stack.sh status [all|products|accounts|reviews|inventory|router ...]

Environment variables:
  BUILD_SERVICES=1      Build selected services before starting them (default: 1)
  REUSE_SUPERGRAPH=0    Reuse router/supergraph.graphql instead of recomposing (default: 0)
  WAIT_FOR_SUBGRAPHS=1  Wait for subgraphs before composing/starting router (default: 1)
EOF
}

require_command() {
  command -v "$1" >/dev/null 2>&1 || fail "Required command '$1' was not found in PATH."
}

find_router_binary() {
  if command -v apollo-router >/dev/null 2>&1; then
    print -- "apollo-router"
  elif command -v router >/dev/null 2>&1; then
    print -- "router"
  else
    return 1
  fi
}

pid_file() {
  print -- "$PID_DIR/$1.pid"
}

log_file() {
  print -- "$LOG_DIR/$1.log"
}

service_url() {
  local name="$1"
  print -- "http://127.0.0.1:${SERVICE_PORTS[$name]}${SERVICE_PATHS[$name]}"
}

router_graphql_url() {
  print -- "http://127.0.0.1:4000/"
}

router_health_url() {
  print -- "http://127.0.0.1:8090/health"
}

validate_component() {
  case "$1" in
    products|accounts|reviews|inventory|router|all) ;;
    *) fail "Unknown component '$1'" ;;
  esac
}

resolve_targets() {
  local requested
  local name
  local -a input=("$@")
  local -a resolved=()
  typeset -A wanted=()

  if (( ${#input[@]} == 0 )); then
    reply=("${ALL_COMPONENTS[@]}")
    return 0
  fi

  if (( ${#input[@]} == 1 )) && [[ "${input[1]}" == "all" ]]; then
    reply=("${ALL_COMPONENTS[@]}")
    return 0
  fi

  for requested in "${input[@]}"; do
    validate_component "$requested"
    if [[ "$requested" == "all" ]]; then
      reply=("${ALL_COMPONENTS[@]}")
      return 0
    fi
    wanted[$requested]=1
  done

  for name in "${ALL_COMPONENTS[@]}"; do
    if [[ -n "${wanted[$name]:-}" ]]; then
      resolved+=("$name")
    fi
  done

  reply=("${resolved[@]}")
}

get_running_pid() {
  local name="$1"
  local file
  local pid

  file="$(pid_file "$name")"
  [[ -f "$file" ]] || return 1

  pid="$(<"$file")"
  if [[ -z "$pid" ]]; then
    rm -f "$file"
    return 1
  fi

  if kill -0 "$pid" >/dev/null 2>&1; then
    print -- "$pid"
    return 0
  fi

  rm -f "$file"
  return 1
}

wait_for_graphql() {
  local name="$1"
  local url="$2"
  local attempts=45
  local payload='{"query":"query { __typename }"}'
  local i

  for (( i = 1; i <= attempts; i++ )); do
    if curl --silent --show-error --fail \
      -H 'Content-Type: application/json' \
      -d "$payload" \
      "$url" >/dev/null 2>&1; then
      log "$name is ready at $url"
      return 0
    fi
    sleep 2
  done

  fail "$name did not become ready at $url within $(( attempts * 2 )) seconds. Check $(log_file "$name")"
}

wait_for_router() {
  local attempts=45
  local i
  local health_url

  health_url="$(router_health_url)"

  for (( i = 1; i <= attempts; i++ )); do
    if curl --silent --show-error --fail "$health_url" >/dev/null 2>&1; then
      log "router is ready at $(router_graphql_url)"
      return 0
    fi
    sleep 2
  done

  fail "router did not become ready at $health_url within $(( attempts * 2 )) seconds. Check $(log_file router)"
}

build_service() {
  local name="$1"
  local dir="${SERVICE_DIRS[$name]}"

  [[ "$BUILD_SERVICES" == "1" ]] || return 0

  log "Building $name"
  (
    cd "$dir"
    ./gradlew --no-daemon clean bootJar
  ) >"$(log_file "$name-build")" 2>&1 || {
    cat "$(log_file "$name-build")"
    fail "Build failed for $name"
  }
}

start_service() {
  local name="$1"
  local dir="${SERVICE_DIRS[$name]}"
  local jar
  local pid

  if pid="$(get_running_pid "$name")"; then
    warn "$name is already running with pid $pid"
    return 0
  fi

  jar="$(find "$dir/build/libs" -maxdepth 1 -type f -name '*.jar' ! -name '*-plain.jar' -print | head -n 1)"
  [[ -n "$jar" ]] || fail "No bootJar artifact found for $name in $dir/build/libs"

  log "Starting $name from $(basename "$jar")"
  (
    cd "$dir"
    exec java -jar "$jar"
  ) >"$(log_file "$name")" 2>&1 &
  pid=$!
  print -- "$pid" > "$(pid_file "$name")"
  STARTED_THIS_RUN+=("$name")
}

ensure_subgraphs_ready() {
  local name
  for name in "${SERVICE_NAMES[@]}"; do
    wait_for_graphql "$name" "$(service_url "$name")"
  done
}

compose_supergraph() {
  local tmp_file="$SUPERGRAPH_FILE.tmp"

  if [[ "$REUSE_SUPERGRAPH" == "1" ]]; then
    [[ -f "$SUPERGRAPH_FILE" ]] || fail "REUSE_SUPERGRAPH=1 was set but $SUPERGRAPH_FILE does not exist"
    warn "Reusing existing $SUPERGRAPH_FILE"
    return 0
  fi

  require_command rover
  [[ -f "$ROVER_CONFIG" ]] || fail "Missing $ROVER_CONFIG"

  log "Generating local supergraph from $ROVER_CONFIG"
  (
    cd "$ROUTER_DIR"
    APOLLO_ELV2_LICENSE=accept rover supergraph compose --config "$ROVER_CONFIG" > "$tmp_file"
  ) >"$(log_file rover-compose)" 2>&1 || {
    cat "$(log_file rover-compose)"
    rm -f "$tmp_file"
    fail "Supergraph composition failed"
  }

  mv "$tmp_file" "$SUPERGRAPH_FILE"
  log "Wrote $SUPERGRAPH_FILE"
}

start_router() {
  local router_bin
  local pid

  if pid="$(get_running_pid router)"; then
    warn "router is already running with pid $pid"
    return 0
  fi

  router_bin="$(find_router_binary)" || fail "Apollo Router binary not found. Install 'apollo-router' or 'router'."
  [[ -f "$SUPERGRAPH_FILE" ]] || fail "Missing $SUPERGRAPH_FILE"
  [[ -f "$ROUTER_CONFIG" ]] || fail "Missing $ROUTER_CONFIG"

  log "Starting router using $router_bin"
  (
    cd "$ROUTER_DIR"
    exec "$router_bin" --supergraph "$SUPERGRAPH_FILE" --config "$ROUTER_CONFIG"
  ) >"$(log_file router)" 2>&1 &
  pid=$!
  print -- "$pid" > "$(pid_file router)"
  STARTED_THIS_RUN+=(router)
}

stop_component() {
  local name="$1"
  local pid
  local file
  local i

  file="$(pid_file "$name")"
  if ! pid="$(get_running_pid "$name")"; then
    rm -f "$file"
    warn "$name is not running"
    return 0
  fi

  log "Stopping $name (pid $pid)"
  kill "$pid" >/dev/null 2>&1 || true

  for (( i = 1; i <= 10; i++ )); do
    if ! kill -0 "$pid" >/dev/null 2>&1; then
      break
    fi
    sleep 1
  done

  if kill -0 "$pid" >/dev/null 2>&1; then
    warn "Force killing $name (pid $pid)"
    kill -9 "$pid" >/dev/null 2>&1 || true
  fi

  wait "$pid" >/dev/null 2>&1 || true
  rm -f "$file"
}

show_status() {
  local name="$1"
  local pid

  if pid="$(get_running_pid "$name")"; then
    if [[ "$name" == "router" ]]; then
      print -- "$name: running (pid $pid) -> $(router_graphql_url)"
    else
      print -- "$name: running (pid $pid) -> $(service_url "$name")"
    fi
  else
    print -- "$name: stopped"
  fi
}

command_start() {
  local name
  local -a targets=("$@")
  local -a services_to_start=()
  local router_requested=0

  require_command curl

  for name in "${targets[@]}"; do
    if [[ "$name" == "router" ]]; then
      router_requested=1
    else
      services_to_start+=("$name")
    fi
  done

  STARTING=1
  STARTED_THIS_RUN=()

  if (( ${#services_to_start[@]} > 0 )); then
    require_command java
    for name in "${services_to_start[@]}"; do
      build_service "$name"
    done
    for name in "${services_to_start[@]}"; do
      start_service "$name"
    done
    for name in "${services_to_start[@]}"; do
      wait_for_graphql "$name" "$(service_url "$name")"
    done
  fi

  if (( router_requested == 1 )); then
    if [[ "$WAIT_FOR_SUBGRAPHS" == "1" ]]; then
      ensure_subgraphs_ready
    else
      warn "Skipping subgraph readiness checks because WAIT_FOR_SUBGRAPHS=$WAIT_FOR_SUBGRAPHS"
    fi
    compose_supergraph
    start_router
    wait_for_router
  fi

  STARTING=0
  log "Requested components started"
}

command_stop() {
  local name
  local -a targets=("$@")

  for name in "${STOP_ORDER[@]}"; do
    if (( ${targets[(Ie)$name]} > 0 )); then
      stop_component "$name"
    fi
  done
}

command_status() {
  local name
  local -a targets=("$@")

  for name in "${ALL_COMPONENTS[@]}"; do
    if (( ${targets[(Ie)$name]} > 0 )); then
      show_status "$name"
    fi
  done
}

main() {
  local action="${1:-status}"
  shift || true

  resolve_targets "$@"
  local -a targets=("${reply[@]}")

  case "$action" in
    start)
      command_start "${targets[@]}"
      ;;
    stop)
      command_stop "${targets[@]}"
      ;;
    restart)
      command_stop "${targets[@]}"
      command_start "${targets[@]}"
      ;;
    status)
      command_status "${targets[@]}"
      ;;
    help|-h|--help)
      usage
      ;;
    *)
      usage
      fail "Unknown action '$action'"
      ;;
  esac
}

main "$@"


