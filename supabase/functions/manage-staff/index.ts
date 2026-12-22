import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const REDIRECT = 'io.urbannest.app://reset-password';

Deno.serve(async (req) => {
  const admin = createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
  );

  // who is calling?
  const jwt = req.headers.get('Authorization')?.replace('Bearer ', '') ?? '';
  const { data: { user } } = await admin.auth.getUser(jwt);
  if (!user || !user.email) return new Response('Unauthorized', { status: 401 });

  const { data: caller } = await admin
    .from('users').select('role').ilike('email', user.email).single();
  const callerRole = (caller?.role ?? '').trim().toLowerCase();
  if (!['owner', 'admin'].includes(callerRole)) {
    return Response.json({ error: 'Only the owner can manage staff' }, { status: 403 });
  }

  const { action, name, email, role, status, staffId } = await req.json();

  if (action === 'create') {
    const emailLower = email ? email.trim().toLowerCase() : '';
    // random password nobody knows; staff sets their own through the email link
    const tempPassword = crypto.randomUUID() + 'Aa1!';
    const { error } = await admin.auth.admin.createUser({
      email: emailLower, password: tempPassword, email_confirm: true,
    });
    if (error) return Response.json({ error: error.message }, { status: 400 });

    await admin.from('users').insert({ name, email: emailLower, role, status: 'active' });
    await admin.auth.resetPasswordForEmail(emailLower, { redirectTo: REDIRECT });
    return Response.json({ ok: true });
  }

  if (action === 'set_role') {
    const { data: target } = await admin
      .from('users').select('email, role').eq('id', staffId).single();
    if (!target) return Response.json({ error: 'Staff not found' }, { status: 404 });
    const targetRole = (target.role ?? '').trim().toLowerCase();
    if (['owner', 'admin'].includes(targetRole) || target.email?.toLowerCase() === user.email.toLowerCase()) {
      return Response.json({ error: 'Cannot change role for the owner' }, { status: 403 });
    }
    const { error } = await admin.from('users').update({ role }).eq('id', staffId);
    if (error) return Response.json({ error: error.message }, { status: 400 });
    return Response.json({ ok: true });
  }

  if (action === 'set_status') {
    const { data: target } = await admin
      .from('users').select('email, role').eq('id', staffId).single();
    if (!target) return Response.json({ error: 'Staff not found' }, { status: 404 });
    const targetRole = (target.role ?? '').trim().toLowerCase();
    if (['owner', 'admin'].includes(targetRole) || target.email?.toLowerCase() === user.email.toLowerCase()) {
      return Response.json({ error: 'Cannot change status for the owner' }, { status: 403 });
    }
    const { error } = await admin.from('users').update({ status }).eq('id', staffId);
    if (error) return Response.json({ error: error.message }, { status: 400 });
    return Response.json({ ok: true });
  }

  if (action === 'delete') {
    const { data: target } = await admin
      .from('users').select('email, role').eq('id', staffId).single();
    if (!target) return Response.json({ error: 'Not found' }, { status: 404 });
    const targetRole = (target.role ?? '').trim().toLowerCase();
    if (['owner', 'admin'].includes(targetRole) || target.email?.toLowerCase() === user.email.toLowerCase()) {
      return Response.json({ error: 'This account cannot be deleted' }, { status: 403 });
    }
    const { data: list } = await admin.auth.admin.listUsers();
    const authUser = list.users?.find((u) => u.email?.toLowerCase() === target.email?.toLowerCase());
    if (authUser) await admin.auth.admin.deleteUser(authUser.id);
    await admin.from('users').delete().eq('id', staffId);
    return Response.json({ ok: true });
  }

  return Response.json({ error: 'Unknown action' }, { status: 400 });
});
