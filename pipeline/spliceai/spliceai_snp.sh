input=$1
output=$2
GENOME="spliceai/hg38.fa"
ANNOTATION="grch38"

# 1. Define possible paths to the executable
VENV_PATH="syn_var_env/bin/spliceai"
LOCAL_PATH="$HOME/.local/bin/spliceai"
GLOBAL_CMD="spliceai"

# 2. Logic to pick the runner
if [[ -f "$VENV_PATH" ]]; then
    echo "Using SpliceAI from virtual environment..."
    RUNNER="$VENV_PATH"
elif [[ -f "$LOCAL_PATH" ]]; then
    echo "Using SpliceAI from local bin..."
    RUNNER="$LOCAL_PATH"
elif command -v "$GLOBAL_CMD" &> /dev/null; then
    echo "Using global SpliceAI command..."
    RUNNER="$GLOBAL_CMD"
else
    echo "Error: SpliceAI not found in venv, local bin, or PATH." >&2
    exit 1
fi

"$RUNNER" -I "$input" -O "$output" -R "$GENOME" -A "$ANNOTATION"