input=$1
outdir=$2
RNAFOLD_OUTPUT="$outdir/vienna_fold.fold"
RNAPDIST_OUTPUT="$outdir/vienna_pdist.txt"
RNADISTANCE_OUTPUT="$outdir/vienna_distance.txt"

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
vienna_bin=""

if command -v RNAfold >/dev/null 2>&1; then
    vienna_bin=$(dirname "$(command -v RNAfold)")
    echo "Using Vienna from env"
elif [ -x "$script_dir/Vienna/ViennaRNA-2.7.0/viennaRNA/bin/RNAfold" ]; then
    vienna_bin="$script_dir/Vienna/ViennaRNA-2.7.0/viennaRNA/bin"
    echo "Vienna not in env. Using Vienna from bin"
else
    echo "Error: RNAfold not found in PATH or bundled Vienna bin."
    exit 1
fi

RNAfold="$vienna_bin/RNAfold"
RNApdist="$vienna_bin/RNApdist"
RNAdistance="$vienna_bin/RNAdistance"

if [ -z "$input" ] || [ -z "$RNAFOLD_OUTPUT" ] || [ -z "$RNAPDIST_OUTPUT" ] || [ -z "$RNADISTANCE_OUTPUT" ]; then
    echo "Error: One or more input files are missing."
    exit 1
fi

# create empty files for expected outputs
for output in "$RNAFOLD_OUTPUT" "$RNAPDIST_OUTPUT" "$RNADISTANCE_OUTPUT"; do
    if [ ! -e "$output" ]; then
        mkdir -p "$(dirname "$output")"
        : > "$output"
    fi
done
"$RNAfold" -p --MEA -i "$input" > "$RNAFOLD_OUTPUT"

# if RNAFOLD_OUTPUT is empty
if [ ! -s "$RNAFOLD_OUTPUT" ]; then
    echo "Error: RNAfold output is empty."
    exit 1
fi

"$RNApdist" < "$input" > "$RNAPDIST_OUTPUT"
"$RNAdistance" < "$RNAFOLD_OUTPUT" > "$RNADISTANCE_OUTPUT"

echo "Summarizing ViennaRNA results..."
python vienna_summary.py $outdir
