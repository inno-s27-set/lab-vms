# Called by containerd with the same arguments as runc. Only adapt the two
# unsupported facilities identified in upstream's Debian integration.
bundle='' previous=''
for argument in "$@"; do
  case "$previous" in --bundle|-b) bundle="$argument" ;; esac
  case "$argument" in --bundle=*) bundle="${argument#--bundle=}" ;; esac
  previous="$argument"
done
if [ -n "$bundle" ] && [ -f "$bundle/config.json" ]; then
  temporary=$(mktemp "$bundle/.lab-oci.XXXXXX")
  trap 'rm -f "$temporary"' EXIT
  jq '
    if .linux.resources then
      .linux.resources.devices = [{"allow":true,"access":"rwm"}]
      | if .linux.resources.blockIO == {} then del(.linux.resources.blockIO) else . end
    else . end
  ' "$bundle/config.json" > "$temporary"
  chmod --reference="$bundle/config.json" "$temporary"
  mv "$temporary" "$bundle/config.json"
fi
read -r crun < /etc/lab/crun-path
exec "$crun" "$@"
