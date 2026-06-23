terraform {
  required_version = ">= 1.0"
}

provider "aws" {
  region = "eu-central-1"
}

# INTENTIONAL: public S3 bucket - Checkov CKV_AWS_20
resource "aws_s3_bucket" "payment_data" {
  bucket = "payment-api-lab-data"
}

resource "aws_s3_bucket_public_access_block" "payment_data" {
  bucket = aws_s3_bucket.payment_data.id

  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}

# INTENTIONAL: open security group - Checkov CKV_AWS_23
resource "aws_security_group" "payment_api" {
  name        = "payment-api-sg"
  description = "Payment API security group"

  ingress {
    from_port   = 0
    to_port     = 65535
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}
