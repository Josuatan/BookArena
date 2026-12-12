SET NAMES utf8mb4;

DROP TABLE IF EXISTS favorites, booking_slots, bookings, venue_images, venue_amenities,
                     venues, amenities, sports, areas;

CREATE TABLE areas (
  id    TINYINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name  VARCHAR(50) NOT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_areas_name (name)
) DEFAULT CHARSET=utf8mb4;

CREATE TABLE sports (
  id    TINYINT UNSIGNED NOT NULL AUTO_INCREMENT,
  code  VARCHAR(20) NOT NULL,
  name  VARCHAR(50) NOT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_sports_code (code)
) DEFAULT CHARSET=utf8mb4;

CREATE TABLE amenities (
  id    SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name  VARCHAR(50) NOT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_amenities_name (name)
) DEFAULT CHARSET=utf8mb4;

CREATE TABLE venues (
  id             VARCHAR(30) NOT NULL,
  name           VARCHAR(100) NOT NULL,
  sport_id       TINYINT UNSIGNED NOT NULL,
  area_id        TINYINT UNSIGNED NOT NULL,
  district       VARCHAR(60) NOT NULL,
  rating         DECIMAL(2,1) NOT NULL DEFAULT 0.0,
  price_regular  INT UNSIGNED NOT NULL,
  price_peak     INT UNSIGNED NOT NULL,
  peak_start     TINYINT UNSIGNED NOT NULL DEFAULT 18,
  promo_percent  TINYINT UNSIGNED NOT NULL DEFAULT 0,
  open_hour      TINYINT UNSIGNED NOT NULL DEFAULT 8,
  close_hour     TINYINT UNSIGNED NOT NULL DEFAULT 22,
  sort_order     TINYINT UNSIGNED NOT NULL DEFAULT 0,
  is_active      TINYINT(1) NOT NULL DEFAULT 1,
  created_at     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_venues_filter (is_active, sport_id, area_id),
  KEY idx_venues_sort (sort_order)
) DEFAULT CHARSET=utf8mb4;

CREATE TABLE venue_amenities (
  venue_id    VARCHAR(30) NOT NULL,
  amenity_id  SMALLINT UNSIGNED NOT NULL,
  sort_order  TINYINT UNSIGNED NOT NULL DEFAULT 0,
  PRIMARY KEY (venue_id, amenity_id)
) DEFAULT CHARSET=utf8mb4;

CREATE TABLE venue_images (
  id          INT UNSIGNED NOT NULL AUTO_INCREMENT,
  venue_id    VARCHAR(30) NOT NULL,
  path        VARCHAR(255) NOT NULL,
  sort_order  TINYINT UNSIGNED NOT NULL DEFAULT 0,
  PRIMARY KEY (id),
  UNIQUE KEY uq_venue_image_order (venue_id, sort_order)
) DEFAULT CHARSET=utf8mb4;

CREATE TABLE bookings (
  id              VARCHAR(30) NOT NULL,            -- kode booking 8 karakter huruf+angka
  venue_id        VARCHAR(30) NOT NULL,
  client_token    CHAR(32) NOT NULL,               -- pengenal browser pemesan (tanpa login)
  customer_name   VARCHAR(80) NOT NULL,
  play_date       DATE NOT NULL,
  start_hour      TINYINT UNSIGNED NOT NULL,
  duration_hours  TINYINT UNSIGNED NOT NULL,
  subtotal        INT UNSIGNED NOT NULL,
  discount        INT UNSIGNED NOT NULL DEFAULT 0,
  total           INT UNSIGNED NOT NULL,
  status          ENUM('active','cancelled') NOT NULL DEFAULT 'active',
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  cancelled_at    TIMESTAMP NULL DEFAULT NULL,
  PRIMARY KEY (id),
  KEY idx_bookings_venue_date (venue_id, play_date, status),
  KEY idx_bookings_client (client_token, created_at)
) DEFAULT CHARSET=utf8mb4;

-- Satu baris per jam yang dipesan. UNIQUE KEY = penjaga anti double-booking
-- di level database (berlaku di semua jenis tabel, termasuk hosting gratis).
CREATE TABLE booking_slots (
  booking_id  VARCHAR(30) NOT NULL,
  venue_id    VARCHAR(30) NOT NULL,
  play_date   DATE NOT NULL,
  hour        TINYINT UNSIGNED NOT NULL,
  PRIMARY KEY (booking_id, hour),
  UNIQUE KEY uq_slot (venue_id, play_date, hour)
) DEFAULT CHARSET=utf8mb4;

CREATE TABLE favorites (
  client_token  CHAR(32) NOT NULL,
  venue_id      VARCHAR(30) NOT NULL,
  created_at    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (client_token, venue_id)
) DEFAULT CHARSET=utf8mb4;

-- ---------------------------------------------------------------------
-- DATA AWAL
-- ---------------------------------------------------------------------
INSERT INTO areas (id, name) VALUES (1,'Jakarta Selatan'), (2,'Jakarta Barat'), (3,'Jakarta Timur');
INSERT INTO sports (id, code, name) VALUES (1,'futsal','Futsal'), (2,'badminton','Bulu tangkis');
INSERT INTO amenities (id, name) VALUES
  (1,'Rumput sintetis'), (2,'Indoor'), (3,'Parkir'), (4,'Lantai vinyl'), (5,'Ruang ganti'), (6,'Kantin');

INSERT INTO venues
 (id, name, sport_id, area_id, district, rating, price_regular, price_peak, promo_percent, sort_order) VALUES
 ('arena',   'Arena Futsal Kemang',    1, 1, 'Kemang',      4.9, 75000, 100000, 10, 1),
 ('rally',   'Rally Badminton Club',   2, 1, 'Cilandak',    4.8, 50000,  75000,  0, 2),
 ('kickoff', 'Kickoff Futsal Center',  1, 2, 'Kebon Jeruk', 4.7, 65000,  90000, 10, 3),
 ('smash',   'Smash House Badminton',  2, 2, 'Kembangan',   4.9, 55000,  80000, 10, 4),
 ('extra',   'Extra Time Futsal',      1, 3, 'Duren Sawit', 4.8, 60000,  85000,  0, 5),
 ('shuttle', 'Shuttle Space',          2, 3, 'Rawamangun',  4.7, 45000,  70000,  0, 6);

INSERT INTO venue_amenities (venue_id, amenity_id, sort_order) VALUES
 ('arena',1,1),('arena',2,2),('arena',3,3),
 ('rally',4,1),('rally',2,2),('rally',5,3),
 ('kickoff',1,1),('kickoff',2,2),('kickoff',6,3),
 ('smash',4,1),('smash',2,2),('smash',3,3),
 ('extra',1,1),('extra',2,2),('extra',5,3),
 ('shuttle',4,1),('shuttle',2,2),('shuttle',6,3);

INSERT INTO venue_images (venue_id, path, sort_order) VALUES
 ('arena',  'assets/futsal.png',    0), ('arena',  'assets/arena-2.png',   1),
 ('rally',  'assets/badminton.png', 0), ('rally',  'assets/rally-2.png',   1),
 ('kickoff','assets/kickoff-1.png', 0), ('kickoff','assets/kickoff-2.png', 1),
 ('smash',  'assets/smash-1.png',   0), ('smash',  'assets/smash-2.png',   1),
 ('extra',  'assets/extra-1.png',   0), ('extra',  'assets/extra-2.png',   1),
 ('shuttle','assets/shuttle-1.png', 0), ('shuttle','assets/shuttle-2.png', 1);
