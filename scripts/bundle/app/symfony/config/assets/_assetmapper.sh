#!/bin/bash

#set -euo pipefail
# ----------------------------------------------------------------------------------------------------------------------
# Scripts - Bundle - App - Symfony - Config - Assets - AssetMapper       https://symfony.com/doc/current/deployment.html
# ----------------------------------------------------------------------------------------------------------------------

# >>>> App
if [ -d app ]; then
  (
    cd app || return
    if [ -f bin/console ]; then

      # ----------------------------------------------------------------------------------------------------------------
      # H) Other Things - Webpack Encore or AssetMapper
      # ----------------------------------------------------------------------------------------------------------------
      echo ">>>> PHP - Symfony Framework - Deployment - H) Other Things - Webpack Encore or AssetMapper"
      echo

      # >>>> NPM : Create package.json, then install once
      # The lockfile npm writes is package-lock.json; the old `package.lock` test never matched, so this block
      # re-ran on every deploy. `npm init -y` now comes first, and only when there is no package.json to keep.
      if [ ! -f package.json ]; then
        npm init -y
        echo
      fi

      if [ ! -f package-lock.json ]; then
        npm install
        npx update-browserslist-db@latest
        echo
      fi

      # >>>> TailwindBundle                                https://symfony.com/bundles/TailwindBundle/current/index.html
      if [ "${ENVIRONMENT_NAME}" == "prod" ]; then
        echo '--> TailwindBundle : Building'
        echo
        symfony console tailwind:build --minify
        echo

      else

        echo '--> NPM : Update browserslist-db'
        echo

        # >>>> NPM : Update browserslist-db
        npx -y update-browserslist-db@latest
        echo

        echo '--> TailwindBundle : Building'
        echo

        # >>>> Tailwind
        symfony console tailwind:build -v
        echo

      fi

      # >>>> AssetMapper
      echo '--> AssetMapper : Compiling'
      echo

      symfony console asset-map:compile
      echo

    else
      echo "[ ERROR ] There is not a command : app/bin/console"
      setExit
    fi
  )
fi
