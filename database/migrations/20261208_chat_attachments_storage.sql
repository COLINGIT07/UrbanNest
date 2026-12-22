-- Private storage for support chat photos and documents.
-- Uploaders can upload into their Auth UID folder. Chat participants can read attachments
-- referenced by messages in their own thread; active staff can access support attachments.
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'chat-attachments',
  'chat-attachments',
  false,
  15728640,
  ARRAY[
    'image/jpeg', 'image/png', 'image/webp',
    'application/pdf', 'application/msword',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'application/vnd.ms-excel',
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'text/plain', 'text/csv'
  ]
)
ON CONFLICT (id) DO UPDATE
SET public = false,
    file_size_limit = EXCLUDED.file_size_limit,
    allowed_mime_types = EXCLUDED.allowed_mime_types;

DROP POLICY IF EXISTS chat_attachments_owner_insert ON storage.objects;
CREATE POLICY chat_attachments_owner_insert
ON storage.objects FOR INSERT TO authenticated
WITH CHECK (
  bucket_id = 'chat-attachments'
  AND (storage.foldername(name))[1] = auth.uid()::text
);

DROP POLICY IF EXISTS chat_attachments_participant_read ON storage.objects;
CREATE POLICY chat_attachments_participant_read
ON storage.objects FOR SELECT TO authenticated
USING (
  bucket_id = 'chat-attachments'
  AND (
    -- Continue allowing each uploader to read files from their own Auth UID folder.
    (storage.foldername(name))[1] = auth.uid()::text
    -- Staff can access attachments while handling support conversations.
    OR EXISTS (
      SELECT 1
      FROM public.users u
      WHERE u.auth_user_id = auth.uid()
        AND lower(COALESCE(u.status, 'active')) = 'active'
        AND lower(COALESCE(u.role, 'member')) IN
          ('admin', 'owner', 'manager', 'support_lead', 'staff')
    )
    -- A member can read an attachment only if a visible message in their thread references it.
    OR EXISTS (
      SELECT 1
      FROM public.messages m
      JOIN public.users u ON u.id = m.thread_user_id
      WHERE m.image_url = storage.objects.name
        AND (u.auth_user_id = auth.uid()
             OR lower(u.email) = lower(COALESCE(auth.jwt() ->> 'email', '')))
        AND COALESCE(m.hidden_for_member, false) = false
        AND COALESCE(m.deleted_for_everyone, false) = false
    )
  )
);

NOTIFY pgrst, 'reload schema';
