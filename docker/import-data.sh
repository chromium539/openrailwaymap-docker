#!/bin/sh
set -eu

# Clear rendered tiles, build Mapnik XML files, import OSM data, and build the
# derived database objects used by the styles.
# See HOSTING.md for the full Docker workflow.

: "${OSM2PGSQL_CACHE:=512}"
: "${OSM2PGSQL_NUMPROC:=1}"
: "${OSM2PGSQL_DATAFILE:=data.osm.pbf}"

if [ ! -f "$OSM2PGSQL_DATAFILE" ]; then
  echo "OSM data file not found: $OSM2PGSQL_DATAFILE" >&2
  exit 1
fi

if [ -d /var/cache/renderd/tiles ]; then
  echo "Clearing rendered tile cache"
  find /var/cache/renderd/tiles -mindepth 1 -delete
fi

echo "Building Mapnik XML files"
make

i=1
MAXCOUNT=60
echo "Waiting for PostgreSQL to be running"
while [ "$i" -le "$MAXCOUNT" ]
do
  pg_isready -q && echo "PostgreSQL running" && break
  sleep 2
  i=$((i+1))
done
test "$i" -gt "$MAXCOUNT" && echo "Timeout while waiting for PostgreSQL to be running" && exit 1

psql -c "SELECT 1 FROM pg_database WHERE datname = 'gis';" | grep -q 1 || createdb gis
psql -d gis -c 'CREATE EXTENSION IF NOT EXISTS postgis;'
psql -d gis -c 'CREATE EXTENSION IF NOT EXISTS hstore;'

osmium tags-filter \
  -o filtered.osm.pbf \
  "$OSM2PGSQL_DATAFILE" \
  nwr/railway \
  nwr/disused:railway \
  nwr/abandoned:railway \
  nwr/razed:railway \
  nwr/construction:railway \
  nwr/proposed:railway \
  n/public_transport=stop_position \
  nwr/public_transport=platform \
  r/route=train \
  r/route=tram \
  r/route=light_rail \
  r/route=subway

osm2pgsql \
  --create \
  --database gis \
  --hstore \
  --slim \
  --merc \
  --style setup/openstreetmap-carto.style \
  --tag-transform setup/openstreetmap-carto.lua \
  --multi-geometry \
  --cache "$OSM2PGSQL_CACHE" \
  --number-processes "$OSM2PGSQL_NUMPROC" \
  filtered.osm.pbf

psql -d gis -f sql/osm_carto_views.sql
psql -d gis -f sql/functions.sql
psql -d gis -f sql/get_station_importance.sql
