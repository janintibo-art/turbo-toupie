#!/usr/bin/env bash
# Signe les APK avec la vraie clé, gardée dans les secrets GitHub (CLE_SIGNATURE, MDP_SIGNATURE).
# Usage : bash .github/scripts/signer.sh DOSSIER [DOSSIER...]
set -euo pipefail
if [ -z "${CLE_SIGNATURE:-}" ] || [ -z "${MDP_SIGNATURE:-}" ]; then
  echo "::error::Secrets CLE_SIGNATURE ou MDP_SIGNATURE absents : relance vraie-cle.sh dans Termux."
  exit 1
fi
OUTILS=""
for sdk in "${ANDROID_HOME:-}" "${ANDROID_SDK_ROOT:-}" /usr/local/lib/android/sdk /usr/lib/android-sdk; do
  if [ -n "$sdk" ] && [ -d "$sdk/build-tools" ]; then
    OUTILS="$sdk/build-tools/$(ls "$sdk/build-tools" | sort -V | tail -n 1)"
    break
  fi
done
[ -x "$OUTILS/apksigner" ] || { echo "::error::apksigner introuvable"; exit 1; }

CLE="$(mktemp)"
trap 'rm -f "${CLE:?}"' EXIT
printf '%s' "$CLE_SIGNATURE" | base64 -d > "$CLE"
export MDP_SIGNATURE

n=0
while IFS= read -r apk; do
  "$OUTILS/apksigner" sign --ks "$CLE" --ks-type PKCS12 --ks-key-alias jeux \
    --ks-pass env:MDP_SIGNATURE --v4-signing-enabled false "$apk"
  "$OUTILS/apksigner" verify "$apk"
  INFO="$("$OUTILS/aapt2" dump badging "$apk" 2>/dev/null | grep '^package:' || true)"
  CODE="$(printf '%s' "$INFO" | sed -n "s/.*versionCode='\([^']*\)'.*/\1/p")"
  NOM="$(printf '%s' "$INFO" | sed -n "s/.*versionName='\([^']*\)'.*/\1/p")"
  echo "Signé : $(basename "$apk") (version code $CODE, version $NOM)"
  echo "- **$(basename "$apk")** signé. SideQuest : version code **$CODE**, version name **$NOM**" >> "${GITHUB_STEP_SUMMARY:-/dev/null}"
  n=$((n + 1))
done < <(find "$@" -name '*.apk' -type f 2>/dev/null)
[ "$n" -gt 0 ] || { echo "::error::Aucun APK à signer dans : $*"; exit 1; }
