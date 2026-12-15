# The bucket was created before the shared module, as a single resource. It
# is the same bucket, now keyed by name: these move the state only.

moved {
  from = aws_s3_bucket.app
  to   = aws_s3_bucket.app["sdk-monster-mash"]
}

moved {
  from = aws_s3_bucket_public_access_block.app
  to   = aws_s3_bucket_public_access_block.app["sdk-monster-mash"]
}

moved {
  from = aws_s3_bucket_ownership_controls.app
  to   = aws_s3_bucket_ownership_controls.app["sdk-monster-mash"]
}

moved {
  from = aws_s3_bucket_server_side_encryption_configuration.app
  to   = aws_s3_bucket_server_side_encryption_configuration.app["sdk-monster-mash"]
}

moved {
  from = aws_s3_bucket_cors_configuration.app
  to   = aws_s3_bucket_cors_configuration.app["sdk-monster-mash"]
}

moved {
  from = aws_s3_bucket_policy.app
  to   = aws_s3_bucket_policy.app["sdk-monster-mash"]
}
