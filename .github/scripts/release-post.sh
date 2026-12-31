#!/usr/bin/env bash
# Generates the release blog post from docs/unreleased.mdx and bumps the version on the site.
# Usage: VERSION=3.1.0 MD5=... SHA256=... [DATE=2026-12-31] .github/scripts/release-post.sh
set -euo pipefail

: "${VERSION:?}" "${MD5:?}" "${SHA256:?}"
DATE="${DATE:-$(date -u +%F)}"

unreleased=docs/unreleased.mdx
config=docusaurus.config.ts
index=src/pages/index.js
post="blog/${DATE%%-*}/$DATE-release-${VERSION//./}.md"

if compgen -G "blog/*/*-release-${VERSION//./}.md*" > /dev/null; then
  echo "A post for $VERSION already exists." >&2
  exit 1
fi

# Everything after the closing ':::' of the info block is the changelog.
header="$(awk '{ print } /^:::$/ { exit }' "$unreleased")"
changelog="$(awk 'found { print } /^:::$/ { found = 1 }' "$unreleased" | sed -e '/./,$!d')"
if ! grep -q '^- ' <<< "$changelog"; then
  echo "No changelog entries found in $unreleased." >&2
  exit 1
fi

# The maintainer plus any blog author thanked in the changelog.
authors="ibotpeaches"
while read -r author; do
  if [ "$author" != "ibotpeaches" ] && grep -qiE "\(Thanks [^)]*\b$author\b" <<< "$changelog"; then
    authors="$author, $authors"
  fi
done < <(sed -n -E 's/^([A-Za-z0-9_-]+):$/\1/p' blog/authors.yml)

mkdir -p "$(dirname "$post")"
cat > "$post" <<POST
---
slug: apktool-$VERSION
title: Apktool $VERSION
authors: [$authors]
tags: [release]
---

TODO: Write the summary of this release.

### Changelog

$changelog

:::success

[Download now at Bitbucket](https://bitbucket.org/iBotPeaches/apktool/downloads/apktool_$VERSION.jar), [Maven](https://mvnrepository.com/artifact/org.apktool/apktool-lib)

- md5 - \`$MD5\`
- sha256 - \`$SHA256\`

:::
POST

printf "%s\n\n_It's lonely in here._" "$header" > "$unreleased"

sed -i.bak -E \
  -e "s|/downloads/apktool_[0-9.]+\.jar|/downloads/apktool_$VERSION.jar|" \
  -e "s|label: 'Download [0-9.]+'|label: 'Download $VERSION'|" \
  "$config"
sed -i.bak -E "s|Using Apktool [0-9.]+ on|Using Apktool $VERSION on|" "$index"
rm -f "$config.bak" "$index.bak"

[ "$(grep -c "apktool_$VERSION.jar" "$config")" = 1 ]
[ "$(grep -c "label: 'Download $VERSION'" "$config")" = 1 ]
[ "$(grep -c "Using Apktool $VERSION on" "$index")" = 2 ]

echo "$post"
