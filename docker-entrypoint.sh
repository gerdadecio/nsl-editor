#!/bin/sh
#
# Runtime entrypoint for the NSL Editor container.
#
# The image is shared by every shard and by test/staging/prod. APP_NAME, set
# by the ECS task definition, selects the per-shard configuration on EFS:
#
#   /efs/config/<APP_NAME>/editor-r7-config.rb
#   /efs/config/<APP_NAME>/editor-database.yml
#   /efs/config/<APP_NAME>/editor.env          (optional)
#
# The app reads $HOME/.nsl by default (config/environments/production.rb and
# config/database.yml), so link it at the EFS directory.

set -eu

: "${APP_NAME:?APP_NAME must be set by the task definition}"

config_dir="${EDITOR_CONFIG_ROOT:-/efs/config}/${APP_NAME}"

if [ ! -d "$config_dir" ]; then
  echo "editor-entrypoint: config directory not found: $config_dir" >&2
  echo "editor-entrypoint: expected editor-r7-config.rb and editor-database.yml" >&2
  exit 1
fi

# SECRET_KEY_BASE and RAILS_MASTER_KEY live here rather than in the image.
if [ -f "$config_dir/editor.env" ]; then
  set -a
  # shellcheck disable=SC1090
  . "$config_dir/editor.env"
  set +a
fi

ln -sfn "$config_dir" "${HOME:-/root}/.nsl"

echo "editor-entrypoint: APP_NAME=$APP_NAME config=$config_dir port=${PORT:-3000}"

exec bundle exec rails server -b 0.0.0.0 -p "${PORT:-3000}" -e production
