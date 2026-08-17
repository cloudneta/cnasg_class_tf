######################################################
# [시나리오 5] 단일 리전 CloudTrail - FSBP CloudTrail.1  #
# FSBP CloudTrail.1은 "멀티 리전 트레일이 최소 1개 이상    #
# 있어야 함"을 요구 - 의도적으로 is_multi_region_trail=false #
# (섹션 13~14 콜백)                                     #
######################################################

resource "aws_s3_bucket" "cnasg_vuln_trail_logs" {
  bucket = "cnasg-${var.NickName}-vuln-trail"
  force_destroy = true

  tags = {
    Name = "cnasg-vuln-trail-logs"
  }
}

resource "aws_s3_bucket_policy" "cnasg_vuln_trail_logs" {
  bucket = aws_s3_bucket.cnasg_vuln_trail_logs.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AWSCloudTrailAclCheck"
        Effect    = "Allow"
        Principal = { Service = "cloudtrail.amazonaws.com" }
        Action    = "s3:GetBucketAcl"
        Resource  = aws_s3_bucket.cnasg_vuln_trail_logs.arn
      },
      {
        Sid       = "AWSCloudTrailWrite"
        Effect    = "Allow"
        Principal = { Service = "cloudtrail.amazonaws.com" }
        Action    = "s3:PutObject"
        Resource  = "${aws_s3_bucket.cnasg_vuln_trail_logs.arn}/AWSLogs/*"
        Condition = {
          StringEquals = { "s3:x-amz-acl" = "bucket-owner-full-control" }
        }
      }
    ]
  })
}

resource "aws_cloudtrail" "cnasg_vuln_single_region" {
  name                          = "cnasg-vuln-single-region-trail"
  s3_bucket_name                = aws_s3_bucket.cnasg_vuln_trail_logs.id
  is_multi_region_trail         = false # VULNERABLE: 이 리전 외 이벤트는 기록 안 됨
  include_global_service_events = false
  enable_logging                = true

  depends_on = [aws_s3_bucket_policy.cnasg_vuln_trail_logs]

  tags = {
    Name = "cnasg-vuln-single-region-trail"
  }
}
