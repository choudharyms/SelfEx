CREATE OR REPLACE FUNCTION public.get_user_storage_used()
RETURNS bigint
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  RETURN (
    SELECT COALESCE(sum((metadata->>'size')::bigint), 0)
    FROM storage.objects
    WHERE owner = auth.uid() AND bucket_id = 'vault'
  );
END;
$$;
