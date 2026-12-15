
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

# Find bindable package directory
echo "Starting Android build from: $(pwd)"

if [ -d ../openlistlib ]; then
    echo "Found openlistlib directory, using that for Android build"
    cd ../openlistlib
else
    echo "Searching for bindable package directory..."
    cd ../

    if [ -d openlistlib ]; then
        echo "Found openlistlib in current directory"
        cd openlistlib
    elif [ -d cmd/openlistlib ]; then
        echo "Found openlistlib in cmd directory"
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
