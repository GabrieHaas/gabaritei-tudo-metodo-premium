import 'server-only'
import { adminClient } from './supabase/admin'
import type { EventsRepo, Store } from './cakto-handler'

export function caktoConfig() {
  return { secret: process.env.CAKTO_WEBHOOK_SECRET ?? '', toleranceSec: Number(process.env.CAKTO_TOLERANCE_SECONDS) || 3600,
    productIds: (process.env.CAKTO_PRODUCT_IDS ?? '').split(',').map((x) => x.trim()).filter(Boolean) }
}
const must = (r: { error: any }, what: string) => { if (r.error) throw new Error(`${what}: ${r.error.message}`) }

export function caktoStore(sb = adminClient()): Store {
  return {
    async findUserIdByEmail(email) { const r = await sb.rpc('user_id_by_email', { p_email: email }); must(r, 'buscar usuario'); return (r.data as string | null) ?? null },
    async inviteUser(email, name) {
      const r = await sb.auth.admin.inviteUserByEmail(email, { data: { full_name: name }, redirectTo: `${process.env.NEXT_PUBLIC_SITE_URL}/definir-senha` })
      if (r.error || !r.data.user) throw new Error('convite: ' + (r.error?.message ?? 'sem usuario')); return r.data.user.id },
    async setEntitlement(userId, status) { must(await sb.from('entitlements').upsert({ user_id: userId, status, source: 'cakto', updated_at: new Date().toISOString() }), 'acesso') },
    async getOrder(id) { const r = await sb.from('orders').select('email,status').eq('external_id', id).maybeSingle(); must(r, 'ler pedido'); return r.data ?? null },
    async upsertOrder(o) { must(await sb.from('orders').upsert({ external_id: o.externalId, email: o.email, status: o.status, raw: o.raw, provider: 'cakto' }, { onConflict: 'external_id' }), 'gravar pedido') },
    async countGrantedOrders(email, except) { const r = await sb.from('orders').select('id', { count: 'exact', head: true }).eq('email', email).eq('status', 'grant').neq('external_id', except); must(r, 'contar pedidos'); return r.count ?? 0 },
    async audit(action, entity, id) { await sb.from('audit_log').insert({ action, entity, entity_id: id }) },
  }
}
export function caktoEvents(sb = adminClient()): EventsRepo {
  return {
    async insert(key, payload) { const r = await sb.from('webhook_events').insert({ event_key: key, payload, provider: 'cakto' }); if (!r.error) return 'new'; if (r.error.code === '23505') return 'duplicate'; throw new Error(r.error.message) },
    async finish(key, x) { await sb.from('webhook_events').update({ processed: x.processed, error: x.error ?? null }).eq('event_key', key) },
  }
}
