<?php
// Konfigurasi koneksi database — default XAMPP: user "root", tanpa password.
const DB_HOST = '127.0.0.1';
const DB_NAME = 'bookarena';
const DB_USER = 'root';
const DB_PASS = '';

header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: no-store');

function db(): PDO {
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

function respond($data, int $status = 200): never {
    http_response_code($status);
    echo json_encode($data, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    exit;
}

function fail(string $message, int $status = 400): never {
    respond(['error' => $message], $status);
}

function require_method(string $method): void {
    if ($_SERVER['REQUEST_METHOD'] !== $method) fail('Metode tidak diizinkan.', 405);
}

// Token browser (32 hex) dikirim frontend lewat header X-Client-Token.
function client_token(): string {
    $t = $_SERVER['HTTP_X_CLIENT_TOKEN'] ?? '';
    if (!preg_match('/^[a-f0-9]{32}$/', $t)) fail('Token klien tidak valid.', 401);
    return $t;
}

function json_body(): array {
    $d = json_decode(file_get_contents('php://input'), true);
    return is_array($d) ? $d : [];
}

function booking_from_row(array $r): array {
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

// Tangkap error tak terduga agar tidak membocorkan detail server.
set_exception_handler(function (Throwable $e) {
    error_log('[BookArena] ' . $e->getMessage());
    fail('Terjadi kesalahan pada server. Pastikan MySQL di XAMPP sudah menyala.', 500);
});
