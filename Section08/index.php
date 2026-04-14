<?php
// ===============================
// Basic Info
// ===============================
$hostname  = gethostname();
$server_ip = $_SERVER['SERVER_ADDR'] ?? '-';

// ===============================
// API Config (환경변수 기반)
// ===============================
$api_url = getenv('API_URL');

// ===============================
// API URL 표시용 파싱/정재
// ===============================
$api_ip   = '-';

if ($api_url) {
  $u = parse_url($api_url);
  if (!isset($u['host'])) {
    $u = parse_url("http://" . $api_url);
  }

  if (isset($u['host'])) {
    $resolved = gethostbyname($u['host']);
    if ($resolved) {
      $api_ip = $resolved;
    }
  }
}


// ===============================
// API Call + Parse
// ===============================
$api_connected = false;
$products = [];

if ($api_url) {
  $ctx = stream_context_create([
    'http' => [
      'timeout' => 2,
    ]
  ]);

  $json = @file_get_contents($api_url, false, $ctx);

  if ($json !== false) {
    $decoded = json_decode($json, true);
    if (is_array($decoded)) {
      $api_connected = true;
      $products = $decoded;
    }
  }
}

// 상태 표시용
$db_status_text = $api_connected ? "✅ CONNECTED" : "❌ DISCONNECTED";
?>

<!DOCTYPE html>
<html lang="ko">
<head>
<meta charset="UTF-8" />
<title>총각네 과일 가게 (CNASG 섹션 8 데모)</title>
<style>
  :root { --border:#e5e7eb; --muted:#6b7280; }
  body {
    font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto,
                 "Apple SD Gothic Neo", "Noto Sans KR", sans-serif;
    margin: 0;
    background: #ffffff;
    color: #111827;
  }
  .wrap { max-width: 920px; margin: 0 auto; padding: 56px 28px; }
  .title { font-size: 42px; font-weight: 800; margin: 0 0 32px; }

  .card {
    border: 1px solid var(--border);
    border-radius: 12px;
    padding: 20px;
    margin-bottom: 32px;
  }
  .card h2 { margin: 0 0 16px; font-size: 22px; }

  ul { list-style: none; padding: 0; margin: 0; }
  li { display: flex; justify-content: space-between; padding: 8px 0; }
  .k { color: var(--muted); }
  .v { font-weight: 700; }

  table {
    width: 100%;
    border-collapse: collapse;
    border: 1px solid var(--border);
    border-radius: 12px;
    overflow: hidden;
  }
  th, td { padding: 12px 14px; border-bottom: 1px solid var(--border); }
  th { background: #f9fafb; text-align: left; }
  tr:last-child td { border-bottom: 0; }
  .price { text-align: right; }

  .msg {
    border: 1px solid var(--border);
    background: #f9fafb;
    padding: 16px;
    border-radius: 12px;
  }
  .mono { font-family: ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, "Liberation Mono", "Courier New", monospace; }
</style>
</head>
<body>
<div class="wrap">

  <h1 class="title">총각네 과일 가게 (CNASG 섹션 8 데모)</h1>

  <div class="card">
    <h2>서비스 상태</h2>
    <ul>
      <li><span class="k">Web Server Name</span><span class="v"><?php echo htmlspecialchars($hostname); ?></span></li>
      <li><span class="k">Web Server IP</span><span class="v"><?php echo htmlspecialchars($server_ip); ?></span></li>

      <li><span class="k">DB Connection</span><span class="v"><?php echo $db_status_text; ?></span></li>
      <li><span class="k">DB API IP</span><span class="v mono"><?php echo htmlspecialchars($api_ip); ?></span></li>

    </ul>
  </div>

  <div class="card">
    <h2>과일 가격 정보</h2>

    <?php if ($api_connected && count($products) > 0): ?>
      <table>
        <tr>
          <th>상품</th>
          <th class="price">가격(원)</th>
        </tr>
        <?php foreach ($products as $p): ?>
        <tr>
          <td><?php echo htmlspecialchars($p['name']); ?></td>
          <td class="price"><?php echo number_format((int)$p['price']); ?></td>
        </tr>
        <?php endforeach; ?>
      </table>
    <?php else: ?>
      <div class="msg">상품 정보를 불러올 수 없습니다.</div>
    <?php endif; ?>

  </div>

</div>
</body>
</html>