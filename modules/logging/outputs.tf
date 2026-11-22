output "bucket_name" {
  description = "Name of the log archive bucket."
  value       = aws_s3_bucket.this.id
}

output "bucket_arn" {
  description = "ARN of the log archive bucket."
  value       = aws_s3_bucket.this.arn
}

output "kms_key_arn" {
  description = "ARN of the CMK that encrypts the logs."
  value       = aws_kms_key.this.arn
}

output "trail_arn" {
  description = "ARN of the organization trail, or null when create_trail is false."
  value       = try(aws_cloudtrail.this[0].arn, null)
}
