import numpy as np
import pandas as pd
import sys

# Path to your .npy file
npy_file = sys.argv[1]
tsv_file = 'npy_file.tsv'

# Memory-map the file to avoid loading everything at once
data = np.load(npy_file, mmap_mode='r')

# Write in chunks to handle very large arrays
chunk_size = 1000  # Adjust based on memory (rows per chunk)

with open(tsv_file, 'w') as f:
    for i in range(0, data.shape[0], chunk_size):
        chunk = data[i:i+chunk_size]
        df = pd.DataFrame(chunk)
        df.to_csv(f, sep='\t', index=False, header=False)

print(f"Finished writing to {tsv_file}")