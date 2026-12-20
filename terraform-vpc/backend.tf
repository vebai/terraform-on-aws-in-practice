# Partial S3 backend: initialise with the intended bucket, key, Region and locking settings.
# A fresh local-state lab temporarily disables this declaration in its own checkout only.
# See Chapter 6 before migrating or changing an existing backend.
terraform {
  backend "s3" {}
}
