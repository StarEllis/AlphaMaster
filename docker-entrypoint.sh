#!/bin/sh
set -eu

mkdir -p data checkpoints strategies logs runtime

if [ ! -f runtime/web_settings.json ]; then
    cp docker/default-settings.json runtime/web_settings.json
fi

ln -sfn runtime/web_settings.json web_settings.json

exec "$@"
