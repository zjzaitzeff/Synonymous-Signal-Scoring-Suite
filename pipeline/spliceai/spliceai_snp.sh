input=$1
output=$2
GENOME=$3
ANNOTATION="grch38"

# possible places where spliceai can be
ENV_PATH="syn_var_env/bin/spliceai"
LOCAL_PATH="$HOME/.local/bin/spliceai"
GLOBAL="spliceai"

# Logic to pick the runner
if [[ -f "$ENV_PATH" ]]; then
    echo "Using SpliceAI from virtual environment..."
    SPLICE="$ENV_PATH"
elif [[ -f "$LOCAL_PATH" ]]; then
    echo "Using SpliceAI from local bin..."
    SPLICE="$LOCAL_PATH"
elif command -v "$GLOBAL_CMD" &> /dev/null; then
    echo "Using global SpliceAI command..."
    SPLICE="$GLOBAL_CMD"
else
    echo "Error: SpliceAI not found in venv, local bin, or PATH." >&2
    exit 1
fi

"$SPLICE" -I "$input" -O "$output" -R "$GENOME" -A "$ANNOTATION"
