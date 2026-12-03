#!/bin/sh
# Build the app from src/ into index.html (the page body, also published as a claude.ai artifact)
# and into docs/ (the installable offline app served by GitHub Pages).
#   src/page.html   markup and styles
#   src/catalog.js  skills, passport, breeds (plain data)
#   src/anim.js, src/anim-steps.js, src/anim-more.js  step animations (also bundled into the iPhone app as ios/PocketTrainer/anim.html)
#   src/voice.js    the voice guide (clips in voice/, made by tools/voice/prerender.mjs)
#   src/app.js      the app
set -e
cd "$(dirname "$0")"
node -e 'new Function(["catalog","voice","anim","anim-steps","anim-more","app"].map(f=>require("fs").readFileSync("src/"+f+".js","utf8")).join("\n"))' # syntax check
{
  cat src/page.html
  printf '<script>\n'
  cat src/catalog.js
  printf '\n'
  cat src/voice.js src/anim.js src/anim-steps.js src/anim-more.js
  printf '\n'
  cat src/app.js
  printf '</script>\n'
} > index.html
# The iPhone app plays the same animations in an offline web view.
node tools/gen_anim.js
mkdir -p docs
VERSION=$(cat index.html pwa/sw.js pwa/manifest.webmanifest | sha1sum | cut -c1-10)
{
  printf '<!doctype html><html lang="en"><head><meta charset="utf-8">'
  printf '<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">'
  printf '<meta name="theme-color" media="(prefers-color-scheme: dark)" content="#111613"><meta name="theme-color" media="(prefers-color-scheme: light)" content="#eef0ea">'
  printf '<link rel="manifest" href="manifest.webmanifest"><link rel="apple-touch-icon" href="icon-180.png">'
  printf '<meta name="apple-mobile-web-app-capable" content="yes"><meta name="mobile-web-app-capable" content="yes">'
  printf '<meta name="apple-mobile-web-app-status-bar-style" content="black-translucent"><meta name="apple-mobile-web-app-title" content="Trainer">'
  # No bottom inset on :root: the tab bar, the FAB, sheets and the training screen each clear the home indicator themselves.
  printf '<style>:root{box-sizing:border-box;padding-top:env(safe-area-inset-top,0px)}body{margin:0}</style></head><body>'
  cat index.html
  printf '<script>if("serviceWorker" in navigator)addEventListener("load",function(){navigator.serviceWorker.register("sw.js")});</script>'
  printf '</body></html>\n'
} > docs/index.html
sed "s/__VERSION__/$VERSION/" pwa/sw.js > docs/sw.js
rm -rf docs/voice ios/PocketTrainer/voice && cp -r voice docs/voice && cp -r voice ios/PocketTrainer/voice
cp pwa/manifest.webmanifest pwa/icon-*.png docs/
touch docs/.nojekyll
echo "built index.html and docs/ ($VERSION)"
