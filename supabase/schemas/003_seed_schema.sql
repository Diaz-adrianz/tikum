-- =====================================================================
-- TIKUM : seed.sql
-- Static data: campuses, majors, categories.
-- Run AFTER init_schema.sql and rpc_schema.sql.
-- Idempotent: safe to run again. Existing rows stay untouched.
-- Runs as postgres role (bypasses RLS) via SQL Editor or `supabase db reset`.
-- =====================================================================


-- =====================================================================
-- 1. CAMPUSES (exactly two)
-- PLACEHOLDERS: replace with your real campuses.
-- Coordinates approximate. Verify on a map before demo.
-- =====================================================================
insert into public.campuses (name, short_name, city, latitude, longitude) values
  ('UIN Sunan Gunung Djati Bandung', 'UIN', 'Bandung', -6.8605, 107.5923),
  ('Universitas Pendidikan Indonesia', 'UPI', 'Bandung',  -6.9310, 107.7178),
  ('Telkom University', 'Tel-U', 'Bandung', -6.9733, 107.6303),
  ('Institut Teknologi Bandung', 'ITB', 'Bandung', -6.8915, 107.6107)
on conflict (name) do nothing;


-- =====================================================================
-- 2. MAJORS
-- Generic list. Add or remove freely.
-- =====================================================================
insert into public.majors (name) values
  -- Teknologi & Sains
  ('Informatika'),
  ('Sistem Informasi'),
  ('Teknologi Informasi'),
  ('Ilmu Komputer'),
  ('Data Sains'),
  ('Teknik Elektro'),
  ('Teknik Telekomunikasi'),
  ('Teknik Industri'),
  ('Teknik Mesin'),
  ('Teknik Sipil'),
  ('Teknik Kimia'),
  ('Teknik Fisika'),
  ('Matematika'),
  ('Fisika'),
  ('Kimia'),
  ('Biologi'),
  ('Statistika'),
  -- Bisnis & Sosial
  ('Manajemen'),
  ('Akuntansi'),
  ('Ekonomi Pembangunan'),
  ('Bisnis Digital'),
  ('Ilmu Komunikasi'),
  ('Hubungan Internasional'),
  ('Administrasi Bisnis'),
  ('Hukum'),
  ('Psikologi'),
  -- Desain & Seni
  ('Desain Komunikasi Visual'),
  ('Desain Produk'),
  ('Desain Interior'),
  ('Arsitektur'),
  -- Kesehatan & Lainnya
  ('Kedokteran'),
  ('Farmasi'),
  ('Kesehatan Masyarakat'),
  ('Pendidikan'),
  ('Sastra Inggris')
on conflict (name) do nothing;


-- =====================================================================
-- 3. CATEGORIES
-- icon = Lucide icon name (kebab-case). Map to FIcons in the app.
-- =====================================================================
insert into public.categories (name, slug, icon) values
  ('Seminar',            'seminar',     'mic'),
  ('Workshop',           'workshop',    'wrench'),
  ('Lomba',              'lomba',       'trophy'),
  ('Olahraga',           'olahraga',    'dumbbell'),
  ('Seni & Musik',       'seni-musik',  'music'),
  ('Organisasi',         'organisasi',  'users'),
  ('Kegiatan Sosial',    'sosial',      'heart-handshake'),
  ('Karier',             'karier',      'briefcase'),
  ('Hiburan',            'hiburan',     'party-popper'),
  ('Akademik',           'akademik',    'graduation-cap'),
  ('Teknologi',          'teknologi',   'cpu'),
  ('Lainnya',            'lainnya',     'sparkles')
on conflict (slug) do nothing;


-- =====================================================================
-- Check
-- =====================================================================
select 'campuses'   as table_name, count(*) from public.campuses
union all
select 'majors',     count(*) from public.majors
union all
select 'categories', count(*) from public.categories;