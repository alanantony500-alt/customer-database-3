-- Run this entire script in your Supabase SQL Editor

-- 1. Create Staff Table
CREATE TABLE IF NOT EXISTS public.staff (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name TEXT NOT NULL,
    nationality TEXT,
    total_earnings NUMERIC DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- 2. Create Records Table
CREATE TABLE IF NOT EXISTS public.records (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    customer_name TEXT NOT NULL,
    phone TEXT,
    amount NUMERIC NOT NULL,
    staff_commission NUMERIC DEFAULT 0,
    staff_id UUID NOT NULL REFERENCES public.staff(id) ON DELETE CASCADE,
    nationality TEXT,
    service_date DATE,
    service_time TIME WITHOUT TIME ZONE,
    room_number TEXT,
    service_timing TEXT,
    body_size TEXT CHECK (body_size IN ('BIG', 'NORMAL', 'SMALL')),
    behavior TEXT,
    repeat_customer BOOLEAN DEFAULT false,
    mallu_customer BOOLEAN DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- 3. Enable Row Level Security (RLS)
-- For a simple admin dashboard without auth, we allow public access. 
-- WARNING: If this goes public, secure it with Supabase Auth later.
ALTER TABLE public.staff ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.records ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Allow public read/write on staff" ON public.staff FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Allow public read/write on records" ON public.records FOR ALL USING (true) WITH CHECK (true);

-- 4. Create Database Function & Trigger to Auto-Calculate Staff Earnings
CREATE OR REPLACE FUNCTION update_staff_earnings()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE public.staff
        SET total_earnings = total_earnings + NEW.staff_commission
        WHERE id = NEW.staff_id;
    ELSIF TG_OP = 'DELETE' THEN
        UPDATE public.staff
        SET total_earnings = total_earnings - OLD.staff_commission
        WHERE id = OLD.staff_id;
    ELSIF TG_OP = 'UPDATE' THEN
        IF NEW.staff_id = OLD.staff_id THEN
            UPDATE public.staff
            SET total_earnings = total_earnings - OLD.staff_commission + NEW.staff_commission
            WHERE id = NEW.staff_id;
        ELSE
            -- Deduct from old staff
            UPDATE public.staff
            SET total_earnings = total_earnings - OLD.staff_commission
            WHERE id = OLD.staff_id;
            -- Add to new staff
            UPDATE public.staff
            SET total_earnings = total_earnings + NEW.staff_commission
            WHERE id = NEW.staff_id;
        END IF;
    END IF;
    RETURN NULL; -- result is ignored since this is an AFTER trigger
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trigger_update_staff_earnings ON public.records;

CREATE TRIGGER trigger_update_staff_earnings
AFTER INSERT OR UPDATE OR DELETE ON public.records
FOR EACH ROW EXECUTE FUNCTION update_staff_earnings();

-- 5. Insert Sample Data (Optional)
INSERT INTO public.staff (name, nationality) VALUES 
('Jane Doe', 'Russian'),
('Maria Garcia', 'Spanish');
