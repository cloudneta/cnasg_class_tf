############################
# Config Recorder IAM Role #
############################

resource "aws_iam_role" "config_role" {
  name = "cnasg-config-recorder-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "config.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = {
    Name = "cnasg-config-recorder-role"
  }
}

resource "aws_iam_role_policy_attachment" "config_role_policy" {
  role       = aws_iam_role.config_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWS_ConfigRole"
}


##############################
# Remediation IAM Role       #
##############################

resource "aws_iam_role" "remediation_role" {
  name = "cnasg-config-remediation-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "ssm.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = {
    Name = "cnasg-config-remediation-role"
  }
}

resource "aws_iam_role_policy" "remediation_inline_policy" {
  name = "cnasg-remediation-policy"
  role = aws_iam_role.remediation_role.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "IAMRemediation"
        Effect = "Allow"
        Action = [
          "iam:GetPolicy",
          "iam:ListEntitiesForPolicy",
          "iam:DetachUserPolicy",
          "iam:DetachRolePolicy",
          "iam:DetachGroupPolicy",
          "iam:DeleteUserPolicy",
          "iam:ListAttachedUserPolicies",
          "iam:ListUserPolicies",
          "iam:ListUsers"
        ]
        Resource = "*"
      },
      {
        Sid    = "EC2Remediation"
        Effect = "Allow"
        Action = [
          "ec2:DescribeSecurityGroups",
          "ec2:RevokeSecurityGroupIngress"
        ]
        Resource = "*"
      },
      {
        Sid    = "ConfigHistory"
        Effect = "Allow"
        Action = [
          "config:GetResourceConfigHistory"
        ]
        Resource = "*"
      }
    ]
  })
}


##############################
# Amazon Q Chatbot IAM Role  #
##############################

resource "aws_iam_role" "chatbot_role" {
  name = "cnasg-chatbot-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "chatbot.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = {
    Name = "cnasg-chatbot-role"
  }
}

resource "aws_iam_role_policy_attachment" "chatbot_role_policy" {
  role       = aws_iam_role.chatbot_role.name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}