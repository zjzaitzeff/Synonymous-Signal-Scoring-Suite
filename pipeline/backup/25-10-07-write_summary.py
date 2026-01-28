# This backup was taken before extensive edits made by Matt

from pathlib import Path
import sys
import re
import random
import string
import shutil
import pandas as pd

def int_miRanda(file_path):
    with open(file_path, 'r') as file:
        lines = file.readlines()

    #no sig results
    for line in lines:
        if line.strip() == "No mRNAs have the same results.":
            return 'No'

    start_marker = "Compare different scores between shared miRNAs in mutant and wild:"
    start_index = None
    for i, line in enumerate(lines):
        if line.strip() == start_marker:
            start_index = i + 1  # start from the next line
            break
    
    if start_index is None:
        return 'something is wrong with the interpreted output'

    else:
        return "yes"

def int_pac(file_path):
    pass

def int_pita(file_path):
    with open(file_path, 'r') as file:
        lines = file.readlines()

    start_marker = "Compare different scores between shared miRNAs in mutant and wild:"
    start_index = None
    for i, line in enumerate(lines):
        if line.strip() == start_marker:
            start_index = i + 1  # start from the next line
            break
    
    if start_index is None:
        return 'No'

    val_lines = lines[start_index:]
    if val_lines and val_lines[0].strip().lower() == "all scores are the same.":
        return 'No'
    
    else:
        return "Yes"

def int_target(file_path):
    # this code is all chatgbt because I didn't understand the outputs
    with open(file_path, 'r') as file:
        lines = file.readlines()

    # Expect header line and one result line
    if len(lines) < 2:
        return "no change"
    else:
        return "Yes"

def int_sei(file_path):
    #return 'yes' if score > 0.18 return 'no' if score < 0.18
    with open(file_path, 'r') as file:
        lines = file.readlines()
    
    lines = lines[1:]
    for line in lines:
        line = line.split('\t')
        if float(line[0]) > 0.18:
            return "Yes"
    return "No"

def int_spliceai(file_path):
    with open(file_path, 'r') as infile:
        lines = infile.readlines()
    info_lines = lines[1:]
    for line in info_lines:
        fields = line.strip().split('\t')[1:]
        for field in fields:
            field = field.strip()
            if field != '[]':
                return "Yes"
    return "No"

def int_vienna(file_path):
    #currently do not have thresholds for vienna
    return 'Yes'

def int_codon_diff(file_path):
    return "Yes"
    #currently do not have thresholds for codon efficiency differences

def read_in_fasta(fasta_file):
    fasta_dict = {}
    with open(fasta_file, 'r') as f:
        header = None
        seq_lines = []
        for line in f:
            line = line.strip()
            if not line:
                continue
            if line.startswith(">"):
                if header:
                    fasta_dict[header] = "".join(seq_lines)
                header = line
                seq_lines = []
            else:
                seq_lines.append(line)
        if header:
            fasta_dict[header] = "".join(seq_lines)
    return fasta_dict

def int_extramp(file_path):
    fasta_dict = read_in_fasta(file_path)
    if not fasta_dict:
        return "No"
    elif len(fasta_dict) == 1:
        return "Yes"
    else:
        headers = list(fasta_dict.keys())
        for i in range(len(headers)):
            for j in range(i + 1, len(headers)):
                seq1 = fasta_dict[headers[i]]
                seq2 = fasta_dict[headers[j]]
                if seq1 == seq2:
                    return "Yes"
                else:
                    return "No"

#this code looks into a given folder path and finds all the files with PLX at the beginning and are a .txt
def find_files(folder_path):
    folder = Path(folder_path)
    pattern = re.compile(r"^PLX.*\.(txt|tsv|fasta|fa)$")

    if not folder.exists() or not folder.is_dir():
        print(f"Invalid folder path: {folder_path}")
        return None
    
    lst_of_files = [
    str(f) for f in folder.iterdir()
    if f.is_file() and pattern.match(f.name)
]
    return lst_of_files

#this code writes out the summary scores
def write_summary(out_path, tss, ps, mRs, pacs, header, ss, seis, vs, ces, exts):
    with open(out_path, 'w') as outf:
        outf.write(f'variant\tTargetScan\tPITA\tmiRanda\tPACCMIT\tsei\tspliceAI\tVienna\tCodon Efficiency\tExtRamp\n')
        outf.write(f'{header}\t{tss}\t{ps}\t{mRs}\t{pacs}\t{ss}\t{seis}\t{vs}\t{ces}\t{exts}')

if __name__ == '__main__':
    #find interpreted files in the given directory
    folder_input = sys.argv[1]
    # folder_input = '/home/zzaitzef/groups/fslg_RidgeLab/nobackup/archive/synonymousEffectsPipeline/sandbox/miRNA/outputs/BCL2L12'
    lst_of_files = find_files(folder_input)
    print(lst_of_files)
    if lst_of_files is None:
        print("Fix the bug")
        sys.exit(1)
    #creates sum.txt
    summary_file = Path(folder_input) / "summary.tsv"

    #in output dir make sum file
    header_name = Path(folder_input).name
    targetscan_score = 'No'
    pita_score = 'No'
    miRanda_score = 'No'
    pac_score = 'No'
    sei_score = 'No'
    spliceai_score = 'No'
    vienna_score = 'No'
    codon_eff_score = 'No'
    extramp_score = 'No'
    for i in lst_of_files:
        filename = str(i)
        if re.search(r"targetscan.*\.txt$", filename):
            #print(f'{filename} has targetscan in it!')
            targetscan_score = int_target(filename)
        elif re.search(r"pita.*\.txt$", filename):
            #print(f'{filename} has pita in it!')
            pita_score = int_pita(filename)
        elif re.search(r"miRanda.*\.txt$", filename):
            #print(f'{filename} has miRanda in it!')
            miRanda_score = int_miRanda(filename)
        elif re.search(r"paccmit.*\.txt$", filename):
            #print(f'{filename} has paccmit in it!')
            pac_score = int_pac(filename)
        elif re.search(r"sei.*\.(txt|tsv)$", filename):
            sei_score = int_sei(filename)
        elif re.search(r"spliceai.*\.(txt|tsv)$", filename):
            spliceai_score = int_spliceai(filename)
        elif re.search(r"vienna.*\.(txt|tsv)$", filename):
            vienna_score = int_vienna(filename)
        elif re.search(r"codon_eff_diff.*\.(txt|tsv)$", filename):
            codon_eff_score = int_codon_diff(filename)
        elif re.search(r"extramp.*\.(fasta|fa)$", filename):
            extramp_score = int_extramp(filename)
        else:
            print(f'{filename} could not be sorted correctly')
    write_summary(summary_file, targetscan_score, pita_score, miRanda_score, pac_score, header_name, sei_score, spliceai_score, vienna_score, codon_eff_score, extramp_score)
    print('summary written')

