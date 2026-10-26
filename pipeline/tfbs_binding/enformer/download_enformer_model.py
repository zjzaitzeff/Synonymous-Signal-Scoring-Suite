import kagglehub

# Download latest version
path = kagglehub.model_download("deepmind/enformer/tensorFlow2/enformer")

print("Path to model files:", path)