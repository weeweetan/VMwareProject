#!/usr/bin/env bash
set -euo pipefail

jdk_home=${JAVA_HOME:-}
if [[ -z "$jdk_home" || ! -x "$jdk_home/bin/javac" || ! -f "$jdk_home/jre/lib/rt.jar" ]]; then
    printf 'Set JAVA_HOME to a JDK 8 installation.\n' >&2
    exit 1
fi

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
cd -- "$repo_root"

mkdir -p build
build_dir=$(mktemp -d build/sdk-samples.XXXXXXXX)
trap 'rm -rf -- "$build_dir"' EXIT

compile_module() {
    local module=$1
    local classpath=$2
    shift 2

    local classes="$build_dir/$module"
    local sources="$build_dir/$module.sources"

    mkdir -p "$classes"
    find "$module/src" -type f -name '*.java' -exec printf '"%s"\n' {} + |
        LC_ALL=C sort > "$sources"

    printf 'Compiling %s\n' "$module"
    "$jdk_home/bin/javac" "$@" -proc:none -encoding UTF-8 -classpath "$classpath" \
        -d "$classes" "@$sources"
    rm -- "$sources"
}

compile_module ssoclient 'ssoclient/lib/*'
compile_module vsphere-ws "vsphere-ws/lib/*:$build_dir/ssoclient:ssoclient/lib/*"
# The legacy SMS sample imports the JAX-WS implementation bundled in JDK 8.
compile_module sms 'sms/lib/*:vsphere-ws/lib/*' -bootclasspath "$jdk_home/jre/lib/rt.jar"
compile_module eam 'eam/lib/*'

trap - EXIT
printf 'Class files written to %s/%s\n' "$repo_root" "$build_dir"
