<?php
// Jam yang sudah terisi untuk satu lapangan pada satu tanggal.
require __DIR__ . '/config.php';
require_method('GET');

$venue = $_GET['venue'] ?? '';
$date  = $_GET['date'] ?? '';
if (!preg_match('/^[a-z0-9_-]{1,30}$/', $venue) || !preg_match('/^\d{4}-\d{2}-\d{2}$/', $date)) {
    fail('Parameter venue atau date tidak valid.');
}

$st = db()->prepare('SELECT hour FROM booking_slots WHERE venue_id = ? AND play_date = ? ORDER BY hour');
$st->execute([$venue, $date]);
respond(['occupied' => array_map('intval', $st->fetchAll(PDO::FETCH_COLUMN))]);
