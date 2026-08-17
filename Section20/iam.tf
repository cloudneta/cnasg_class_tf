######################################################
# [시나리오 3] 와일드카드 IAM 정책 - FSBP IAM.*         #
# Action: "*", Resource: "*" 관리자급 권한을 커스텀 정책으로 생성 #
# IAM은 태그 기반 GetResources 조회가 안 되므로            #
# 이름 프리픽스(cnasg-vuln-)로 스코프를 대신 표시            #
######################################################

resource "aws_iam_policy" "cnasg_vuln_wildcard" {
  name        = "cnasg-vuln-wildcard-policy"
  description = "VULNERABLE: wildcard Action/Resource admin-equivalent policy"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "VulnerableWildcard"
        Effect   = "Allow"
        Action   = "*"
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_user" "cnasg_vuln_dummy_user" {
  name = "cnasg-vuln-dummy-user"
}

resource "aws_iam_user_policy_attachment" "cnasg_vuln_attach" {
  user       = aws_iam_user.cnasg_vuln_dummy_user.name
  policy_arn = aws_iam_policy.cnasg_vuln_wildcard.arn
}
