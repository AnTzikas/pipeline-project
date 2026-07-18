#Backup bucket
resource "aws_s3_bucket" "backups" {
  bucket        = var.backup_bucket_name
  force_destroy = true #empty the bucket before desroying
}

resource "aws_s3_bucket_public_access_block" "backups" {
  bucket                  = aws_s3_bucket.backups.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_lifecycle_configuration" "backups" {
  bucket = aws_s3_bucket.backups.id
  rule {
    id     = "expire-old-backups"
    status = "Enabled"
    filter {}
    expiration { days = var.backup_retention_days } # auto-delete backups older than N days
  }
}

#Least-privilege IAM user: only this bucket
resource "aws_iam_user" "backup" {
  name = "${var.name_prefix}-pg-backup"
}

resource "aws_iam_user_policy" "backup" {
  name = "${var.name_prefix}-pg-backup-s3"
  user = aws_iam_user.backup.name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["s3:ListBucket", "s3:GetBucketLocation"]
        Resource = aws_s3_bucket.backups.arn
      },
      {
        Effect   = "Allow"
        Action   = ["s3:PutObject", "s3:GetObject", "s3:DeleteObject"]
        Resource = "${aws_s3_bucket.backups.arn}/*"
      }
    ]
  })
}

resource "aws_iam_access_key" "backup" {
  user = aws_iam_user.backup.name
}