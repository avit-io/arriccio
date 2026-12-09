# `use profile`, for a project's .envrc.
#
# Enters the project's Guix profile, as `use guix` does, then reads the fragments the profile
# holds: every file in the directories of ENVRC_PATH. They are read from the project's
# directory, so that a fragment can say `layout go` or name $PWD.
use_profile() {
  use guix "$@"
  local directory fragment
  local IFS=:
  for directory in ${ENVRC_PATH:-}; do
    for fragment in "$directory"/*; do
      if [ -f "$fragment" ]; then
        watch_file "$fragment"
        # shellcheck disable=SC1090
        source "$fragment"
      fi
    done
  done
}
