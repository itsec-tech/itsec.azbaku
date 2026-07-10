# ITSecurity.az — Vercel + Supabase quraşdırma təlimatı

## 1. Supabase layihəsi

1. https://supabase.com → **New project** yaradın (region: Frankfurt/EU tövsiyə olunur).
2. Layihə hazır olduqdan sonra **SQL Editor** açın → `supabase/schema.sql` faylının bütün məzmununu yapışdırın → **Run**.
   Bu, bütün cədvəlləri (products, categories, orders, profiles və s.), təhlükəsizlik qaydalarını (RLS) və başlanğıc kateqoriya/brend məlumatlarını yaradacaq.
3. **Project Settings → API** bölməsindən götürün:
   - `Project URL` → bu, `VITE_SUPABASE_URL` olacaq
   - `anon public` key → bu, `VITE_SUPABASE_ANON_KEY` olacaq

## 2. İlk admin istifadəçisi

1. Saytda (yerli və ya deploy olunmuş) `/auth` səhifəsindən adi qeydiyyatdan keçin.
2. Supabase Dashboard → **Table Editor → profiles** cədvəlində öz sətrinizi tapın və `role` sütununu `admin` edin.
3. Yenidən daxil olduqda `/admin` panelinə giriş açılacaq.

## 3. Vercel-də yayımlama

1. Bu kodu GitHub-a (və ya GitLab) push edin.
2. https://vercel.com → **Add New → Project** → repo-nu seçin.
3. Vercel avtomatik `vite` çərçivəsini tanıyacaq (framework: Vite, build: `npm run build`, output: `dist`) — `vercel.json` faylı bunu artıq təyin edir.
4. **Environment Variables** bölməsinə əlavə edin (Production + Preview üçün):
   - `VITE_SUPABASE_URL`
   - `VITE_SUPABASE_ANON_KEY`
   - `VITE_SENTRY_DSN` (istəyə bağlı, boş buraxıla bilər)
5. **Deploy** düyməsini basın.

## 4. Yerli test (istəyə bağlı)

```bash
npm install
cp .env.example .env      # sonra .env faylına öz Supabase dəyərlərinizi yazın
npm run dev
```

## Qeydlər
- SPA marşrutlaşdırması (React Router) üçün `vercel.json` bütün yolları `index.html`-ə yönləndirir — səhifəni yeniləyəndə 404 verməyəcək.
- Mobil görünüşdə aşağı hissədə sabit naviqasiya paneli (Əsas / Kataloq / Səbət / Quraşdırma / Əlaqə) əlavə olunub — `src/components/layouts/MobileBottomNav.tsx`.
- WhatsApp/Instagram/TikTok üzən düymələri mobil naviqasiya panelinin üstündə görünsün deyə yuxarı çəkilib.
