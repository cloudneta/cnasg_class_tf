##################################################
# CN-WORKER IAM Role (전체 Case 실행 권한)        #
##################################################

data "aws_caller_identity" "current" {}

resource "aws_iam_role" "cn_worker_role" {
  name = "cnasg-${var.NickName}-cn-worker-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy" "cn_worker_policy" {
  name = "cnasg-${var.NickName}-cn-worker-policy"
  role = aws_iam_role.cn_worker_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "CloudTrailControl"
        Effect = "Allow"
        Action = [
          "cloudtrail:StopLogging",
          "cloudtrail:StartLogging",
          "cloudtrail:DeleteTrail",
          "cloudtrail:DescribeTrails",
          "cloudtrail:GetTrailStatus"
        ]
        Resource = "*"
      },
      {
        Sid    = "ToggleS3PublicAccessBlock"
        Effect = "Allow"
        Action = [
          "s3:PutBucketPublicAccessBlock",
          "s3:GetBucketPublicAccessBlock"
        ]
        Resource = "*"
      },
      {
        Sid    = "ToggleS3Logging"
        Effect = "Allow"
        Action = [
          "s3:PutBucketLogging",
          "s3:GetBucketLogging"
        ]
        Resource = "*"
      },
      {
        Sid    = "ExfilTest"
        Effect = "Allow"
        Action = [
          "s3:GetObject"
        ]
        Resource = "*"
      },
      {
        Sid    = "AnonymousAccessGrant"
        Effect = "Allow"
        Action = [
          "s3:PutBucketPolicy",
          "s3:GetBucketPolicy"
        ]
        Resource = "*"
      },
      {
        Sid    = "PersistenceCreateUser"
        Effect = "Allow"
        Action = [
          "iam:CreateUser",
          "iam:CreateAccessKey",
          "iam:DeleteUser",
          "iam:DeleteAccessKey",
          "iam:ListAccessKeys"
        ]
        Resource = "*"
      },
      {
        Sid    = "CredentialExfilPattern"
        Effect = "Allow"
        Action = [
          "iam:ListUsers",
          "ec2:DescribeInstances",
          "s3:ListAllMyBuckets"
        ]
        Resource = "*"
      },
      {
        Sid      = "WhoAmI"
        Effect   = "Allow"
        Action   = "sts:GetCallerIdentity"
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_instance_profile" "cn_worker_profile" {
  name = "cnasg-${var.NickName}-cn-worker-profile"
  role = aws_iam_role.cn_worker_role.name
}