# Functions shared by the scripts of the action.

fail() {
  echo "::error::$1"
  exit 1
}

# Runs a command up to four times.
retry() {
  local delay
  for delay in 10 30 60; do
    "$@" && return 0
    echo "Failed, trying again in $delay seconds." >&2
    sleep "$delay"
  done
  "$@"
}
