<?php
require __DIR__ . '/config.php';
require_method('POST');

$token = client_token();
$id    = (string)(json_body()['id'] ?? '');
if (!preg_match('/^[0-9A-Z]{4,30}$/', $id)) fail('Kode booking tidak valid.');

try {
    db()->prepare('CALL sp_cancel_booking(?, ?)')->execute([$id, $token]);
} catch (PDOException $e) {
    if ($e->getCode() === '45000') fail($e->errorInfo[2] ?? 'Pembatalan gagal.', 422);
    throw $e;
}
respond(['ok' => true]);
