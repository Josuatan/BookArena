<?php
require __DIR__ . '/config.php';
require_method('POST');

$token = client_token();
$id    = (string)(json_body()['id'] ?? '');
if (!preg_match('/^[0-9A-Z]{4,30}$/', $id)) fail('Kode booking tidak valid.', 422);

$pdo = db();
$st = $pdo->prepare('SELECT status, play_date, start_hour, duration_hours FROM bookings WHERE id = ? AND client_token = ?');
$st->execute([$id, $token]);
$b = $st->fetch();

if (!$b) fail('Booking tidak ditemukan.', 422);
if ($b['status'] === 'cancelled') fail('Booking sudah dibatalkan.', 422);

$end = new DateTime($b['play_date'] . ' 00:00:00', new DateTimeZone('Asia/Jakarta'));
$end->modify('+' . ((int)$b['start_hour'] + (int)$b['duration_hours']) . ' hours');
if ($end <= now_wib()) fail('Booking yang sudah selesai tidak dapat dibatalkan.', 422);

// Status dibatalkan dulu, lalu slot dikosongkan kembali.
$pdo->prepare("UPDATE bookings SET status = 'cancelled', cancelled_at = CURRENT_TIMESTAMP WHERE id = ? AND client_token = ?")->execute([$id, $token]);
$pdo->prepare('DELETE FROM booking_slots WHERE booking_id = ?')->execute([$id]);
respond(['ok' => true]);
