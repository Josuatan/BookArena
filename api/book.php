<?php
// Membuat booking. Semua validasi dan perhitungan harga dilakukan di server.
require __DIR__ . '/config.php';
require_method('POST');

$token = client_token();
$in    = json_body();

$venueId  = (string)($in['venueId'] ?? '');
$name     = trim((string)($in['name'] ?? ''));
$date     = (string)($in['date'] ?? '');
$start    = $in['start'] ?? null;
$duration = $in['duration'] ?? null;

if (!preg_match('/^[a-z0-9_-]{1,30}$/', $venueId)) fail('Lapangan tidak valid.', 422);
if ($name === '') fail('Nama pemesan wajib diisi.', 422);
if (preg_match_all('/./us', $name) > 80) fail('Nama pemesan maksimal 80 karakter.', 422);
if (!preg_match('/^(\d{4})-(\d{2})-(\d{2})$/', $date, $m) || !checkdate((int)$m[2], (int)$m[3], (int)$m[1])) fail('Tanggal tidak valid.', 422);
if (!is_int($start)) fail('Pilih jam main yang tersedia terlebih dahulu.', 422);
if (!is_int($duration) || $duration < 1 || $duration > 14) fail('Lama main harus bilangan bulat lebih dari 0, maksimal 14 jam.', 422);

$pdo = db();
$st = $pdo->prepare('SELECT * FROM venues WHERE id = ? AND is_active = 1');
$st->execute([$venueId]);
$venue = $st->fetch();
if (!$venue) fail('Lapangan tidak ditemukan.', 404);

$open = (int)$venue['open_hour']; $close = (int)$venue['close_hour'];
if ($start < $open || $start >= $close) fail('Pilih jam main yang tersedia terlebih dahulu.', 422);
if ($start + $duration > $close) fail('Durasi melewati jam tutup 22.00 WIB. Kurangi lama main.', 422);

$now = now_wib();
if ($date < $now->format('Y-m-d')) fail('Pilih tanggal main hari ini atau setelahnya.', 422);
if ($date === $now->format('Y-m-d') && $start <= (int)$now->format('G')) fail('Waktu tersebut sudah lewat. Pilih jadwal lain.', 422);

// Harga: jam >= peak_start memakai tarif peak; diskon promo dibulatkan.
$subtotal = 0;
for ($h = $start; $h < $start + $duration; $h++) {
    $subtotal += $h >= (int)$venue['peak_start'] ? (int)$venue['price_peak'] : (int)$venue['price_regular'];
}
$discount = (int)round($subtotal * (int)$venue['promo_percent'] / 100);
$total    = $subtotal - $discount;

// Simpan. Transaksi dipakai bila tabel mendukung; jika tidak (MyISAM),
// pembersihan manual di blok catch menjamin tidak ada data setengah jadi.
$id = null;
$pdo->beginTransaction();
try {
    for ($try = 0; $try < 5 && $id === null; $try++) {
        $candidate = strtoupper(bin2hex(random_bytes(4)));      // 8 karakter huruf+angka
        try {
            $pdo->prepare(
                'INSERT INTO bookings (id, venue_id, client_token, customer_name, play_date, start_hour, duration_hours, subtotal, discount, total)
                 VALUES (?,?,?,?,?,?,?,?,?,?)'
            )->execute([$candidate, $venueId, $token, $name, $date, $start, $duration, $subtotal, $discount, $total]);
            $id = $candidate;
        } catch (PDOException $e) {
            if (($e->errorInfo[1] ?? 0) != 1062) throw $e;     // 1062 = kode kebetulan kembar, coba lagi
        }
    }
    if ($id === null) throw new RuntimeException('Gagal membuat kode booking.');

    $slot = $pdo->prepare('INSERT INTO booking_slots (booking_id, venue_id, play_date, hour) VALUES (?,?,?,?)');
    for ($h = $start; $h < $start + $duration; $h++) $slot->execute([$id, $venueId, $date, $h]);

    if ($pdo->inTransaction()) $pdo->commit();
} catch (Throwable $e) {
    if ($pdo->inTransaction()) $pdo->rollBack();
    if ($id !== null) {                                         // pembersihan untuk tabel tanpa transaksi
        $pdo->prepare('DELETE FROM booking_slots WHERE booking_id = ?')->execute([$id]);
        $pdo->prepare('DELETE FROM bookings WHERE id = ?')->execute([$id]);
    }
    if ($e instanceof PDOException && ($e->errorInfo[1] ?? 0) == 1062) {
        fail('Slot sudah terisi. Pilih jam lain atau kurangi durasi.', 422);
    }
    throw $e;
}

$st = $pdo->prepare('SELECT ' . BOOKING_COLUMNS . ' FROM bookings WHERE id = ?');
$st->execute([$id]);
respond(booking_from_row($st->fetch()), 201);
