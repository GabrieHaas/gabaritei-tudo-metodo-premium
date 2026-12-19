import { parseCakto, verifyCakto, type Decision, type ParseCfg } from './cakto'

export interface Store {
  findUserIdByEmail(email: string): Promise<string | null>
  inviteUser(email: string, name: string): Promise<string>
  setEntitlement(userId: string, status: 'active' | 'revoked'): Promise<void>
  getOrder(externalId: string): Promise<{ email: string; status: string } | null>
  upsertOrder(o: { externalId: string; email: string; status: 'grant' | 'revoke'; raw: unknown }): Promise<void>
  countGrantedOrders(email: string, exceptExternalId: string): Promise<number>
  audit(action: string, entity: string, id: string): Promise<void>
}
export interface EventsRepo {
  insert(key: string, payload: unknown): Promise<'new' | 'duplicate'>
  finish(key: string, r: { processed: boolean; error?: string }): Promise<void>
}
export type Deps = ParseCfg & { secret: string; toleranceSec: number; events: EventsRepo; store: Store; nowSec?: () => number }

/** Aplica uma decisão. Idempotente: pode ser repetida (reprocessamento) sem efeito extra. */
export async function processDecision(st: Store, d: Decision): Promise<void> {
  if (d.action === 'grant') {
    let uid = await st.findUserIdByEmail(d.email)
    if (!uid) { try { uid = await st.inviteUser(d.email, d.name) } catch (e) { uid = await st.findUserIdByEmail(d.email); if (!uid) throw e } }
    await st.upsertOrder({ externalId: d.orderId, email: d.email, status: 'grant', raw: d.sanitized })
    await st.setEntitlement(uid, 'active'); await st.audit('cakto:grant', 'user', uid)
  } else if (d.action === 'revoke') {
    const prev = await st.getOrder(d.orderId), email = prev?.email || d.email
    await st.upsertOrder({ externalId: d.orderId, email, status: 'revoke', raw: d.sanitized })
    const uid = email ? await st.findUserIdByEmail(email) : null
    if (!uid) return
    // se o aluno tiver outra compra ativa, o acesso continua
    if ((await st.countGrantedOrders(email, d.orderId)) > 0) { await st.audit('cakto:revoke-mantido-outra-compra', 'user', uid); return }
    await st.setEntitlement(uid, 'revoked'); await st.audit('cakto:revoke', 'user', uid)
  }
}

export async function handleCakto(raw: Buffer, h: { timestamp?: string | null; signature?: string | null }, deps: Deps): Promise<{ status: number; body: any }> {
  let payload: any = null
  try { payload = JSON.parse(raw.toString('utf8')) } catch {}
  const v = verifyCakto(raw, h, payload?.secret, deps.secret, deps.toleranceSec, deps.nowSec?.())
  if (!v.ok) return { status: v.reason === 'segredo_nao_configurado' ? 500 : 401, body: { error: v.reason } }
  if (!payload) return { status: 400, body: { error: 'json_invalido' } }
  const results: any[] = []
  for (const d of parseCakto(payload, deps)) {
    let first: 'new' | 'duplicate'
    try { first = await deps.events.insert(d.eventKey, d.sanitized) } catch { return { status: 503, body: { error: 'armazenamento_indisponivel' } } }
    if (first === 'duplicate') { results.push({ key: d.eventKey.slice(0, 8), duplicate: true }); continue }
    if (d.action === 'ignore') { await deps.events.finish(d.eventKey, { processed: true, error: 'ignorado: ' + d.reason }); results.push({ ignored: d.reason }); continue }
    try { await processDecision(deps.store, d); await deps.events.finish(d.eventKey, { processed: true }); results.push({ action: d.action }) }
    catch (e: any) { await deps.events.finish(d.eventKey, { processed: false, error: String(e?.message ?? e).slice(0, 300) }).catch(() => {}); results.push({ failed: true }) }
  }
  // 2xx: evento recebido e guardado. Falhas de processamento ficam registradas e podem ser reprocessadas no painel.
  return { status: 200, body: { ok: true, results } }
}

/** Reprocessa um evento já guardado (payload já minimizado). */
export async function reprocessStored(payload: unknown, cfg: ParseCfg, st: Store): Promise<{ ok: boolean; error?: string }> {
  try {
    for (const d of parseCakto(payload, cfg)) if (d.action !== 'ignore') await processDecision(st, d)
    return { ok: true }
  } catch (e: any) { return { ok: false, error: String(e?.message ?? e).slice(0, 300) } }
}
