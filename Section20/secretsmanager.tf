######################################################
# [시나리오 6] 로테이션 미설정 Secrets Manager 시크릿    #
# aws_secretsmanager_secret_rotation 리소스를           #
# 아예 정의하지 않는 것 자체가 취약점 (기본값이 "로테이션 없음") #
# (섹션 12 콜백)                                        #
######################################################

resource "aws_secretsmanager_secret" "cnasg_vuln_no_rotation" {
  name        = "cnasg-${var.NickName}-vuln-no-rotation"
  description = "VULNERABLE: secret with no automatic rotation configured"
  recovery_window_in_days = 0

  tags = {
    Name = "cnasg-vuln-no-rotation-secret"
  }
}

resource "aws_secretsmanager_secret_version" "cnasg_vuln_no_rotation" {
  secret_id     = aws_secretsmanager_secret.cnasg_vuln_no_rotation.id
  secret_string = jsonencode({
    username = "demo-app-user"
    password = "ChangeMe-DemoOnly-123!"
  })
}
