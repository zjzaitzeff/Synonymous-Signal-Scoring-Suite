import h5py
import pandas as pd
import sys

input_file = sys.argv[1]
output_file = 'h5_diffs.csv'

# Open the HDF5 file and read the dataset
with h5py.File(input_file, 'r') as f:
    dataset = f['data'][:]  # This reads the full 'data' dataset
    def print_structure(name, obj):
        print(name, '->', type(obj))
        if isinstance(obj, h5py.Dataset):
            print(f"  Shape: {obj.shape}, Dtype: {obj.dtype}")

    # Walk through all groups/datasets recursively
    f.visititems(print_structure)

# Convert to DataFrame
df = pd.DataFrame(dataset)

# Write to CSV
df.to_csv(output_file, index=False)

print(f"✅ Wrote data to {output_file}")

#test_prediction.h5
#'/home/zzaitzef/groups/fslg_RidgeLab/nobackup/archive/synonymousEffectsPipeline/sandbox/sei/sei-framework-main/test_outputs_v2/chromatin-profiles-hdf5/test_predictions.h5'
#rows but no columns

#test.alt_predictions.h5
#/home/zzaitzef/groups/fslg_RidgeLab/nobackup/archive/synonymousEffectsPipeline/sandbox/sei/sei-framework-main/test_outputssh/chromatin-profiles-hdf5/test.alt_predictions.h5
#rows, columns but no headers

#test_diffs.h5
#/home/zzaitzef/groups/fslg_RidgeLab/nobackup/archive/synonymousEffectsPipeline/sandbox/sei/sei-framework-main/test_outputs_v2/chromatin-profiles-hdf5/test_diffs.h5
#rows, columns but no headers

#test.ref_predictions.h5
#/home/zzaitzef/groups/fslg_RidgeLab/nobackup/archive/synonymousEffectsPipeline/sandbox/sei/sei-framework-main/test_outputs_v2/chromatin-profiles-hdf5/test.ref_predictions.h5
#rows, columns but no headers