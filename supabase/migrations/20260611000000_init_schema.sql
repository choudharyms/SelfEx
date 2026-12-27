-- Supabase Schema & Row Level Security (RLS) Setup for Selfex

-- 1. Create the memories table
CREATE TABLE IF NOT EXISTS public.memories (
  id uuid PRIMARY KEY,
  uid uuid REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
  type text NOT NULL,
  timestamp timestamp with time zone NOT NULL,
  location_label text,
  latitude double precision,
  longitude double precision,
  tags text[] DEFAULT '{}'::text[],
  thumbnail_url text,
  chunk_urls text[] DEFAULT '{}'::text[],
  upload_status text DEFAULT 'pending'::text,
  total_chunks integer DEFAULT 0,
  completed_chunks integer DEFAULT 0,
  duration_seconds integer,
  file_size_bytes integer DEFAULT 0,
  is_deleted boolean DEFAULT false
);

-- 2. Enable Row Level Security (RLS) on the memories table
ALTER TABLE public.memories ENABLE ROW LEVEL SECURITY;

-- 3. Create RLS Policies for the memories table
CREATE POLICY "Users can view their own memories"
ON public.memories FOR SELECT
USING ( auth.uid() = uid );

CREATE POLICY "Users can insert their own memories"
ON public.memories FOR INSERT
WITH CHECK ( auth.uid() = uid );

CREATE POLICY "Users can update their own memories"
ON public.memories FOR UPDATE
USING ( auth.uid() = uid );

CREATE POLICY "Users can delete their own memories"
ON public.memories FOR DELETE
USING ( auth.uid() = uid );

-- 4. Create the 'vault' storage bucket (if it doesn't exist)
INSERT INTO storage.buckets (id, name, public) 
VALUES ('vault', 'vault', true)
ON CONFLICT (id) DO NOTHING;

-- 5. RLS is already enabled by default on storage.objects in Supabase
-- (Removed ALTER TABLE storage.objects ENABLE ROW LEVEL SECURITY;)

-- 6. Create RLS Policies for the storage bucket
-- Ensures users can only upload files to a folder named exactly like their Auth UID or nested under users/UID
CREATE POLICY "Users can upload chunks to their folder"
ON storage.objects FOR INSERT
WITH CHECK (
  bucket_id = 'vault' AND 
  (
    auth.uid()::text = (storage.foldername(name))[1] OR
    ( (storage.foldername(name))[1] = 'users' AND auth.uid()::text = (storage.foldername(name))[2] )
  )
);

CREATE POLICY "Users can read their own chunks"
ON storage.objects FOR SELECT
USING (
  bucket_id = 'vault' AND 
  (
    auth.uid()::text = (storage.foldername(name))[1] OR
    ( (storage.foldername(name))[1] = 'users' AND auth.uid()::text = (storage.foldername(name))[2] )
  )
);
