input=$1
output=$2

#~/.local/bin/spliceai "-I" "$input" "-O" "$output" "-R" "hg38.fa" "-A" "grch38"


spliceai "-I" "$input" "-O" "$output" "-R" "hg38.fa" "-A" "grch38"
