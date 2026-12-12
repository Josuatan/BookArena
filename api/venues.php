<?php
require __DIR__ . '/config.php';
require_method('GET');

$pdo = db();
$rows = $pdo->query(
    'SELECT v.*, s.code AS sport, a.name AS area
       FROM venues v
       JOIN sports s ON s.id = v.sport_id
       JOIN areas  a ON a.id = v.area_id
      WHERE v.is_active = 1
      ORDER BY v.sort_order'
)->fetchAll();

$amenities = [];
foreach ($pdo->query(
    'SELECT va.venue_id, am.name FROM venue_amenities va
       JOIN amenities am ON am.id = va.amenity_id ORDER BY va.venue_id, va.sort_order'
)->fetchAll() as $r) $amenities[$r['venue_id']][] = $r['name'];

$images = [];
foreach ($pdo->query('SELECT venue_id, path FROM venue_images ORDER BY venue_id, sort_order')->fetchAll() as $r) {
    $images[$r['venue_id']][] = $r['path'];
}

respond(array_map(function ($r) use ($amenities, $images) {
    $imgs = $images[$r['id']] ?? [];
    return [
        'id'        => $r['id'],
        'name'      => $r['name'],
        'sport'     => $r['sport'],
        'area'      => $r['area'],
        'district'  => $r['district'],
        'rating'    => (float)$r['rating'],
        'price'     => (int)$r['price_regular'],
        'peak'      => (int)$r['price_peak'],
        'promo'     => (int)$r['promo_percent'] > 0,
        'amenities' => $amenities[$r['id']] ?? [],
        'image'     => $imgs[0] ?? null,
        'images'    => $imgs,
    ];
}, $rows));
