from keras.models import load_model
from pkg_resources import resource_filename
from spliceai.utils import one_hot_encode
import numpy as np
import sys
from pathlib import Path
# TODO
# 1. Take in a input FASTA file
# 2. Read in each FASTA sequence
# 2.1 Use a dictionary not a list (ID = key, seq = value)
# 3. Make predictions for each sequence
# 4. Output results for each sequence in a TSV
file = sys.argv[1]
output_dir = Path(sys.argv[2])
output_dir.mkdir(parents=True, exist_ok=True)  # ensure directory exists
outfile = output_dir / "PLX_spliceai_interpreted.tsv"
#read in the FASTA file
def get_sequence(lst):
    if len(lst) == 0:
        return ''
    elif lst[0][0] == '>':
        return ''
    else:
        line = lst[0]
        line = line.strip()
        return line + get_sequence(lst[1:])

def get_fasta_dict(lst, fasta_dict):
    counter = 0
    for line in lst:
        line = line.strip()
        counter += 1
        if line[0] == '>':
            fasta_dict[line] = get_sequence(lst[counter:])

def read_in_fasta(file):
    lst = []
    with open(file, 'r') as fasta_file:
        lst = fasta_file.readlines()

    fasta_dict = {}
    get_fasta_dict(lst, fasta_dict)
    return fasta_dict


#determines the probabilities in the sequence
def spliceai_magic(sequence):
#for loop over each sequence in the input FASTA file
    context = 10000
    paths = ('models/spliceai{}.h5'.format(x) for x in range(1, 6))
    models = [load_model(resource_filename('spliceai', x)) for x in paths]
    x = one_hot_encode('N'*(context//2) + sequence + 'N'*(context//2))[None, :]
    y = np.mean([models[m].predict(x) for m in range(5)], axis=0)

    acceptor_prob = y[0, :, 1]
    donor_prob = y[0, :, 2]

# round to 4 decimal places
    acceptor_prob = np.round(acceptor_prob, 4)
    donor_prob = np.round(donor_prob, 4)

# Print the probabilities
    # print('Input sequence:', sequence)
    # print('Acceptor probabilities:', acceptor_prob)
    # print('Donor probabilities:', donor_prob)
    return acceptor_prob, donor_prob

#finds all significant values (over 0.2) in the list of probabilities
def find_sig(lst):
    significant = []
    positions = []
    for i, prob in enumerate(lst):
        prob = float(prob)
        if prob > 0.2:
            prob = np.round(prob, 4)
            significant.append(float(prob))
            positions.append(i)
    return significant, positions

if __name__ == '__main__':
#fasta_dict = seq_name: sequence
    fasta_dict = read_in_fasta(file)

#prob_dict = seq_name: [[list of sig acceptor], [list of sig donor]]
    prob_dict = {}

#run spliceAI and determine significant values
    for seq_name, seq in fasta_dict.items():
        acceptor_prob, donor_prob = spliceai_magic(seq)
        acceptor_sig_lst, acceptor_sig_positions = find_sig(acceptor_prob)
        donor__sig_lst, donor_sig_positions = find_sig(donor_prob)
        prob_dict[seq_name] = (acceptor_sig_lst, acceptor_sig_positions, donor__sig_lst, donor_sig_positions)

#write tsv
    with open(outfile, 'w') as outfile:
        outfile.write(f'Sequence Name\tAcceptor Probabilities\tAcceptor Positions\tDonor Probabilities\tDonor Positions\n')
        for key, value in prob_dict.items():
            outfile.write(f'{key}\t{value[0]}\t{value[1]}\t{value[2]}\t{value[3]}\n')
    print('Done interpreting spliceai')

