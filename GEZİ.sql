
-- BODRUM GEZİ VE BÜTÇE PLANLAMA SİSTEMİ 

 KULLANICI:---FİLTRELEME

-- 1) Tüm aktif mekanlar
SELECT p.place_id, p.name, c.category_name, l.location_name, p.avg_price_min, p.avg_price_max
FROM place p
JOIN category c ON c.category_id = p.category_id
JOIN location l ON l.location_id = p.location_id
WHERE p.is_active = 1
ORDER BY p.name;

-- 2) Ana filtre: bütçe (500 TL) ve kategoriye (Plaj, Tarihi Yer) uyan mekanlar
SELECT p.name, c.category_name, p.avg_price_min, p.avg_price_max, p.map_url
FROM place p
JOIN category c ON c.category_id = p.category_id
WHERE p.is_active = 1
  AND p.avg_price_min <= 500
  AND c.category_name IN ('Plaj/Beach', 'Tarihi Yer')
ORDER BY p.avg_price_min;

-- 3) Üst fiyatı da 500 TL'ye sığan mekanlar (kesin bütçe)
SELECT name, avg_price_min, avg_price_max, budget_level
FROM place
WHERE is_active = 1 AND avg_price_max <= 500
ORDER BY avg_price_max DESC;

-- 4) Konuma göre: Bitez'deki mekanlar
SELECT p.name, c.category_name, p.avg_price_min, p.avg_price_max
FROM place p
JOIN category c ON c.category_id = p.category_id
JOIN location l ON l.location_id = p.location_id
WHERE p.is_active = 1 AND l.location_name = 'Bitez';

-- 5) Etikete göre: 'Aile dostu' mekanlar
SELECT p.name, c.category_name, p.avg_price_max
FROM place p
JOIN category c ON c.category_id = p.category_id
JOIN place_tag pt ON pt.place_id = p.place_id
JOIN tag t ON t.tag_id = pt.tag_id
WHERE p.is_active = 1 AND t.tag_name = 'Aile dostu'
ORDER BY p.avg_price_max;

-- 6) Ada veya açıklamaya göre arama ('plaj')
SELECT name, description
FROM place
WHERE is_active = 1
  AND (name LIKE '%plaj%' OR description LIKE '%plaj%');

-- 7) Ortalama puanı en az 4 olan mekanlar (puan ve yorum sayısıyla)
SELECT p.name, ROUND(AVG(r.rating), 1) AS ortalama_puan, COUNT(r.review_id) AS yorum_sayisi
FROM place p
JOIN review r ON r.place_id = p.place_id
WHERE p.is_active = 1 AND r.is_visible = 1
GROUP BY p.place_id, p.name
HAVING AVG(r.rating) >= 4
ORDER BY ortalama_puan DESC, yorum_sayisi DESC;

-- ---------- B) MEKAN DETAYI ----------

-- 8) Bir mekanın (1 numaralı) çalışma saatleri
SELECT CASE h.day_of_week
         WHEN 0 THEN 'Pazartesi' WHEN 1 THEN 'Salı' WHEN 2 THEN 'Çarşamba'
         WHEN 3 THEN 'Perşembe'  WHEN 4 THEN 'Cuma' WHEN 5 THEN 'Cumartesi'
         ELSE 'Pazar' END AS gun,
       h.open_time AS acilis, h.close_time AS kapanis, h.is_closed AS kapali
FROM opening_hours h
WHERE h.place_id = 1
ORDER BY h.day_of_week;

-- 9) Bir mekanın fiyat örnekleri
SELECT p.name, i.item_name, i.price
FROM price_item i
JOIN place p ON p.place_id = i.place_id
WHERE p.name LIKE 'Örnek Esnaf%'
ORDER BY i.price;

-- ---------- C) FAVORİLER ----------

-- 10) Bir kullanıcının (2 numaralı) favori mekanları
SELECT p.name, l.location_name, p.avg_price_min, p.avg_price_max, f.created_at AS eklenme_zamani
FROM favorite f
JOIN place p ON p.place_id = f.place_id
JOIN location l ON l.location_id = p.location_id
WHERE f.user_id = 2 AND p.is_active = 1
ORDER BY f.created_at DESC;

-- 11) En çok favorilenen 5 mekan
SELECT p.name, COUNT(f.user_id) AS favori_sayisi
FROM place p
JOIN favorite f ON f.place_id = p.place_id
GROUP BY p.place_id, p.name
ORDER BY favori_sayisi DESC, p.name
LIMIT 5;

