'use server'
import { redirect } from 'next/navigation'
import { revalidatePath } from 'next/cache'
import { adminCtx } from '@/lib/ctx'
import { adminClient } from '@/lib/supabase/admin'
import { renderMd } from '@/lib/render'
import { reprocessStored } from '@/lib/cakto-handler'
import { caktoConfig, caktoStore } from '@/lib/cakto-supabase'
const slugify = (t: string) => t.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '').replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '')
const done = async (c: any, action: string, entity: string, id = '') => { await c.s.from('audit_log').insert({ actor: c.user.id, action, entity, entity_id: id }); revalidatePath('/', 'layout') }
const LV = ['basico', 'intermediario', 'avancado']
export async function addDiscipline(fd: FormData) { const c = await adminCtx(); const name = String(fd.get('name')).trim(); if (!name) return
  await c.s.from('disciplines').insert({ name, slug: slugify(name), cover_path: '/img/logo.png' }); await done(c, 'create', 'discipline') }
export async function addModule(fd: FormData) { const c = await adminCtx(); const title = String(fd.get('title')).trim(); if (!title) return
  await c.s.from('modules').insert({ title, discipline_id: String(fd.get('discipline')), grade_id: String(fd.get('grade')) || null }); await done(c, 'create', 'module') }
export async function setModuleGrade(id: string, fd: FormData) { const c = await adminCtx()
  await c.s.from('modules').update({ grade_id: String(fd.get('grade')) || null }).eq('id', id); await done(c, 'grade', 'module', id) }
export async function addLesson(fd: FormData) { const c = await adminCtx(); const title = String(fd.get('title')).trim(); if (!title) return
  const { data } = await c.s.from('lessons').insert({ title, slug: slugify(title) + '-' + Date.now().toString(36), module_id: String(fd.get('module')), format: 'markdown' }).select('id').single()
  await done(c, 'create', 'lesson', data?.id); redirect(`/admin/aula/${data?.id}`) }
export async function setStatus(table: 'disciplines' | 'modules', id: string, fd: FormData) { const c = await adminCtx()
  await c.s.from(table).update({ status: String(fd.get('status')) }).eq('id', id); await done(c, 'status', table, id) }
export async function saveLesson(id: string, fd: FormData) { const c = await adminCtx()
  const intent = String(fd.get('intent')); if (!['rascunho', 'em_revisao', 'publicado'].includes(intent)) return
  const level = String(fd.get('level')); if (!LV.includes(level)) return
  const { data: l } = await c.s.from('lessons').select('format').eq('id', id).single(); const pub = intent === 'publicado'
  const patch: any = { title: String(fd.get('title')), level, references_md: String(fd.get('references') ?? ''), status: intent,
    reading_min: Number(fd.get('reading_min')) || null, sort: Number(fd.get('sort')) || 0, updated_at: new Date().toISOString(),
    approved_by: pub ? c.user.id : null, approved_at: pub ? new Date().toISOString() : null }
  if (l?.format === 'markdown') patch.body_md = String(fd.get('body') ?? '')   // aulas em HTML aprovadas não têm o corpo alterado
  const { error } = await c.s.from('lessons').update(patch).eq('id', id); if (error) redirect(`/admin/aula/${id}?e=1`)
  await done(c, 'save:' + intent, 'lesson', id); redirect(`/admin/aula/${id}?ok=${intent}`) }
export async function deleteLesson(id: string) { const c = await adminCtx(); await c.s.from('lessons').delete().eq('id', id); await done(c, 'delete', 'lesson', id); redirect('/admin') }
export async function previewMd(md: string) { const c = await adminCtx(); return renderMd(md, c.s) }
async function upload(c: any, lessonId: string, f: File, kinds: string[]) {
  if (!f || !f.size) return { error: 'Escolha um arquivo.' }
  if (!kinds.includes(f.type)) return { error: 'Tipo de arquivo não permitido.' }
  if (f.size > 20 * 1024 * 1024) return { error: 'Arquivo acima de 20 MB.' }
  const path = `lessons/${lessonId}/${Date.now()}-${f.name.replace(/[^\w.\-]/g, '_')}`
  const { error } = await c.s.storage.from('lesson-files').upload(path, f, { contentType: f.type }); return error ? { error: 'Falha no envio.' } : { path } }
export async function uploadImage(lessonId: string, fd: FormData) { const c = await adminCtx()
  const r = await upload(c, lessonId, fd.get('file') as File, ['image/png', 'image/jpeg', 'image/webp']); if ((r as any).path) await done(c, 'upload:image', 'lesson', lessonId); return r }
export async function addPdf(lessonId: string, fd: FormData) { const c = await adminCtx()
  const f = fd.get('file') as File, r: any = await upload(c, lessonId, f, ['application/pdf']); if (r.error) redirect(`/admin/aula/${lessonId}?e=${encodeURIComponent(r.error)}`)
  await c.s.from('materials').insert({ lesson_id: lessonId, title: String(fd.get('title') || f.name), storage_path: r.path, kind: 'pdf' }); await done(c, 'upload:pdf', 'lesson', lessonId) }
export async function deleteMaterial(id: string, path: string) { const c = await adminCtx()
  await c.s.storage.from('lesson-files').remove([path]); await c.s.from('materials').delete().eq('id', id); await done(c, 'delete', 'material', id) }
export async function addExercise(lessonId: string, fd: FormData) { const c = await adminCtx()
  const options = String(fd.get('options')).split('\n').map((x) => x.trim()).filter(Boolean), ans = Number(fd.get('answer')) - 1, level = String(fd.get('level'))
  if (options.length < 2 || options.length > 6 || !(ans >= 0 && ans < options.length) || !LV.includes(level) || !String(fd.get('prompt')).trim() || !String(fd.get('explanation')).trim()) redirect(`/admin/aula/${lessonId}?e=${encodeURIComponent('Exercício inválido: use 2 a 6 alternativas, gabarito dentro delas e comentário.')}`)
  await c.s.from('exercises').insert({ lesson_id: lessonId, prompt: String(fd.get('prompt')), options, answer_index: ans, explanation: String(fd.get('explanation')), level }); await done(c, 'create', 'exercise', lessonId) }
export async function deleteExercise(id: string) { const c = await adminCtx(); await c.s.from('exercises').delete().eq('id', id); await done(c, 'delete', 'exercise', id) }
export async function setAccess(userId: string, status: string) { const c = await adminCtx()
  await adminClient().from('entitlements').upsert({ user_id: userId, status, source: 'admin', updated_at: new Date().toISOString() }); await done(c, 'access:' + status, 'user', userId) }
export async function deleteUser(userId: string, fd: FormData) { const c = await adminCtx()
  if (userId === c.user.id || fd.get('confirm') !== 'sim') return
  await adminClient().auth.admin.deleteUser(userId); await done(c, 'delete-user', 'user', userId) }  // remove conta e dados vinculados (LGPD)
export async function reprocessEvent(id: string) { const c = await adminCtx(); const sb = adminClient()
  const { data: e } = await sb.from('webhook_events').select('payload').eq('id', id).maybeSingle(); if (!e) return
  const r = await reprocessStored(e.payload, caktoConfig(), caktoStore(sb))
  await sb.from('webhook_events').update({ processed: r.ok, error: r.ok ? null : r.error }).eq('id', id); await done(c, 'reprocess', 'webhook_event', id) }
