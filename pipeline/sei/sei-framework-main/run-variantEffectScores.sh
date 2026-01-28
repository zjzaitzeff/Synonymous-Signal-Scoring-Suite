if [ $# -ne 3 ]; then
    echo "Error: 3 inputs are required"
    echo "Usage: bash run-variantEffectScores.sh <input_vcf_file> <genome> <output_directory>"
    exit 1
fi

inputFile=$1
genome=$2
outputDir=$3
#Z added this tp all paths
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# sh 1_sequence_prediction.sh $inputFile $genome $outputDir --cuda
sh $SCRIPT_DIR/1_variant_effect_prediction.sh $inputFile $genome $outputDir
#1_variant_effect_prediction.sh

inputFileName=$(basename $inputFile)
inputFileNameWithoutExt="${inputFileName%.*}"

refPredPath="$outputDir/chromatin-profiles-hdf5/$inputFileNameWithoutExt.ref_predictions.h5"
altPredPath="$outputDir/chromatin-profiles-hdf5/$inputFileNameWithoutExt.alt_predictions.h5"

echo "Reference predictions: $refPredPath"
echo "Alternative predictions: $altPredPath"

sh $SCRIPT_DIR/2_varianteffect_sc_score.sh $refPredPath $altPredPath $outputDir
#2_varianteffect_sc_score.sh