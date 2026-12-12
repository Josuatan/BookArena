<?php
require __DIR__ . '/config.php';
require_method('GET');

$rows = db()->query('SELECT * FROM v_venues ORDER BY sort_order')->fetchAll();
$venues = array_map(fn($r) => [
    'id'        => $r['id'],
    'name'      => $r['name'],
    'sport'     => $r['sport'],
    'area'      => $r['area'],
    'district'  => $r['district'],
    'rating'    => (float)$r['rating'],
    'price'     => (int)$r['price'],
    'peak'      => (int)$r['peak'],
    'promo'     => (bool)$r['promo'],
    'amenities' => $r['amenities'] === null ? [] : explode('|', $r['amenities']),
    'image'     => $r['image'],
    'images'    => $r['images'] === null ? [] : explode('|', $r['images']),
], $rows);

respond($venues);
