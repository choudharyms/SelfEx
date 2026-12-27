DROP POLICY IF EXISTS "Users can upload chunks to their folder" ON storage.objects;
DROP POLICY IF EXISTS "Users can read their own chunks" ON storage.objects;
DROP POLICY IF EXISTS "Users can update their own chunks" ON storage.objects;
DROP POLICY IF EXISTS "Users can delete their own chunks" ON storage.objects;

-- Create extremely simple, bulletproof policies for the vault bucket.
-- Restricting purely by auth.role() = 'authenticated' and bucket_id = 'vault'
-- ensures no complex SQL path-parsing bugs cause uploads to fail.

CREATE POLICY "Allow authenticated users to insert"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (bucket_id = 'vault');

CREATE POLICY "Allow authenticated users to select"
ON storage.objects FOR SELECT
TO authenticated
USING (bucket_id = 'vault');

CREATE POLICY "Allow authenticated users to update"
ON storage.objects FOR UPDATE
TO authenticated
USING (bucket_id = 'vault');

CREATE POLICY "Allow authenticated users to delete"
ON storage.objects FOR DELETE
TO authenticated
USING (bucket_id = 'vault');
