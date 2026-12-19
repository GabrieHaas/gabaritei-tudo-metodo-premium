import { redirect } from 'next/navigation'
import { sb } from './supabase/server'
export async function ctx() {
  const s = await sb()
  const { data: { user } } = await s.auth.getUser()
  if (!user) redirect('/login')
  const [{ data: p }, { data: e }] = await Promise.all([
    s.from('profiles').select('role').eq('id', user.id).maybeSingle(),
    s.from('entitlements').select('status').eq('user_id', user.id).maybeSingle()])
  const isAdmin = p?.role === 'admin'
  return { s, user, isAdmin, hasAccess: isAdmin || e?.status === 'active' }
}
export async function adminCtx() { const c = await ctx(); if (!c.isAdmin) redirect('/'); return c }
