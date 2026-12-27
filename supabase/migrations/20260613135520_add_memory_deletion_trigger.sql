CREATE OR REPLACE FUNCTION public.handle_memory_deletion()
RETURNS TRIGGER AS $$
BEGIN
  -- Delete all associated storage objects in the vault bucket
  -- The folder path is users/{uid}/chunks/{memory_id}/
  DELETE FROM storage.objects
  WHERE bucket_id = 'vault' 
  AND name LIKE 'users/' || OLD.uid::text || '/chunks/' || OLD.id::text || '/%';
  
  RETURN OLD;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS trigger_delete_memory_storage ON public.memories;
CREATE TRIGGER trigger_delete_memory_storage
AFTER DELETE ON public.memories
FOR EACH ROW
EXECUTE FUNCTION public.handle_memory_deletion();
