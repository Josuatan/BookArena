DROP DATABASE IF EXISTS bookarena;
CREATE DATABASE bookarena CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE bookarena;

SET NAMES utf8mb4;

-- ---------------------------------------------------------------------
-- 1. TABEL MASTER
-- ---------------------------------------------------------------------

CREATE TABLE areas (
  id    TINYINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name  VARCHAR(50) NOT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_areas_name (name)
) ENGINE=InnoDB;

CREATE TABLE sports (
  id    TINYINT UNSIGNED NOT NULL AUTO_INCREMENT,
  code  VARCHAR(20) NOT NULL,          -- 'futsal' | 'badminton' (dipakai frontend)
  name  VARCHAR(50) NOT NULL,          -- label tampilan
  PRIMARY KEY (id),
  UNIQUE KEY uq_sports_code (code)
) ENGINE=InnoDB;

CREATE TABLE amenities (
  id    SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name  VARCHAR(50) NOT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_amenities_name (name)
) ENGINE=InnoDB;

-- Jam operasional per slot (08.00 - 21.00, tiap baris = slot 1 jam)
CREATE TABLE hours (
  hour TINYINT UNSIGNED NOT NULL,
  PRIMARY KEY (hour)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 2. LAPANGAN (VENUE)
-- ---------------------------------------------------------------------

CREATE TABLE venues (
  id             VARCHAR(30) NOT NULL,              -- slug: 'arena', 'rally', ...
  name           VARCHAR(100) NOT NULL,
  sport_id       TINYINT UNSIGNED NOT NULL,
  area_id        TINYINT UNSIGNED NOT NULL,
  district       VARCHAR(60) NOT NULL,
  rating         DECIMAL(2,1) NOT NULL DEFAULT 0.0,
  price_regular  INT UNSIGNED NOT NULL,             -- tarif / jam sebelum jam peak
  price_peak     INT UNSIGNED NOT NULL,             -- tarif / jam mulai peak_start_hour
  peak_start     TINYINT UNSIGNED NOT NULL DEFAULT 18,
  promo_percent  TINYINT UNSIGNED NOT NULL DEFAULT 0,  -- 0 = tanpa promo, 10 = promo 10%
  open_hour      TINYINT UNSIGNED NOT NULL DEFAULT 8,
  close_hour     TINYINT UNSIGNED NOT NULL DEFAULT 22,
  sort_order     TINYINT UNSIGNED NOT NULL DEFAULT 0,  -- urutan "Rekomendasi"
  is_active      TINYINT(1) NOT NULL DEFAULT 1,
  created_at     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_venues_filter (is_active, sport_id, area_id),
  KEY idx_venues_sort (sort_order),
  CONSTRAINT fk_venues_sport FOREIGN KEY (sport_id) REFERENCES sports(id) ON UPDATE CASCADE,
  CONSTRAINT fk_venues_area  FOREIGN KEY (area_id)  REFERENCES areas(id)  ON UPDATE CASCADE,
  CONSTRAINT ck_venues_rating CHECK (rating BETWEEN 0 AND 5),
  CONSTRAINT ck_venues_promo  CHECK (promo_percent BETWEEN 0 AND 100),
  CONSTRAINT ck_venues_hours  CHECK (open_hour < close_hour AND close_hour <= 24)
) ENGINE=InnoDB;

CREATE TABLE venue_amenities (
  venue_id    VARCHAR(30) NOT NULL,
  amenity_id  SMALLINT UNSIGNED NOT NULL,
  sort_order  TINYINT UNSIGNED NOT NULL DEFAULT 0,
  PRIMARY KEY (venue_id, amenity_id),
  CONSTRAINT fk_va_venue   FOREIGN KEY (venue_id)   REFERENCES venues(id)    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_va_amenity FOREIGN KEY (amenity_id) REFERENCES amenities(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE venue_images (
  id          INT UNSIGNED NOT NULL AUTO_INCREMENT,
  venue_id    VARCHAR(30) NOT NULL,
  path        VARCHAR(255) NOT NULL,               -- mis. 'assets/futsal.png'
  sort_order  TINYINT UNSIGNED NOT NULL DEFAULT 0, -- 0 = foto cover
  PRIMARY KEY (id),
  UNIQUE KEY uq_venue_image_order (venue_id, sort_order),
  CONSTRAINT fk_vi_venue FOREIGN KEY (venue_id) REFERENCES venues(id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 3. BOOKING
-- ---------------------------------------------------------------------

CREATE TABLE bookings (
  id              VARCHAR(30) NOT NULL,            -- kode booking 8 karakter huruf+angka, mis. D33A5A7F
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
  KEY idx_bookings_created (created_at),
  KEY idx_bookings_client (client_token, created_at),
  CONSTRAINT fk_bookings_venue FOREIGN KEY (venue_id) REFERENCES venues(id) ON UPDATE CASCADE,
  CONSTRAINT ck_bookings_start    CHECK (start_hour >= 8),
  CONSTRAINT ck_bookings_duration CHECK (duration_hours BETWEEN 1 AND 14),
  CONSTRAINT ck_bookings_end      CHECK (start_hour + duration_hours <= 22),
  CONSTRAINT ck_bookings_total    CHECK (total = subtotal - discount)
) ENGINE=InnoDB;

-- Satu baris per jam yang dipesan. UNIQUE KEY di sini adalah "penjaga"
-- anti double-booking tingkat database: dua orang tidak mungkin
-- mendapatkan lapangan + tanggal + jam yang sama, walau submit bersamaan.
-- Saat booking dibatalkan, barisnya dihapus sehingga slot kembali kosong.
CREATE TABLE booking_slots (
  booking_id  VARCHAR(30) NOT NULL,
  venue_id    VARCHAR(30) NOT NULL,
  play_date   DATE NOT NULL,
  hour        TINYINT UNSIGNED NOT NULL,
  PRIMARY KEY (booking_id, hour),
  UNIQUE KEY uq_slot (venue_id, play_date, hour),
  CONSTRAINT fk_slots_booking FOREIGN KEY (booking_id) REFERENCES bookings(id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_slots_venue   FOREIGN KEY (venue_id)   REFERENCES venues(id)   ON UPDATE CASCADE,
  CONSTRAINT fk_slots_hour    FOREIGN KEY (hour)       REFERENCES hours(hour)
) ENGINE=InnoDB;

-- Favorit (frontend sekarang menyimpannya di localStorage; tabel ini
-- disiapkan agar backend bisa menyimpan per browser lewat token acak).
CREATE TABLE favorites (
  client_token  CHAR(32) NOT NULL,
  venue_id      VARCHAR(30) NOT NULL,
  created_at    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (client_token, venue_id),
  CONSTRAINT fk_fav_venue FOREIGN KEY (venue_id) REFERENCES venues(id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 4. DATA AWAL (sama persis dengan array VENUES di app.js)
-- ---------------------------------------------------------------------

INSERT INTO areas (id, name) VALUES
  (1,'Jakarta Selatan'), (2,'Jakarta Barat'), (3,'Jakarta Timur');

INSERT INTO sports (id, code, name) VALUES
  (1,'futsal','Futsal'), (2,'badminton','Bulu tangkis');

INSERT INTO hours (hour) VALUES (8),(9),(10),(11),(12),(13),(14),(15),(16),(17),(18),(19),(20),(21);

INSERT INTO amenities (id, name) VALUES
  (1,'Rumput sintetis'), (2,'Indoor'), (3,'Parkir'),
  (4,'Lantai vinyl'),    (5,'Ruang ganti'), (6,'Kantin');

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

-- ---------------------------------------------------------------------
-- 5. VIEW (siap dipakai PHP: SELECT * FROM v_venues ...)
-- ---------------------------------------------------------------------

-- Daftar lapangan = bentuk objek VENUES di frontend.
CREATE VIEW v_venues AS
SELECT
  v.id,
  v.name,
  s.code  AS sport,
  s.name  AS sport_label,
  a.name  AS area,
  v.district,
  v.rating,
  v.price_regular AS price,
  v.price_peak    AS peak,
  (v.promo_percent > 0) AS promo,
  v.promo_percent,
  ROUND(v.price_regular * (100 - v.promo_percent) / 100) AS price_after_promo,
  v.open_hour,
  v.close_hour,
  v.sort_order,
  (SELECT GROUP_CONCAT(am.name ORDER BY va.sort_order SEPARATOR '|')
     FROM venue_amenities va JOIN amenities am ON am.id = va.amenity_id
    WHERE va.venue_id = v.id) AS amenities,
  (SELECT GROUP_CONCAT(vi.path ORDER BY vi.sort_order SEPARATOR '|')
     FROM venue_images vi WHERE vi.venue_id = v.id) AS images,
  (SELECT vi.path FROM venue_images vi WHERE vi.venue_id = v.id ORDER BY vi.sort_order LIMIT 1) AS image
FROM venues v
JOIN sports s ON s.id = v.sport_id
JOIN areas  a ON a.id = v.area_id
WHERE v.is_active = 1;

-- Daftar "Booking saya" (status Selesai dihitung dari waktu Jakarta / WIB).
CREATE VIEW v_bookings AS
SELECT
  b.id,
  b.venue_id,
  v.name  AS venue_name,
  a.name  AS area,
  b.client_token,
  b.customer_name AS name,
  b.play_date     AS date,
  b.start_hour    AS start,
  b.duration_hours AS duration,
  b.subtotal, b.discount, b.total,
  b.status,
  CASE
    WHEN b.status = 'cancelled' THEN 'Dibatalkan'
    WHEN TIMESTAMP(b.play_date, MAKETIME(b.start_hour + b.duration_hours, 0, 0)) <= (UTC_TIMESTAMP() + INTERVAL 7 HOUR) THEN 'Selesai'
    ELSE 'Terkonfirmasi'
  END AS status_label,
  b.created_at
FROM bookings b
JOIN venues v ON v.id = b.venue_id
JOIN areas  a ON a.id = v.area_id;

-- ---------------------------------------------------------------------
-- 6. STORED PROCEDURE & FUNCTION (logika bisnis = sama dengan app.js)
-- ---------------------------------------------------------------------

DELIMITER $$

-- Harga sewa per jam: jam >= peak_start memakai tarif peak.
CREATE FUNCTION fn_hour_price(p_venue VARCHAR(30), p_hour INT) RETURNS INT UNSIGNED
READS SQL DATA
BEGIN
  DECLARE r INT UNSIGNED; DECLARE p INT UNSIGNED; DECLARE ps INT;
  SELECT price_regular, price_peak, peak_start INTO r, p, ps FROM venues WHERE id = p_venue;
  RETURN IF(p_hour >= ps, p, r);
END$$

-- Jadwal 1 lapangan di 1 tanggal: status 'available' | 'occupied' | 'passed'
-- dan harga per jam (sudah termasuk promo) — setara slotStatus() + calculatePrice().
-- Pemakaian: CALL sp_get_schedule('arena', '2026-12-20');
CREATE PROCEDURE sp_get_schedule(IN p_venue VARCHAR(30), IN p_date DATE)
BEGIN
  DECLARE now_wib DATETIME DEFAULT UTC_TIMESTAMP() + INTERVAL 7 HOUR;
  DECLARE promo TINYINT UNSIGNED;
  SELECT promo_percent INTO promo FROM venues WHERE id = p_venue AND is_active = 1;

  SELECT
    h.hour,
    CASE
      WHEN p_date < DATE(now_wib) OR (p_date = DATE(now_wib) AND h.hour <= HOUR(now_wib)) THEN 'passed'
      WHEN bs.booking_id IS NOT NULL THEN 'occupied'
      ELSE 'available'
    END AS status,
    fn_hour_price(p_venue, h.hour) AS price_before_promo,
    fn_hour_price(p_venue, h.hour) - ROUND(fn_hour_price(p_venue, h.hour) * promo / 100) AS price
  FROM hours h
  JOIN venues v ON v.id = p_venue AND h.hour >= v.open_hour AND h.hour < v.close_hour
  LEFT JOIN booking_slots bs
         ON bs.venue_id = p_venue AND bs.play_date = p_date AND bs.hour = h.hour
  ORDER BY h.hour;
END$$

-- Buat booking. Semua validasi + hitung harga dilakukan di sini (server-side),
-- dalam satu transaksi. Error dilempar lewat SIGNAL dengan pesan berbahasa Indonesia.
-- Pemakaian: CALL sp_create_booking('arena','Budi','2026-12-20',19,2,'<token 32 hex>',@kode); SELECT @kode;
CREATE PROCEDURE sp_create_booking(
  IN  p_venue    VARCHAR(30),
  IN  p_name     VARCHAR(80),
  IN  p_date     DATE,
  IN  p_start    TINYINT,
  IN  p_duration TINYINT,
  IN  p_token    CHAR(32),
  OUT p_id       VARCHAR(30)
)
BEGIN
  DECLARE now_wib DATETIME DEFAULT UTC_TIMESTAMP() + INTERVAL 7 HOUR;
  DECLARE v_open TINYINT; DECLARE v_close TINYINT; DECLARE v_promo TINYINT;
  DECLARE v_subtotal INT UNSIGNED DEFAULT 0; DECLARE v_discount INT UNSIGNED DEFAULT 0;
  DECLARE h INT; DECLARE v_found INT DEFAULT 0;

  DECLARE EXIT HANDLER FOR 1062 BEGIN
    ROLLBACK;
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Slot sudah terisi. Pilih jam lain atau kurangi durasi.';
  END;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;

  SET p_name = TRIM(p_name);
  SELECT COUNT(*), MAX(open_hour), MAX(close_hour), MAX(promo_percent)
    INTO v_found, v_open, v_close, v_promo
    FROM venues WHERE id = p_venue AND is_active = 1;

  IF v_found = 0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lapangan tidak ditemukan.'; END IF;
  IF p_name IS NULL OR p_name = '' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Nama pemesan wajib diisi.'; END IF;
  IF CHAR_LENGTH(p_name) > 80 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Nama pemesan maksimal 80 karakter.'; END IF;
  IF p_date IS NULL OR p_date < DATE(now_wib) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pilih tanggal main hari ini atau setelahnya.'; END IF;
  IF p_start IS NULL OR p_start < v_open OR p_start >= v_close THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pilih jam main yang tersedia terlebih dahulu.'; END IF;
  IF p_duration IS NULL OR p_duration < 1 OR p_duration > 14 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lama main harus bilangan bulat lebih dari 0, maksimal 14 jam.'; END IF;
  IF p_start + p_duration > v_close THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Durasi melewati jam tutup 22.00 WIB. Kurangi lama main.'; END IF;
  IF p_date = DATE(now_wib) AND p_start <= HOUR(now_wib) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Waktu tersebut sudah lewat. Pilih jadwal lain.'; END IF;

  SET h = p_start;
  WHILE h < p_start + p_duration DO
    SET v_subtotal = v_subtotal + fn_hour_price(p_venue, h);
    SET h = h + 1;
  END WHILE;
  SET v_discount = ROUND(v_subtotal * v_promo / 100);
  -- Kode booking acak 8 karakter (huruf A-F + angka); diulang jika kebetulan sudah dipakai.
  REPEAT
    SET p_id = UPPER(SUBSTRING(MD5(UUID()), 1, 8));
  UNTIL NOT EXISTS (SELECT 1 FROM bookings WHERE id = p_id) END REPEAT;

  START TRANSACTION;
    INSERT INTO bookings (id, venue_id, client_token, customer_name, play_date, start_hour, duration_hours, subtotal, discount, total)
    VALUES (p_id, p_venue, p_token, p_name, p_date, p_start, p_duration, v_subtotal, v_discount, v_subtotal - v_discount);

    SET h = p_start;
    WHILE h < p_start + p_duration DO
      INSERT INTO booking_slots (booking_id, venue_id, play_date, hour) VALUES (p_id, p_venue, p_date, h);
      SET h = h + 1;
    END WHILE;
  COMMIT;
END$$

-- Batalkan booking: status jadi 'cancelled' dan slot dikosongkan kembali.
-- Booking yang sudah lewat / sudah dibatalkan tidak bisa dibatalkan.
CREATE PROCEDURE sp_cancel_booking(IN p_id VARCHAR(30), IN p_token CHAR(32))
BEGIN
  DECLARE now_wib DATETIME DEFAULT UTC_TIMESTAMP() + INTERVAL 7 HOUR;
  DECLARE v_status VARCHAR(10); DECLARE v_end DATETIME;

  SELECT status, TIMESTAMP(play_date, MAKETIME(start_hour + duration_hours, 0, 0))
    INTO v_status, v_end FROM bookings WHERE id = p_id AND client_token = p_token;

  IF v_status IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Booking tidak ditemukan.'; END IF;
  IF v_status = 'cancelled' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Booking sudah dibatalkan.'; END IF;
  IF v_end <= now_wib THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Booking yang sudah selesai tidak dapat dibatalkan.'; END IF;

  START TRANSACTION;
    UPDATE bookings SET status = 'cancelled', cancelled_at = CURRENT_TIMESTAMP WHERE id = p_id;
    DELETE FROM booking_slots WHERE booking_id = p_id;
  COMMIT;
END$$

DELIMITER ;
