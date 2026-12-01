#!/bin/bash
# Builds an unsigned RunaAI.ipa and fake-signs it WITH entitlements (needs: Xcode + `brew install ldid`).
# The fake signature must contain application-identifier, otherwise AppSync-style installers fail with
# "Application is missing the application-identifier entitlement".
set -e
cd "$(dirname "$0")"
rm -rf build Payload RunaAI.ipa
xcodebuild -project RunaAI.xcodeproj -target RunaAI -configuration Release -sdk iphoneos \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" build
APP="build/Release-iphoneos/RunaAI.app"
ldid -SEntitlements.plist "$APP/RunaAI"
mkdir Payload && cp -R "$APP" Payload/
zip -qry RunaAI.ipa Payload && rm -rf Payload
echo "OK: $(pwd)/RunaAI.ipa"
