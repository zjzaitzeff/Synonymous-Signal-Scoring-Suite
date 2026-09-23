# must be Python 3.11 or lower for tensorflow to work
# pip install keras
# pip install tensorflow
# pip install spliceai

from keras.models import load_model
from pkg_resources import resource_filename
from spliceai.utils import one_hot_encode
import numpy as np

# TODO
# 1. Take in a input FASTA file
# 2. Read in each FASTA sequence
# 2.1 Use a dictionary not a list (ID = key, seq = value)
# 3. Make predictions for each sequence
# 4. Output results for each sequence in a TSV


input_sequence = 'CGATCTGACGTGGGTGTCATCGCATTATCGATATTGCAT'
# Replace this with your custom sequence

#for loop over each sequence in the input FASTA file
context = 10000
paths = ('models/spliceai{}.h5'.format(x) for x in range(1, 6))
models = [load_model(resource_filename('spliceai', x)) for x in paths]
x = one_hot_encode('N'*(context//2) + input_sequence + 'N'*(context//2))[None, :]
y = np.mean([models[m].predict(x) for m in range(5)], axis=0)

acceptor_prob = y[0, :, 1]
donor_prob = y[0, :, 2]

# round to 4 decimal places
acceptor_prob = np.round(acceptor_prob, 4)
donor_prob = np.round(donor_prob, 4)

# Print the probabilities
print('Input sequence:', input_sequence)
print('Acceptor probabilities:', acceptor_prob)
print("Max acceptor probability:", np.max(acceptor_prob))
print('Donor probabilities:', donor_prob)
print("Max donor probability:", np.max(donor_prob))