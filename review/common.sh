# shellcheck shell=bash disable=SC2154 # "here" is set by the script that reads this one
# Sourced by the other scripts.
# PROJECT: the project as it is on its main branch: its settings, rules and review skills are read there, never from the change.
# BRANCH: that branch.
BRANCH=${BRANCH:-main}
export STATUS=${STATUS:-Claude approval}
project_config() { bash "$here/config.sh" "$PROJECT"; }

# A private project can only be fetched with the workflow's token. Given through the environment, so it is in no command line and no file.
fetch() { # <checkout> <what>...
  local repo=$1; shift
  if [ -n "${GH_TOKEN:-}" ]; then
    GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=http.https://github.com/.extraheader \
      GIT_CONFIG_VALUE_0="AUTHORIZATION: basic $(printf 'x-access-token:%s' "$GH_TOKEN" | base64 -w0)" git -C "$repo" fetch -q origin "$@"
  else
    git -C "$repo" fetch -q origin "$@"
  fi
}
