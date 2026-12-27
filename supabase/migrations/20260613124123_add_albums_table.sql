CREATE TABLE public.albums (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  uid uuid REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
  name text NOT NULL,
  created_at timestamp with time zone DEFAULT now()
);

ALTER TABLE public.albums ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view their own albums"
ON public.albums FOR SELECT
USING ( auth.uid() = uid );

CREATE POLICY "Users can insert their own albums"
ON public.albums FOR INSERT
WITH CHECK ( auth.uid() = uid );

CREATE POLICY "Users can update their own albums"
ON public.albums FOR UPDATE
USING ( auth.uid() = uid );

CREATE POLICY "Users can delete their own albums"
ON public.albums FOR DELETE
USING ( auth.uid() = uid );

-- RPC to cascade delete an album and its memories
CREATE OR REPLACE FUNCTION public.delete_album_and_memories(p_album_name text)
RETURNS void
LANGUAGE plpgsql
SECURITY INVOKER
AS $$
BEGIN
  DELETE FROM public.memories
  WHERE album = p_album_name AND uid = auth.uid();
  
  DELETE FROM public.albums
  WHERE name = p_album_name AND uid = auth.uid();
END;
$$;

-- RPC to rename an album and its memories
CREATE OR REPLACE FUNCTION public.rename_album(p_old_name text, p_new_name text)
RETURNS void
LANGUAGE plpgsql
SECURITY INVOKER
AS $$
BEGIN
  UPDATE public.memories
  SET album = p_new_name
  WHERE album = p_old_name AND uid = auth.uid();
  
  UPDATE public.albums
  SET name = p_new_name
  WHERE name = p_old_name AND uid = auth.uid();
END;
$$;
