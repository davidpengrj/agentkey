agentkey_detect_platform() {
  _agentkey_os=$(uname -s)
  _agentkey_arch=$(uname -m)

  case "$_agentkey_os:$_agentkey_arch" in
    Darwin:arm64|Darwin:aarch64) AGENTKEY_PLATFORM="darwin-arm64" ;;
    Darwin:x86_64|Darwin:amd64) AGENTKEY_PLATFORM="darwin-x64" ;;
    Linux:arm64|Linux:aarch64) AGENTKEY_PLATFORM="linux-arm64" ;;
    Linux:x86_64|Linux:amd64) AGENTKEY_PLATFORM="linux-x64" ;;
    *)
      echo "Unsupported platform: $_agentkey_os $_agentkey_arch" >&2
      return 1
      ;;
  esac
}

agentkey_export_file_env() {
  _agentkey_env_data=$1
  _agentkey_old_ifs=$IFS
  IFS='
'
  for _agentkey_line in $_agentkey_env_data; do
    case "$_agentkey_line" in
      ""|\#*) continue ;;
      *=*) ;;
      *)
        echo "Ignoring malformed secret line: $_agentkey_line" >&2
        continue
        ;;
    esac

    _agentkey_key=${_agentkey_line%%=*}
    _agentkey_value=${_agentkey_line#*=}

    if ! printf '%s' "$_agentkey_key" | grep -Eq '^[A-Za-z_][A-Za-z0-9_]*$'; then
      echo "Ignoring invalid environment variable name: $_agentkey_key" >&2
      continue
    fi

    export "$_agentkey_key=$_agentkey_value"
  done
  IFS=$_agentkey_old_ifs
  unset _agentkey_env_data _agentkey_old_ifs _agentkey_line _agentkey_key _agentkey_value
}

agentkey_load_vault() {
  [ "${AGENTKEY_NO_UNLOCK:-}" = "1" ] && return 0

  _agentkey_vault="$CODEX_PORTABLE_ROOT/secrets/secrets.env.age"
  [ -f "$_agentkey_vault" ] || return 0

  _agentkey_age="$CODEX_PORTABLE_ROOT/bin/$AGENTKEY_PLATFORM/age"
  if [ ! -x "$_agentkey_age" ]; then
    echo "Encrypted secrets vault exists, but age is missing: $_agentkey_age" >&2
    return 1
  fi

  echo "Unlocking AgentKey secrets vault..." >&2
  _agentkey_plain=$("$_agentkey_age" -d "$_agentkey_vault") || return 1
  agentkey_export_file_env "$_agentkey_plain"
  unset _agentkey_plain _agentkey_vault _agentkey_age
}

agentkey_apply_default_profile() {
  [ -n "${AGENTKEY_CODEX_PROFILE:-}" ] || return 1

  _agentkey_seen_profile=0
  for _agentkey_arg in "$@"; do
    case "$_agentkey_arg" in
      -p|--profile|--profile=*|--profile-v2|--profile-v2=*)
        _agentkey_seen_profile=1
        break
        ;;
    esac
  done
  unset _agentkey_arg

  [ "$_agentkey_seen_profile" -eq 0 ] || return 1
  unset _agentkey_seen_profile
  return 0
}

agentkey_has_sqlite_home_arg() {
  for _agentkey_arg in "$@"; do
    case "$_agentkey_arg" in
      sqlite_home=*|*sqlite_home=*)
        unset _agentkey_arg
        return 0
        ;;
    esac
  done
  unset _agentkey_arg
  return 1
}

agentkey_has_model_arg() {
  for _agentkey_arg in "$@"; do
    case "$_agentkey_arg" in
      -m|--model|--model=*|model=*|*model=*)
        unset _agentkey_arg
        return 0
        ;;
    esac
  done
  unset _agentkey_arg
  return 1
}

agentkey_sqlite_home() {
  if [ -n "${AGENTKEY_SQLITE_HOME:-}" ]; then
    printf '%s\n' "$AGENTKEY_SQLITE_HOME"
    return 0
  fi

  if [ -n "${HOME:-}" ]; then
    printf '%s\n' "$HOME/.agentkey/codex-sqlite"
    return 0
  fi

  printf '%s\n' "${TMPDIR:-/tmp}/agentkey-codex-sqlite"
}

agentkey_profile_from_args() {
  _agentkey_expect_profile=0
  for _agentkey_arg in "$@"; do
    if [ "$_agentkey_expect_profile" -eq 1 ]; then
      printf '%s\n' "$_agentkey_arg"
      unset _agentkey_arg _agentkey_expect_profile
      return 0
    fi
    case "$_agentkey_arg" in
      -p|--profile)
        _agentkey_expect_profile=1
        ;;
      --profile=*)
        printf '%s\n' "${_agentkey_arg#--profile=}"
        unset _agentkey_arg _agentkey_expect_profile
        return 0
        ;;
    esac
  done
  unset _agentkey_arg _agentkey_expect_profile
  return 1
}

