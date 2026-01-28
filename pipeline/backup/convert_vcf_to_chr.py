# This script takes a VCF and ensures all chromsomes are in chr format (e.g. chr1, chr2, ...)
# NOTE: this script is no longer needed and can be deleted

import sys
import os

def convert_to_chr_format(vcf_path, out_path):
    if not os.path.isfile(vcf_path):
        print(f"Error: input VCF file '{vcf_path}' not found")
        sys.exit(1)
    
    with open(vcf_path, 'r') as infile, open(out_path, 'w') as outfile:
        for line in infile:
            if line.startswith('#'):
                outfile.write(line)
            else:
                items = line.strip().split('\t')
                if not items[0].startswith('chr'):
                    items[0] = 'chr' + items[0]
                outfile.write('\t'.join(items) + '\n')

    print(f"Converted VCF written to '{out_path}'")

if __name__ == "__main__":
    input_vcf = sys.argv[1]
    output_vcf = sys.argv[2]
    convert_to_chr_format(input_vcf, output_vcf)