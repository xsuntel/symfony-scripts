#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Bundle - App - Symfony - Config - Assets - Webpack   https://symfony.com/doc/current/frontend/encore/index.html
# ----------------------------------------------------------------------------------------------------------------------
# Webpack Encore build — the opt-in ALTERNATIVE to _assetmapper.sh (the project default). Source one or the other,
# never both. Until 2026-12-13 this file was a copy of _assetmapper.sh that ran `asset-map:compile` under an Encore label.
#
# Encore owns the whole front-end pipeline: Tailwind goes through PostCSS inside webpack, so neither
# `tailwind:build` (TailwindBundle) nor `asset-map:compile` (AssetMapper) runs here. The `dev` / `build` npm scripts
# come from the symfony/webpack-encore-bundle recipe.

# >>>> App
if [ -d app ]; then
  (
    cd app || return
    if [ -f bin/console ]; then

      # ----------------------------------------------------------------------------------------------------------------
      # H) Other Things - Webpack Encore
      # ----------------------------------------------------------------------------------------------------------------
      echo ">>>> PHP - Symfony Framework - Deployment - H) Other Things - Webpack Encore"
      echo

      # >>>> Encore must already be installed — generating a bare package.json here would build nothing.
      if [ ! -f package.json ] || [ ! -f webpack.config.js ]; then
        echo "[ ERROR ] Webpack Encore is not set up in app/ (package.json / webpack.config.js missing)"
        echo "          Install it first : composer require symfony/webpack-encore-bundle"
        setExit
      fi

      # >>>> NPM : Dependencies — `npm ci` reproduces package-lock.json exactly; `npm install` only creates it once.
      if [ -f package-lock.json ]; then
        npm ci
      else
        npm install
      fi
      echo

      # >>>> Webpack Encore : Build
      if [ "${ENVIRONMENT_NAME}" == "prod" ]; then
        echo '--> Webpack Encore : Building (production)'
        echo
        npm run build
      else
        echo '--> Webpack Encore : Building (development)'
        echo
        npm run dev
      fi
      echo

    else
      echo "[ ERROR ] There is not a command : app/bin/console"
      setExit
    fi
  )
fi
