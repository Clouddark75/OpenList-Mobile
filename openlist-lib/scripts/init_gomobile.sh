
#!/bin/bash
set -euo pipefail

GOMOBILE_VERSION="v0.0.0-20260709172247-6129f5bee9d5"

echo "Installing gomobile and dependencies..."
echo "Using golang.org/x/mobile ${GOMOBILE_VERSION}"

# Install gomobile command
echo "Installing gomobile command..."
go install golang.org/x/mobile/cmd/gomobile@"${GOMOBILE_VERSION}"

# Install gobind command
echo "Installing gobind command..."
go install golang.org/x/mobile/cmd/gobind@"${GOMOBILE_VERSION}"

# Initialize gomobile
echo "Initializing gomobile..."
gomobile init

echo "Gomobile initialization completed successfully"

# Verify installation
echo "Verifying installation..."

if gomobile version; then
    echo "gomobile verification completed"
else
    echo "Warning: gomobile version information unavailable"
fi

if ! command -v gobind >/dev/null 2>&1; then
    echo "Error: gobind is not available"
    exit 1
fi

echo "gobind available: yes"
