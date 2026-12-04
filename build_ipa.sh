#!/bin/bash
# Builds an unsigned RunaAI.ipa, then ad-hoc signs it WITH entitlements using Apple's own `codesign`
# (no extra tools needed). Without application-identifier, installers fail with
# "Application is missing the application-identifier entitlement".
set -e
cd "$(dirname "$0")"
rm -rf build Payload RunaAI.ipa
xcodebuild -project RunaAI.xcodeproj -target RunaAI -configuration Release -sdk iphoneos \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" build
APP="build/Release-iphoneos/RunaAI.app"
# sign the bundled Swift libraries first, then the app itself with its entitlements
if [ -d "$APP/Frameworks" ]; then
  find "$APP/Frameworks" -name "*.dylib" -exec codesign --force --sign - {} \;
fi
codesign --force --sign - --entitlements Entitlements.plist "$APP"
mkdir Payload && cp -R "$APP" Payload/
zip -qry RunaAI.ipa Payload && rm -rf Payload
echo "OK: $(pwd)/RunaAI.ipa"
