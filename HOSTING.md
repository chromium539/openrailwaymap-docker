# Hosting

This repository contains a Docker Compose setup for serving raster tiles with
Apache, mod_tile, renderd, Mapnik, PostgreSQL/PostGIS, and osm2pgsql.

## Requirements

- Docker with Docker Compose
- An OSM `.osm.pbf` extract for the area you want to host
- Enough disk space for the PostGIS database and tile cache

## Quick Start

1. Copy the example environment file:

   ```sh
   cp .env.example .env
   ```

2. Put your extract at `data/data.osm.pbf`:

   ```sh
   mkdir -p data
   mv path/to/extract.osm.pbf data/data.osm.pbf
   ```

3. Prepare the database and styles:

   ```sh
   docker compose run --rm --build import
   ```

   This command starts PostgreSQL if needed, clears the rendered tile cache,
   builds the Mapnik XML files, imports `data/data.osm.pbf`, and creates the
   derived SQL objects used for rendering.

4. Run the tile server:

   ```sh
   docker compose up -d --build tiles
   ```

Tiles are available at:

- `http://127.0.0.1:8080/standard/{z}/{x}/{y}.png`
- `http://127.0.0.1:8080/standard-dark/{z}/{x}/{y}.png`

Set `TILE_PORT` in `.env` if port `8080` is already in use.

## Updating Data

For a fresh re-import with a new extract, replace `data/data.osm.pbf`, then run:

```sh
docker compose run --rm --build import
docker compose up -d --build tiles
```

The import command uses `osm2pgsql --create`, so it replaces the imported OSM
tables in the `gis` database. It also clears the rendered tile cache and
rebuilds the Mapnik XML files.

## Clearing the Tile Cache

After style changes, rerun the two-command flow:

```sh
docker compose run --rm --build import
docker compose up -d --build tiles
```

## Notes

- Generated files such as `*.xml`, `*.d`, `.env`, and OSM extracts are ignored
  and should not be committed.
