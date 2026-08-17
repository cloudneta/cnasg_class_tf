######################################################
# [시나리오 1] 퍼블릭 S3 버킷 - FSBP S3.8              #
# 계정 기본값(Block Public Access 전체 차단)을 명시적으로 #
# 해제해야 재현되는 취약점 (2023년부터 계정 기본값은 차단) #
######################################################

resource "aws_s3_bucket" "cnasg_vuln_public" {
  bucket = "cnasg-${var.NickName}-vuln-public"
  force_destroy = true

  tags = {
    Name = "cnasg-vuln-public-bucket"
  }
}

resource "aws_s3_bucket_public_access_block" "cnasg_vuln_public" {
  bucket = aws_s3_bucket.cnasg_vuln_public.id

  # VULNERABLE: 전부 false로 해제
  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}

resource "aws_s3_bucket_policy" "cnasg_vuln_public" {
  bucket = aws_s3_bucket.cnasg_vuln_public.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "PublicReadGetObject"
        Effect    = "Allow"
        Principal = "*"
        Action    = "s3:GetObject"
        Resource  = "${aws_s3_bucket.cnasg_vuln_public.arn}/*"
      }
    ]
  })

  depends_on = [aws_s3_bucket_public_access_block.cnasg_vuln_public]
}
