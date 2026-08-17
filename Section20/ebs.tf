######################################################
# [시나리오 7] 퍼블릭 공유 EBS 스냅샷 - FSBP EC2.1        #
######################################################

resource "aws_ebs_volume" "cnasg_vuln_source" {
  availability_zone = var.AvailabilityZone
  size              = 1 # 실습용 최소 크기

  tags = {
    Name = "cnasg-vuln-ebs-source-volume"
  }
}

resource "aws_ebs_snapshot" "cnasg_vuln_public_snapshot" {
  volume_id = aws_ebs_volume.cnasg_vuln_source.id

  tags = {
    Name = "cnasg-vuln-public-snapshot"
  }
}

# ⚠️ 확인 필요: aws_snapshot_create_volume_permission 리소스가
# group = "all"(퍼블릭 공유)을 네이티브로 지원하는지 최신 프로바이더
# 문서에서 확실히 확인하지 못했습니다. 아래 두 방식 중 하나를 실제
# terraform plan/apply로 테스트해보고 되는 쪽을 채택해 주세요.

# --- 방식 A: 네이티브 리소스 (동작 여부 미검증) ---
# resource "aws_snapshot_create_volume_permission" "cnasg_vuln_public" {
#   snapshot_id = aws_ebs_snapshot.cnasg_vuln_public_snapshot.id
#   group       = "all"
# }

# --- 방식 B: AWS CLI 직접 호출 (공식 CLI 옵션으로 확실히 동작) ---
resource "null_resource" "cnasg_vuln_snapshot_public" {
  triggers = {
    snapshot_id = aws_ebs_snapshot.cnasg_vuln_public_snapshot.id
  }

  provisioner "local-exec" {
    command = "aws ec2 modify-snapshot-attribute --snapshot-id ${aws_ebs_snapshot.cnasg_vuln_public_snapshot.id} --attribute createVolumePermission --operation-type add --group-names all --region ${var.TargetRegion}"
  }
}
