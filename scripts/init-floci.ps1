# PowerShell script to initialize local AWS resources inside Floci emulator
param (
    [string]$Endpoint = "http://localhost:4566",
    [string]$Region = "us-east-1",
    [string]$BucketName = "ai-video-assistant-knowledge-base",
    [string]$DeepseekApiKey = "your_deepseek_api_key"
)

Write-Host ">>> Configuring Local AWS Environment on Floci ($Endpoint)..." -ForegroundColor Cyan

$env:AWS_ACCESS_KEY_ID = "test"
$env:AWS_SECRET_ACCESS_KEY = "test"
$env:AWS_DEFAULT_REGION = $Region

# 1. Create S3 Bucket
Write-Host "Creating S3 bucket '$BucketName'..." -ForegroundColor Yellow
aws --endpoint-url=$Endpoint s3 mb "s3://$BucketName"

# 2. Upload catalog and transcripts
Write-Host "Uploading data files to S3..." -ForegroundColor Yellow
if (Test-Path "data/videos.json") {
    aws --endpoint-url=$Endpoint s3 cp "data/videos.json" "s3://$BucketName/data/videos.json"
}
if (Test-Path "output.json") {
    aws --endpoint-url=$Endpoint s3 cp "output.json" "s3://$BucketName/output.json"
}

# 3. Store Secret
Write-Host "Storing Secret in Secrets Manager..." -ForegroundColor Yellow
aws --endpoint-url=$Endpoint secretsmanager create-secret `
    --name "ai-video-assistant/deepseek-api-key" `
    --secret-string "{\`"DEEPSEEK_API_KEY\`":\`"$DeepseekApiKey\`"}"

# 4. Store SSM Parameter
Write-Host "Storing SSM Parameter..." -ForegroundColor Yellow
aws --endpoint-url=$Endpoint ssm put-parameter `
    --name "/ai-video-assistant/RAG_TOP_K" `
    --value "6" `
    --type "String" `
    --overwrite

Write-Host ">>> Verifying Floci Resources..." -ForegroundColor Green
aws --endpoint-url=$Endpoint s3 ls
aws --endpoint-url=$Endpoint secretsmanager list-secrets

Write-Host ">>> Local Floci initialization complete!" -ForegroundColor Green
