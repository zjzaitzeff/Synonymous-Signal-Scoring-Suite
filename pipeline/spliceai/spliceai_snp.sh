input=$1
output=$2
GENOME=$3
ANNOTATION="${4:-grch38}"
#ANNOTATION="/home/zzaitzef/groups/fslg_RidgeLab/nobackup/archive/synonymousEffectsPipeline/sandbox/pipeline/snake_data/cleaned_annotation.gff"

# possible places where spliceai can be
ENV_PATH="syn_var_env/bin/spliceai"
LOCAL_PATH="$HOME/.local/bin/spliceai"
#LOCAL_PATH="../syn_var_env/bin/spliceai"
GLOBAL_CMD="spliceai"

####################################################################################################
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
####################################################################################################
####################################################################################################
# Logic to find/generate the SpliceAI annotation file
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ANNOTATION_GENERATOR="$SCRIPT_DIR/../create_spliceai_annonation_from_gff.py"

annotation_name="$(basename "$ANNOTATION")"
annotation_name_lower="$(printf '%s' "$annotation_name" | tr '[:upper:]' '[:lower:]')"

case "$annotation_name_lower" in
    grch37|grch38)
        ;;
    *.gtf|*.gff|*.gff3)
        output_dir="$(dirname "$output")"
        mkdir -p "$output_dir"
        annotation_base="${annotation_name%.*}"
        generated_annotation="$output_dir/${annotation_base}.spliceai_annotation.txt"

        echo "Generating SpliceAI annotation from $ANNOTATION..."
        if ! python3 "$ANNOTATION_GENERATOR" "$ANNOTATION" "$generated_annotation"; then
            echo "Error: failed to generate SpliceAI annotation from $ANNOTATION." >&2
            exit 1
        fi
        ANNOTATION="$generated_annotation"
        ;;
esac
####################################################################################################

printf 'Running:'
printf ' %q' "$SPLICE" -I "$input" -O "$output" -R "$GENOME" -A "$ANNOTATION"
printf '\n\n'

tmp_log=$(mktemp)
"$SPLICE" -I "$input" -O "$output" -R "$GENOME" -A "$ANNOTATION" >"$tmp_log" 2>&1
status=$?
cat "$tmp_log"

if [[ $status -eq 0 ]] && grep -qE 'ERROR:|Traceback|Exception|\[E::' "$tmp_log"; then
    status=1
fi

if [[ $status -eq 0 ]] && [[ ! -s "$output" ]]; then
    status=1
fi

rm -f "$tmp_log"
exit $status
