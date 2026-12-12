<?php
// =====================================================================
//  Konfigurasi koneksi database.
//  XAMPP (lokal)   : biarkan default di bawah ini.
//  Hosting gratis  : isi dengan data dari panel hosting (menu MySQL Databases),
//                    misalnya DB_HOST = 'sql123.infinityfree.com'.
// =====================================================================
const DB_HOST = 'sql311.infinityfree.com';
const DB_NAME = 'if0_43680723_bookArena';
const DB_USER = 'if0_43680723';
const DB_PASS = 'Zw180807';

header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: no-store');

function db() {
    static $pdo = null;
    if ($pdo === null) {
        $pdo = new PDO(
            'mysql:host=' . DB_HOST . ';dbname=' . DB_NAME . ';charset=utf8mb4',
            DB_USER, DB_PASS,
            [
                PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
                PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
                PDO::ATTR_EMULATE_PREPARES   => false,
            ]
        );
    }
    return $pdo;
}

function respond($data, $status = 200) {
    http_response_code($status);
    echo json_encode($data, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    exit;
}

function fail($message, $status = 400) {
    respond(['error' => $message], $status);
}

function require_method($method) {
    if ($_SERVER['REQUEST_METHOD'] !== $method) fail('Metode tidak diizinkan.', 405);
}

// Token browser (32 hex) dikirim frontend lewat header X-Client-Token.
function client_token() {
    $t = $_SERVER['HTTP_X_CLIENT_TOKEN'] ?? '';
    if (!preg_match('/^[a-f0-9]{32}$/', $t)) fail('Token klien tidak valid.', 401);
    return $t;
}

function json_body() {
    $d = json_decode(file_get_contents('php://input'), true);
    return is_array($d) ? $d : [];
}

// Waktu Jakarta (WIB), tidak bergantung pada zona waktu server hosting.
function now_wib() {
    return new DateTime('now', new DateTimeZone('Asia/Jakarta'));
}

function booking_from_row($r) {
    return [
        'id'        => $r['id'],
        'venueId'   => $r['venue_id'],
        'name'      => $r['name'],
        'date'      => $r['date'],
        'start'     => (int)$r['start'],
        'duration'  => (int)$r['duration'],
        'total'     => (int)$r['total'],
        'status'    => $r['status'],
        'createdAt' => $r['created_at'],
    ];
}

// Kolom booking dengan nama alias yang dipakai booking_from_row().
const BOOKING_COLUMNS = 'id, venue_id, customer_name AS name, play_date AS date, start_hour AS start,
                         duration_hours AS duration, total, status, created_at';

// Tangkap error tak terduga agar tidak membocorkan detail server.
set_exception_handler(function ($e) {
    error_log('[BookArena] ' . $e->getMessage());
    fail('Terjadi kesalahan pada server. Pastikan database sudah di-import dan config.php benar.', 500);
});
