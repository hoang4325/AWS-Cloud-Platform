output "state_bucket_name" {
  description = "Ten S3 bucket luu tru Terraform Remote State"
  value       = aws_s3_bucket.tf_state.bucket
}