-- ---------- D) İSTATİSTİK ----------

-- 12) Kategoriye göre mekan sayısı ve ortalama fiyat
SELECT c.category_name,
       COUNT(p.place_id) AS mekan_sayisi,
       ROUND(AVG((p.avg_price_min + p.avg_price_max) / 2), 0) AS ortalama_fiyat
FROM category c
LEFT JOIN place p ON p.category_id = c.category_id AND p.is_active = 1
GROUP BY c.category_id, c.category_name
ORDER BY mekan_sayisi DESC;

-- 13) Konuma göre mekan sayısı (mekanı olmayan konumlar da listelenir)
SELECT l.location_name, COUNT(p.place_id) AS mekan_sayisi
FROM location l
LEFT JOIN place p ON p.location_id = l.location_id AND p.is_active = 1
GROUP BY l.location_id, l.location_name
ORDER BY mekan_sayisi DESC, l.location_name;

-- ---------- E) GEZİ VE BÜTÇE PLANI ----------

-- 14) Planın (1 numaralı) bütçe özeti: toplam, planlanan, kalan, kişi başı
SELECT t.title,
       t.total_budget AS toplam_butce,
       COALESCE(SUM(i.planned_cost), 0) AS planlanan,
       t.total_budget - COALESCE(SUM(i.planned_cost), 0) AS kalan,
       ROUND(COALESCE(SUM(i.planned_cost), 0) / t.people_count, 0) AS kisi_basi
FROM trip_plan t
LEFT JOIN trip_plan_item i ON i.plan_id = t.plan_id
WHERE t.plan_id = 1
GROUP BY t.plan_id, t.title, t.total_budget, t.people_count;

-- 15) Planın gün gün harcaması
SELECT i.day_number AS gun, p.name, i.planned_cost
FROM trip_plan_item i
JOIN place p ON p.place_id = i.place_id
WHERE i.plan_id = 1
ORDER BY i.day_number, i.sort_order, i.item_id;

-- 16) Planın kategoriye göre harcama dağılımı
SELECT c.category_name, SUM(i.planned_cost) AS toplam
FROM trip_plan_item i
JOIN place p ON p.place_id = i.place_id
JOIN category c ON c.category_id = p.category_id
WHERE i.plan_id = 1
GROUP BY c.category_id, c.category_name
ORDER BY toplam DESC;

-- 17) Tüm planların bütçe kullanım durumu (AŞIM veya UYGUN)
SELECT t.plan_id, t.title, t.total_budget,
       COALESCE(SUM(i.planned_cost), 0) AS planlanan,
       ROUND(COALESCE(SUM(i.planned_cost), 0) * 100.0 / t.total_budget, 0) AS kullanim_yuzdesi,
       CASE WHEN COALESCE(SUM(i.planned_cost), 0) > t.total_budget THEN 'AŞIM' ELSE 'UYGUN' END AS durum
FROM trip_plan t
LEFT JOIN trip_plan_item i ON i.plan_id = t.plan_id
WHERE t.total_budget > 0
GROUP BY t.plan_id, t.title, t.total_budget
ORDER BY kullanim_yuzdesi DESC;

-- ---------- F) YÖNETİCİ (ADMIN) ----------

-- 18) Kullanıcı listesi (şifre ve kişisel içerik gösterilmez)
SELECT u.username, u.email, u.phone, r.role_name, u.status, u.is_verified, u.created_at
FROM user u
JOIN role r ON r.role_id = u.role_id
ORDER BY u.created_at;

-- 19) Açık yorum şikayetleri
SELECT p.name AS mekan, w.username AS yazar, rr.reason AS gerekce, rv.comment AS yorum, rep.username AS sikayet_eden
FROM review_report rr
JOIN review rv ON rv.review_id = rr.review_id
JOIN place p ON p.place_id = rv.place_id
JOIN user w ON w.user_id = rv.user_id
JOIN user rep ON rep.user_id = rr.reporter_id
WHERE rr.status = 'OPEN';

-- 20) Hiç yorumu olmayan aktif mekanlar
SELECT p.name, c.category_name
FROM place p
JOIN category c ON c.category_id = p.category_id
WHERE p.is_active = 1
  AND NOT EXISTS (SELECT 1 FROM review r WHERE r.place_id = p.place_id)
ORDER BY c.category_name, p.name;