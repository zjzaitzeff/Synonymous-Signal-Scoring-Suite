This folder holds code necessary to make variant effect predctions using Enformer.

# Code
## enformer.py
[enformer.py](./enformer.py) contains code from enformer-usage.ipynb found at:
# https://github.com/google-deepmind/deepmind-research/blob/master/enformer/enformer-usage.ipynb
It holds all the important functions used by [enformer_predict_one_variant.py](./enformer_predict_one_variant.py)

## enformer_predict.py
[enformer_predict_one_variant.py](./enformer_predict_one_variant.py) is called by the user or the pipeline to make predictions for one variant. MORE DOCUMENTATION ON THE INPUTS AND OUTPUTS COMING SOON

## targets_human.txt
[targets_human.txt](./targets_human.txt) was downloaded using the following command:
```
wget "https://raw.githubusercontent.com/calico/basenji/master/manuscripts/cross2020/targets_human.txt"
```
It contains the tracks predicted by Enformer, which can be accessed from prediction results using the tracks' respective IDs. Ex:
```
# for track 4767:
reference_prediction[:, 4767]
```

## model
The [model](./model/) folder is the Enformer model, created using the following commands:
```
# Download the Enformer model as model.tar.gz
curl -L -o ./model.tar.gz https://www.kaggle.com/api/v1/models/deepmind/enformer/tensorFlow2/enformer/1/download
# create model folder
mkdir -p model
# unpack model 
tar -xvzf model.tar.gz -C model/
# delete the tar.gz
rm model.tar.gz
```

## transform
[The transform pkl file in the transform folder](./transform/models_enformer.finetuned.SAD.robustscaler-PCA500-robustscaler.transform.pkl) was downloaded from the following website and uploaded to the project:
```
https://console.cloud.google.com/storage/browser/_details/dm-enformer/models/enformer.finetuned.SAD.robustscaler-PCA500-robustscaler.transform.pkl;tab=live_object?pageState=(%22StorageObjectListTable%22:(%22f%22:%22%255B%255D%22))
```