agentkey_active_provider() {
  printf '%s\n' "${AGENTKEY_PROVIDER:-deepseek}"
}

agentkey_provider_env_defaults() {
  if [ -z "${AGENTKEY_API_KEY:-}" ] && [ -n "${DEEPSEEK_API_KEY:-}" ]; then
    AGENTKEY_API_KEY=$DEEPSEEK_API_KEY
    export AGENTKEY_API_KEY
  fi
  if [ -z "${AGENTKEY_API_BASE_URL:-}" ] && [ -n "${DEEPSEEK_BASE_URL:-}" ]; then
    AGENTKEY_API_BASE_URL=$DEEPSEEK_BASE_URL
    export AGENTKEY_API_BASE_URL
  fi
  if [ -z "${AGENTKEY_MODEL:-}" ] && [ -n "${DEEPSEEK_MODEL:-}" ]; then
    AGENTKEY_MODEL=$DEEPSEEK_MODEL
    export AGENTKEY_MODEL
  fi
  if [ -z "${AGENTKEY_PROVIDER:-}" ]; then
    AGENTKEY_PROVIDER=deepseek
    export AGENTKEY_PROVIDER
  fi
  if [ -z "${AGENTKEY_API_BASE_URL:-}" ]; then
    AGENTKEY_API_BASE_URL=https://api.deepseek.com/v1
    export AGENTKEY_API_BASE_URL
  fi
  if [ -z "${AGENTKEY_MODEL:-}" ]; then
    AGENTKEY_MODEL=deepseek-v4-flash
    export AGENTKEY_MODEL
  fi
}

agentkey_start_responses_gateway() {
  agentkey_provider_env_defaults

  if [ -z "${AGENTKEY_API_KEY:-}" ]; then
    echo "AGENTKEY_API_KEY is missing. Run ./start from the AgentKey USB root." >&2
    return 1
  fi

  if command -v python3 >/dev/null 2>&1; then
    _agentkey_python=python3
  elif command -v python >/dev/null 2>&1; then
    _agentkey_python=python
  else
    echo "Python 3 is required for the DeepSeek Responses proxy." >&2
    return 1
  fi

  _agentkey_port=${AGENTKEY_GATEWAY_PORT:-${AGENTKEY_DEEPSEEK_PROXY_PORT:-18787}}
  _agentkey_base="http://127.0.0.1:${_agentkey_port}"

  if curl -fsS "$_agentkey_base/health" >/dev/null 2>&1; then
    printf '%s\n' "$_agentkey_base"
    unset _agentkey_python _agentkey_port _agentkey_base
    return 0
  fi

  mkdir -p "$CODEX_PORTABLE_ROOT/home/.codex/log"
  AGENTKEY_PROVIDER="$AGENTKEY_PROVIDER" AGENTKEY_API_KEY="$AGENTKEY_API_KEY" \
    AGENTKEY_API_BASE_URL="$AGENTKEY_API_BASE_URL" AGENTKEY_MODEL="$AGENTKEY_MODEL" \
    "$_agentkey_python" "$CODEX_PORTABLE_ROOT/proxy/responses_gateway.py" \
      --host 127.0.0.1 --port "$_agentkey_port" \
      > "$CODEX_PORTABLE_ROOT/home/.codex/log/responses-gateway.log" 2>&1 &
  AGENTKEY_DEEPSEEK_PROXY_PID=$!
  export AGENTKEY_DEEPSEEK_PROXY_PID
  if [ -n "${AGENTKEY_DEEPSEEK_PROXY_PID_FILE:-}" ]; then
    printf '%s\n' "$AGENTKEY_DEEPSEEK_PROXY_PID" > "$AGENTKEY_DEEPSEEK_PROXY_PID_FILE"
  fi

  _agentkey_i=0
  while [ "$_agentkey_i" -lt 50 ]; do
    if curl -fsS "$_agentkey_base/health" >/dev/null 2>&1; then
      printf '%s\n' "$_agentkey_base"
      unset _agentkey_python _agentkey_port _agentkey_base _agentkey_i
      return 0
    fi
    sleep 0.1
    _agentkey_i=$(( _agentkey_i + 1 ))
  done

  echo "AgentKey provider gateway did not start. See $CODEX_PORTABLE_ROOT/home/.codex/log/responses-gateway.log" >&2
  return 1
}

agentkey_start_deepseek_proxy() {
  agentkey_start_responses_gateway
}
