'use server'
import { redirect } from 'next/navigation'
import { revalidatePath } from 'next/cache'
import { sb } from '@/lib/supabase/server'
import { ctx } from '@/lib/ctx'

export async function login(fd: FormData) {
  const s = await sb()
  const { error } = await s.auth.signInWithPassword({ email: String(fd.get('email')), password: String(fd.get('password')) })
  if (error) redirect('/login?e=1')
  redirect('/')
}
export async function forgot(fd: FormData) {
  const s = await sb()
  await s.auth.resetPasswordForEmail(String(fd.get('email')), { redirectTo: `${process.env.NEXT_PUBLIC_SITE_URL}/auth/confirm?next=/definir-senha` })
  redirect('/esqueci-senha?ok=1') // resposta igual exista o e-mail ou não
}
export async function setPassword(fd: FormData) {
  const pw = String(fd.get('password'))
  if (pw.length < 8 || pw !== String(fd.get('confirm'))) redirect('/definir-senha?e=1')
  const s = await sb()
  const { error } = await s.auth.updateUser({ password: pw })
  if (error) redirect('/definir-senha?e=2')
  redirect('/')
}
export async function signOut() { const s = await sb(); await s.auth.signOut(); redirect('/login') }
export async function toggleFav(moduleId: string) {
  const { s, user } = await ctx()
  const { data } = await s.from('favorites').select('module_id').eq('user_id', user.id).eq('module_id', moduleId).maybeSingle()
  if (data) await s.from('favorites').delete().eq('user_id', user.id).eq('module_id', moduleId)
  else await s.from('favorites').insert({ user_id: user.id, module_id: moduleId })
  revalidatePath('/', 'layout')
}
export async function markDone(lessonId: string) {
  const { s, user } = await ctx()
  await s.from('progress').upsert({ user_id: user.id, lesson_id: lessonId })
  revalidatePath('/', 'layout')
}
