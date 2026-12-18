set -eu
echo "Initial images: $(docker image ls -aq | wc -l)"
while read -r tag expected archive; do
  actual=$(docker image inspect -f '{{.Id}}' "$tag" 2>/dev/null || true)
  if [ "$actual" = "$expected" ]; then
    echo "Verified unchanged $tag"
    continue
  fi
  echo "Loading $tag from $archive"
  docker image load -i "$archive"
  actual=$(docker image inspect -f '{{.Id}}' "$tag")
  if [ "$actual" != "$expected" ]; then
    echo "Wrong image for $tag: expected $expected, got $actual" >&2
    exit 1
  fi
  echo "Verified loaded $tag"
done <manifest
