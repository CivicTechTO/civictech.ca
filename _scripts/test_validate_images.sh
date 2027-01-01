#!/bin/bash
set -euo pipefail

validator="$(dirname "$0")/validate_images.rb"
export ARCHIVES_DIR
ARCHIVES_DIR=$(mktemp -d)
trap 'rm -rf "$ARCHIVES_DIR"' EXIT

if result=$("$validator" 2>&1); then
  echo "Missing archive should fail validation" >&2
  exit 1
fi

grep -Fq "Meetups directory not found" <<< "$result"

meetups="$ARCHIVES_DIR/_meetups"
images="$ARCHIVES_DIR/images/events"
mkdir -p "$meetups" "$images"
touch "$images/first.jpg" "$images/second.avif"
printf '%s\r\n' '---' '"image": first.jpg # cover' '---' > "$meetups/a.md"
printf '%s\n' '---' "image: 'second.avif'" '---' > "$meetups/b.md"
printf '%s\n' '---' 'title: No image' '---' 'image: example.png' > "$meetups/c.md"
for scheme in http https; do
  printf '%s\n' '---' "image: $scheme://example.org/photo.jpg" '---' > "$meetups/$scheme.md"
done

result=$("$validator")
echo "$result"
grep -Fq 'All 2 meetup image references resolve.' <<< "$result"

# Removing both files must identify both affected meetups, including the CRLF one.
rm "$images/first.jpg" "$images/second.avif"
if result=$("$validator" 2>&1); then
  echo "Missing sources passed validation" >&2
  exit 1
fi
echo "$result"
grep -Fq "a.md: image 'first.jpg' not found" <<< "$result"
grep -Fq "b.md: image 'second.avif' not found" <<< "$result"
echo "Image validation tests passed."
