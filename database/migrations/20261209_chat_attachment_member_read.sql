-- Allow each member to read private attachments referenced by their support thread.
-- This fixes member-side image/document previews for files uploaded by admin or staff.
-- The existing storage bucket remains private; this does not make chat files public.

DROP POLICY IF EXISTS chat_attachments_participant_read ON storage.objects;

CREATE POLICY chat_attachments_participant_read
ON storage.objects FOR SELECT TO authenticated
USING (
  bucket_id = 'chat-attachments'
  AND (
    -- Uploaders can continue reading files in their own Auth UID folder.
    (storage.foldername(name))[1] = auth.uid()::text

    -- Active staff can access support attachments.
    OR EXISTS (
      SELECT 1
      FROM public.users u
      WHERE u.auth_user_id = auth.uid()
        AND lower(COALESCE(u.status, 'active')) = 'active'
        AND lower(COALESCE(u.role, 'member')) IN
          ('admin', 'owner', 'manager', 'support_lead', 'staff')
    )

    -- Members can read only files referenced by visible messages in their own thread.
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
