-- Add UPDATE and DELETE policies for the vault bucket

CREATE POLICY "Users can update their own chunks"
ON storage.objects FOR UPDATE
USING (
  bucket_id = 'vault' AND 
  (
    auth.uid()::text = (storage.foldername(name))[1] OR
    ( (storage.foldername(name))[1] = 'users' AND auth.uid()::text = (storage.foldername(name))[2] )
  )
);

CREATE POLICY "Users can delete their own chunks"
ON storage.objects FOR DELETE
USING (
  bucket_id = 'vault' AND 
  (
    auth.uid()::text = (storage.foldername(name))[1] OR
    ( (storage.foldername(name))[1] = 'users' AND auth.uid()::text = (storage.foldername(name))[2] )
  )
);
