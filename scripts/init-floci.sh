#!/bin/sh
set -e

echo "[Floci Init] Waiting for Floci AWS local emulator to be ready..."
ENDPOINT="http://floci:4566"

# Poll until Floci is ready
until aws --endpoint-url="$ENDPOINT" s3 ls >/dev/null 2>&1; do
  echo "[Floci Init] Waiting for AWS endpoint $ENDPOINT..."
  sleep 2
done

echo "[Floci Init] Floci is ready!"

BUCKET_NAME="ai-video-assistant-knowledge-base"
echo "[Floci Init] Creating S3 bucket: $BUCKET_NAME..."
aws --endpoint-url="$ENDPOINT" s3 mb "s3://$BUCKET_NAME" || true

echo "[Floci Init] Uploading video data and transcripts to S3..."
if [ -f /data/videos.json ]; then
  aws --endpoint-url="$ENDPOINT" s3 cp /data/videos.json "s3://$BUCKET_NAME/data/videos.json"
fi

if [ -f /data/output.json ]; then
  aws --endpoint-url="$ENDPOINT" s3 cp /data/output.json "s3://$BUCKET_NAME/output.json"
fi

echo "[Floci Init] Storing secret in AWS Secrets Manager..."
aws --endpoint-url="$ENDPOINT" secretsmanager create-secret \
  --name "ai-video-assistant/deepseek-api-key" \
  --description "DeepSeek API Key for AI Video Assistant" \
  --secret-string "{\"DEEPSEEK_API_KEY\":\"${DEEPSEEK_API_KEY}\"}" || \
aws --endpoint-url="$ENDPOINT" secretsmanager put-secret-value \
  --secret-id "ai-video-assistant/deepseek-api-key" \
  --secret-string "{\"DEEPSEEK_API_KEY\":\"${DEEPSEEK_API_KEY}\"}" || true

echo "[Floci Init] Storing configuration in AWS SSM Parameter Store..."
aws --endpoint-url="$ENDPOINT" ssm put-parameter \
  --name "/ai-video-assistant/RAG_TOP_K" \
  --value "6" \
  --type "String" \
  --overwrite || true

echo "[Floci Init] Verification:"
echo "--- S3 Buckets ---"
aws --endpoint-url="$ENDPOINT" s3 ls
echo "--- S3 Files in $BUCKET_NAME ---"
aws --endpoint-url="$ENDPOINT" s3 ls "s3://$BUCKET_NAME/data/" || true
aws --endpoint-url="$ENDPOINT" s3 ls "s3://$BUCKET_NAME/" || true
echo "--- Secrets Manager ---"
aws --endpoint-url="$ENDPOINT" secretsmanager list-secrets || true

echo "[Floci Init] Local AWS resource provisioning completed successfully!"
