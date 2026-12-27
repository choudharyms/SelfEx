-- Add album column
ALTER TABLE public.memories
ADD COLUMN album text DEFAULT 'Camera Roll';

-- Change file_size_bytes to bigint
ALTER TABLE public.memories
ALTER COLUMN file_size_bytes TYPE bigint;
