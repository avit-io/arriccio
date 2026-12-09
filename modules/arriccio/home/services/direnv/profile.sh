# `use profile`, for a project's .envrc: one line in place of two.
#
# Enters the project's Guix profile (manifest.scm), then has the profile's own reader,
# envrc-fragments, say which fragments to read. Of arriccio it knows these two names only.
use_profile() {
  local before="$PATH"
  use guix -m "${1:-manifest.scm}"
  # `use guix` says nothing if guix shell fails: we say it here.
  if [ "$PATH" = "$before" ]; then
    log_error "use profile: guix shell did not give a profile"
    return 1
  fi
  if has envrc-fragments; then eval "$(envrc-fragments)"; fi
}
