#!/bin/sh
set -eu

mkdir -p /run/renderd /var/cache/renderd/tiles
chown -R www-data:www-data /run/renderd /var/cache/renderd

PLUGIN_DIR="$(find /usr -type f -name postgis.input -printf '%h\n' | head -n 1)"

if [ -z "$PLUGIN_DIR" ]; then
  echo "Could not find Mapnik postgis.input plugin" >&2
  exit 1
fi

sed "s#__MAPNIK_PLUGINS__#${PLUGIN_DIR}#g" \
  /etc/renderd.conf.template > /etc/renderd.conf

export PGHOST="${PGHOST:-db}"
export PGUSER="${PGUSER:-postgres}"
export PGDATABASE="${PGDATABASE:-gis}"

renderd -f -c /etc/renderd.conf &
exec apache2ctl -DFOREGROUND
