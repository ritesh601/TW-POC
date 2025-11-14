#!/usr/bin/env bash
set -euo pipefail

# ---------------------------------------------
# 0. Configurable variables
# ---------------------------------------------
VENV_PATH="$HOME/.venvs/datahub"

# Allow user to provide DataHub config folder path as first argument
DATAHUB_CONFIG_DIR="${1:-$HOME/Documents/DATAHUB}"
CONFIG_FILE="$DATAHUB_CONFIG_DIR/snowflake_to_datahub.yml"

DOCKER_SOCKET="unix://$HOME/.colima/default/docker.sock"
PYTHON_VERSION="3.11"

log() {
    printf "\n[%s] %s\n" "$(date '+%H:%M:%S')" "$1"
}

# ---------------------------------------------
# 1. Install uv
# ---------------------------------------------
if ! command -v uv >/dev/null 2>&1; then
    log "Installing uv..."
    curl -LsSf https://astral.sh/uv/install.sh | sh
    export PATH="$HOME/.uv/bin:$PATH"
else
    log "uv already installed"
fi

# ---------------------------------------------
# 2. Install Python
# ---------------------------------------------
if ! uv python list | grep -q "$PYTHON_VERSION"; then
    log "Installing Python $PYTHON_VERSION via uv..."
    uv python install "$PYTHON_VERSION"
else
    log "Python $PYTHON_VERSION already installed in uv"
fi

# ---------------------------------------------
# 3. Create and activate venv
# ---------------------------------------------
if [ ! -d "$VENV_PATH" ]; then
    log "Creating virtual environment at $VENV_PATH..."
    uv venv "$VENV_PATH" --python "$PYTHON_VERSION"
else
    log "Virtual environment already exists at $VENV_PATH"
fi

log "Activating virtual environment..."
# shellcheck source=/dev/null
source "$VENV_PATH/bin/activate"

log "Using Python: $(python --version)"

# ---------------------------------------------
# 4. Install DataHub CLI with Snowflake
# ---------------------------------------------
log "Upgrading pip..."
uv pip install --upgrade pip

log "Installing DataHub CLI with Snowflake support..."
uv pip install --upgrade "acryl-datahub[snowflake]"

# ---------------------------------------------
# 5. Install Colima & Docker CLI
# ---------------------------------------------
if ! command -v colima >/dev/null 2>&1; then
    log "Installing Colima and Docker..."
    brew install colima docker
else
    log "Colima already installed"
fi

# ---------------------------------------------
# 6. Stop & start Colima
# ---------------------------------------------
log "Stopping Colima if running..."
colima stop || true

log "Starting Colima (6GB RAM, 2 CPUs)..."
colima start --memory 6 --cpu 2

# ---------------------------------------------
# 7. Configure Docker CLI to use Colima
# ---------------------------------------------
export DOCKER_HOST="$DOCKER_SOCKET"
log "Docker CLI configured to use Colima socket"

# ---------------------------------------------
# 8. Disable Docker credsStore (optional)
# ---------------------------------------------
mkdir -p ~/.docker
cat > ~/.docker/config.json <<EOF
{
  "credsStore": ""
}
EOF

# ---------------------------------------------
# 9. Test Docker
# ---------------------------------------------
log "Testing Docker..."
docker ps

log "Pulling test image (alpine)..."
docker pull alpine:latest

# ---------------------------------------------
# 10. Start DataHub Quickstart
# ---------------------------------------------
log "Starting DataHub using Docker..."
datahub docker quickstart

log "Waiting for DataHub services to initialize..."
sleep 20

# ---------------------------------------------
# 11. Run Snowflake ingestion
# ---------------------------------------------
if [ ! -f "$CONFIG_FILE" ]; then
    log "ERROR: Config file not found: $CONFIG_FILE"
    exit 1
fi

log "Running Snowflake ingestion..."
cd "$DATAHUB_CONFIG_DIR"
datahub ingest -c snowflake_to_datahub.yml

log "DataHub setup and Snowflake ingestion complete!"
