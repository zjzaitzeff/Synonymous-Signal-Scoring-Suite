input=$1
outdir=$2
RNAFOLD_OUTPUT="$outdir/vienna_fold.fold"
RNAPDIST_OUTPUT="$outdir/vienna_pdist.txt"
RNADISTANCE_OUTPUT="$outdir/vienna_distance.txt"

# Zane, fix this part here: it should dynamically determine where the program is that needs to run
if ! command -v RNAfold &> /dev/null; then
    RNAfold="Vienna/ViennaRNA-2.7.0/viennaRNA/bin/RNAfold"
    RNApdist="Vienna/ViennaRNA-2.7.0/viennaRNA/bin/RNApdist"
    RNAdistance="Vienna/ViennaRNA-2.7.0/viennaRNA/bin/RNAdistance"
    echo "Vienna not in env. Using Vienna in bin"
else
    RNAfold="RNAfold"
    RNApdist="RNApdist"
    RNAdistance="RNAdistance"
    echo "Using Vienna from env"
fi

if [ -z "$input" ] || [ -z "$RNAFOLD_OUTPUT" ] || [ -z "$RNAPDIST_OUTPUT" ] || [ -z "$RNADISTANCE_OUTPUT" ]; then
    echo "Error: One or more input files are missing."
    exit 1
fi

# create empty files for expected outputs
for output in "$RNAFOLD_OUTPUT" "$RNAPDIST_OUTPUT" "$RNADISTANCE_OUTPUT"; do
    if [ ! -e "$output" ]; then
        mkdir -p "$(dirname "$output")"
        : > "$output"
done
RNAfold -p --MEA -i $input > $RNAFOLD_OUTPUT

# if RNAFOLD_OUTPUT is empty
if [ ! -s "$RNAFOLD_OUTPUT" ]; then
    echo "Error: RNAfold output is empty."
    exit 1
fi

RNApdist < $input > $RNAPDIST_OUTPUT
RNAdistance < $RNAFOLD_OUTPUT > $RNADISTANCE_OUTPUT

echo "Summarizing ViennaRNA results..."
python vienna_summary.py $outdir
