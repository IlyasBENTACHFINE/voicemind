-- Private bucket for raw audio. Uploads happen server-side (Edge Function
-- with the service role). Objects live at <user_id>/<recording_id>.<ext>
-- and are deleted after transcription unless the user enabled retention.
-- Guarded so the migration also applies on plain Postgres used in CI tests.
do $$
begin
  if exists (select 1 from information_schema.tables where table_schema = 'storage' and table_name = 'buckets') then
    insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
      values ('recordings', 'recordings', false, 26214400,
              array['audio/mp4', 'audio/m4a', 'audio/aac', 'audio/mpeg', 'audio/wav', 'audio/webm', 'audio/ogg'])
      on conflict (id) do nothing;
    -- Owners may read and delete their own retained audio; no client uploads.
    execute $p$create policy "recordings_owner_read" on storage.objects for select to authenticated
      using (bucket_id = 'recordings' and (storage.foldername(name))[1] = auth.uid()::text)$p$;
    execute $p$create policy "recordings_owner_delete" on storage.objects for delete to authenticated
      using (bucket_id = 'recordings' and (storage.foldername(name))[1] = auth.uid()::text)$p$;
  end if;
end $$;
