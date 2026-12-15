
#!/bin/bash
set -euo pipefail

# Build version information
builtAt="${OPENLIST_BUILT_AT:-$(date +'%F %T %z')}"
gitAuthor="${OPENLIST_GIT_AUTHOR:-The OpenList Projects Contributors <noreply@openlist.team>}"
gitCommit="${OPENLIST_GIT_COMMIT:-$(git log --pretty=format:'%h' -1 2>/dev/null || echo 'unknown')}"
version="${OPENLIST_VERSION:-dev}"
webVersion="${OPENLIST_WEB_VERSION:-rolling}"

echo "Building with version info:"
echo "  Version: $version"
echo "  WebVersion: $webVersion"
echo "  GitCommit: $gitCommit"
echo "  BuiltAt: $builtAt"

# Construct ldflags
ldflags="-s -w"
ldflags="$ldflags -X 'github.com/OpenListTeam/OpenList/v4/internal/conf.BuiltAt=$builtAt'"
ldflags="$ldflags -X 'github.com/OpenListTeam/OpenList/v4/internal/conf.GitAuthor=$gitAuthor'"
ldflags="$ldflags -X 'github.com/OpenListTeam/OpenList/v4/internal/conf.GitCommit=$gitCommit'"
ldflags="$ldflags -X 'github.com/OpenListTeam/OpenList/v4/internal/conf.Version=$version'"
ldflags="$ldflags -X 'github.com/OpenListTeam/OpenList/v4/internal/conf.WebVersion=$webVersion'"

echo "Starting Android build from: $(pwd)"

# Find bindable package directory
if [ -d ../openlistlib ]; then
    echo "Found openlistlib directory, using that for Android build"
    cd ../openlistlib
else
    echo "Searching for bindable package directory..."
    cd ../

    if [ -d openlistlib ]; then
        cd openlistlib
    elif [ -d cmd/openlistlib ]; then
        cd cmd/openlistlib
    else
        echo "Error: Cannot find openlistlib directory"
        echo "Current directory: $(pwd)"
        ls -la
        find . -name "*.go" -type f | head -10
        exit 1
    fi
fi

echo "Current directory: $(pwd)"
echo "Building OpenList for Android..."

# Check for Go source files
if ! compgen -G "*.go" > /dev/null; then
    echo "Error: No Go files found in current directory"
    ls -la
    exit 1
fi

# Temporarily disable vendoring for gomobile
vendor_backup=""

restore_vendor() {
    if [[ -n "$vendor_backup" && -d "$vendor_backup" ]]; then
        echo "Restoring vendor directory..."
        mv "$vendor_backup" ../vendor
        vendor_backup=""
    fi
}

trap restore_vendor EXIT

if [ -d ../vendor ]; then
    vendor_backup="../vendor.gomobile-backup.$$"

    echo "Vendor directory found."
    echo "Temporarily moving vendor directory to avoid gomobile module issue..."

    mv ../vendor "$vendor_backup"
else
    echo "No vendor directory found."
fi

# Diagnose gomobile module discovery
echo "Diagnosing Go module discovery for Android..."

echo "Go version:"
go version

echo "Go module:"
go env GOMOD

echo "Go environment:"
go env GOFLAGS GOWORK GOPROXY

for arch in arm arm64 386 amd64; do
    echo "Checking module graph for android/$arch..."

    if ! GOOS=android GOARCH="$arch" CGO_ENABLED=1 \
        go list -m -json -tags=android all \
        > "/tmp/gomobile-modules-$arch.json"; then
        echo "ERROR: go list failed for android/$arch"
        exit 1
    fi

    if ! grep -q '"Path":' "/tmp/gomobile-modules-$arch.json"; then
        echo "ERROR: No module paths found for android/$arch"
        cat "/tmp/gomobile-modules-$arch.json"
        exit 1
    fi

    echo "Module graph OK for android/$arch"
done

echo "Android module discovery passed."

# Build Android bindings
if [[ "${1:-}" == "debug" ]]; then
    gomobile bind \
        -ldflags "$ldflags" \
        -v \
        -androidapi 19 \
        -target="android/arm64"
else
    gomobile bind \
        -ldflags "$ldflags" \
        -v \
        -androidapi 19
fi

# Restore vendor before finishing
restore_vendor
trap - EXIT

# Move generated artifacts
echo "Moving AAR and JAR files to android/app/libs"

shopt -s nullglob

aar_files=(./*.aar)
jar_files=(./*.jar)

if (( ${#aar_files[@]} == 0 )); then
    echo "Error: gomobile did not generate an AAR file"
    exit 1
fi

mkdir -p ../../android/app/libs

mv -f "${aar_files[@]}" ../../android/app/libs/

if (( ${#jar_files[@]} > 0 )); then
    mv -f "${jar_files[@]}" ../../android/app/libs/
fi

echo "Android bindings generated successfully"
