<?php
require __DIR__ . '/config.php';
require_method('POST');

$token = client_token();
$in    = json_body();

$venue    = (string)($in['venueId'] ?? '');
$name     = (string)($in['name'] ?? '');
$date     = (string)($in['date'] ?? '');
$start    = $in['start'] ?? null;
$duration = $in['duration'] ?? null;

if (!preg_match('/^[a-z0-9_-]{1,30}$/', $venue)) fail('Lapangan tidak valid.');
if (!preg_match('/^\d{4}-\d{2}-\d{2}$/', $date) || !checkdate((int)substr($date, 5, 2), (int)substr($date, 8, 2), (int)substr($date, 0, 4))) fail('Tanggal tidak valid.');
if (!is_int($start) || !is_int($duration)) fail('Jam main dan lama main harus bilangan bulat.');

$pdo = db();
try {
    $pdo->prepare('CALL sp_create_booking(?, ?, ?, ?, ?, ?, @booking_id)')
        ->execute([$venue, $name, $date, $start, $duration, $token]);
    $id = $pdo->query('SELECT @booking_id')->fetchColumn();
} catch (PDOException $e) {
    // SQLSTATE 45000 = pesan validasi dari stored procedure (aman ditampilkan).
    if ($e->getCode() === '45000') fail($e->errorInfo[2] ?? 'Booking gagal.', 422);
    throw $e;
}

$st = $pdo->prepare('SELECT * FROM v_bookings WHERE id = ?');
$st->execute([$id]);
respond(booking_from_row($st->fetch()), 201);
