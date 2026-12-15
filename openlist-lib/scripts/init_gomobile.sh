
#!/bin/bash
set -euo pipefail

GOMOBILE_VERSION="v0.0.0-20260709172247-6129f5bee9d5"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MODULE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "Installing gomobile and dependencies..."
echo "Using golang.org/x/mobile ${GOMOBILE_VERSION}"

# Install gomobile
echo "Installing gomobile command..."
go install golang.org/x/mobile/cmd/gomobile@"${GOMOBILE_VERSION}"

# Install gobind
echo "Installing gobind command..."
go install golang.org/x/mobile/cmd/gobind@"${GOMOBILE_VERSION}"

# Register gobind in the OpenList module
echo "Registering gobind in OpenList go.mod..."
cd "$MODULE_DIR"

if [ ! -f go.mod ]; then
    echo "Error: go.mod not found in $MODULE_DIR"
    exit 1
fi

go get -tool golang.org/x/mobile/cmd/gobind@"${GOMOBILE_VERSION}"

# Initialize gomobile
echo "Initializing gomobile..."
gomobile init

# Verify installation
echo "Verifying installation..."

if ! command -v gomobile >/dev/null 2>&1; then
    echo "Error: gomobile is not available"
    exit 1
fi

if ! command -v gobind >/dev/null 2>&1; then
    echo "Error: gobind is not available"
    exit 1
fi

echo "gomobile available: yes"
echo "gobind available: yes"

cd "$SCRIPT_DIR"

echo "Gomobile initialization completed successfully"
