-- Harden storage.objects RLS policies for the 'vault' bucket.
-- Ensures authenticated users can only read, write, update, and delete objects
-- stored strictly within their own `users/<auth.uid()>/...` prefix.

DROP POLICY IF EXISTS "Allow authenticated users to insert" ON storage.objects;
DROP POLICY IF EXISTS "Allow authenticated users to select" ON storage.objects;
DROP POLICY IF EXISTS "Allow authenticated users to update" ON storage.objects;
DROP POLICY IF EXISTS "Allow authenticated users to delete" ON storage.objects;
DROP POLICY IF EXISTS "Users can upload chunks to their folder" ON storage.objects;
DROP POLICY IF EXISTS "Users can read their own chunks" ON storage.objects;
DROP POLICY IF EXISTS "Users can manage own vault objects" ON storage.objects;

CREATE POLICY "Users can insert own vault objects"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (
  bucket_id = 'vault' AND
  (storage.foldername(name))[1] = 'users' AND
  (storage.foldername(name))[2] = auth.uid()::text
);

CREATE POLICY "Users can select own vault objects"
ON storage.objects FOR SELECT
TO authenticated
USING (
  bucket_id = 'vault' AND
  (storage.foldername(name))[1] = 'users' AND
  (storage.foldername(name))[2] = auth.uid()::text
);

CREATE POLICY "Users can update own vault objects"
ON storage.objects FOR UPDATE
TO authenticated
USING (
  bucket_id = 'vault' AND
  (storage.foldername(name))[1] = 'users' AND
  (storage.foldername(name))[2] = auth.uid()::text
)
WITH CHECK (
  bucket_id = 'vault' AND
  (storage.foldername(name))[1] = 'users' AND
  (storage.foldername(name))[2] = auth.uid()::text
);

CREATE POLICY "Users can delete own vault objects"
ON storage.objects FOR DELETE
TO authenticated
USING (
  bucket_id = 'vault' AND
  (storage.foldername(name))[1] = 'users' AND
  (storage.foldername(name))[2] = auth.uid()::text
);
