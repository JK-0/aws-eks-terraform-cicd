#!/bin/bash

# Variables
BUCKET_NAME="${BUCKET_NAME}"
REGION="${AWS_REGION}"

# Check if the bucket exists
if aws s3api head-bucket --bucket "$BUCKET_NAME" 2>/dev/null; then
    echo "Bucket $BUCKET_NAME already exists."
else
    echo "Bucket $BUCKET_NAME does not exist. Creating now..."
    
    # Create the S3 bucket
    if [ "$AWS_REGION" == "us-east-1" ]; then
        # For us-east-1, the location constraint is not required
        aws s3api create-bucket --bucket "$BUCKET_NAME"
    else
        aws s3api create-bucket --bucket "$BUCKET_NAME" --region "$REGION" --create-bucket-configuration LocationConstraint="$REGION"
    fi
    
    # Additional commands to enable versioning, encryption, and block public access...
    # (Assuming these are already present in the script below this line)
fi
