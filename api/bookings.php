<?php
// Daftar "Booking saya" milik browser ini.
require __DIR__ . '/config.php';
require_method('GET');

$token = client_token();
$st = db()->prepare('SELECT ' . BOOKING_COLUMNS . ' FROM bookings WHERE client_token = ? ORDER BY created_at, id');
$st->execute([$token]);
respond(array_map('booking_from_row', $st->fetchAll()));
