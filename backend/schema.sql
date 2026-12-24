-- ============================================================
-- ระบบหลังบ้านธีมจอ Zontes  (Supabase / Postgres)
-- ใช้: เก็บธีม + ไฟล์ + เวอร์ชัน, คีย์ให้เพื่อน, เช็กอัปเดต
-- ติดตั้งครั้งเดียวหลังเชื่อมบัญชี Supabase ใหม่
-- ============================================================

-- ---------- 1) ธีมทั้งหมด (3 แนว แนวละหลายแบบ) ----------
create table themes (
  slug         text primary key,                 -- เช่น 'track', 'aurora'
  name         text not null,                    -- ชื่อไทย เช่น 'ไฟสนาม'
  category     text not null check (category in ('sport','tour','city')),
  description  text,
  preview_path text,                             -- รูปตัวอย่างในที่เก็บไฟล์
  is_premium   boolean not null default false,   -- ฟรี/พรีเมียม
  sort_order   int not null default 0,
  active       boolean not null default true,
  created_at   timestamptz not null default now()
);

-- ---------- 2) เวอร์ชันของแต่ละธีม (หัวใจของระบบอัปเดต) ----------
create table theme_versions (
  id           bigint generated always as identity primary key,
  theme_slug   text not null references themes(slug) on delete cascade,
  version      text not null,                    -- เช่น '1.0.0'
  file_path    text not null,                    -- ไฟล์ธีมในที่เก็บไฟล์
  sha256       text not null,                    -- กันไฟล์เพี้ยน/โดนแก้
  size_bytes   bigint,
  bike_min_ver text,                             -- จอรถเวอร์ชันต่ำสุดที่รองรับ
  changelog    text,
  published_at timestamptz not null default now(),
  unique (theme_slug, version)
);

-- ---------- 3) คีย์ให้เพื่อน (ล็อกอินด้วยคีย์) ----------
create table access_keys (
  key         text primary key,                  -- โค้ดที่เพื่อนกรอกครั้งเดียว
  owner_name  text,                              -- จดว่าให้ใคร
  active      boolean not null default true,
  max_devices int not null default 3,            -- 1 คีย์ลงได้กี่เครื่อง
  expires_at  timestamptz,                       -- ว่างได้ = ไม่หมดอายุ
  note        text,
  created_at  timestamptz not null default now()
);

-- ---------- 4) เครื่องที่ลงแล้ว (ไว้รู้ว่าใครควรอัปเดต) ----------
create table installs (
  id           bigint generated always as identity primary key,
  key          text references access_keys(key) on delete set null,
  device_id    text not null,                    -- รหัสเครื่องมือถือ (สุ่มครั้งแรก)
  bike_version text,                              -- เวอร์ชันจอรถที่เจอ
  theme_slug   text references themes(slug) on delete set null,
  version      text,                             -- เวอร์ชันธีมที่ลงไว้
  last_seen    timestamptz not null default now(),
  unique (device_id, theme_slug)
);

create index on theme_versions (theme_slug, published_at desc);
create index on installs (key);

-- ---------- ความปลอดภัย: ปิดตารางไว้ ให้เข้าผ่าน Edge Function เท่านั้น ----------
alter table themes         enable row level security;
alter table theme_versions enable row level security;
alter table access_keys    enable row level security;
alter table installs       enable row level security;
-- ไม่สร้าง policy = ฝั่งผู้ใช้อ่าน/เขียนตรงไม่ได้เลย
-- Edge Function ใช้ service key ข้าม RLS ได้ และเป็นด่านตรวจคีย์

-- ---------- มุมมองช่วยงาน: เวอร์ชันล่าสุดของแต่ละธีม ----------
create view latest_versions as
select distinct on (theme_slug)
  theme_slug, version, file_path, sha256, size_bytes, bike_min_ver, published_at
from theme_versions
order by theme_slug, published_at desc;
