import { createHash, createHmac, timingSafeEqual } from 'node:crypto'
// Regras da integração Cakto (funções puras, sem rede). Formato conforme docs.cakto.com.br/conceitos/webhooks

export type Action = 'grant' | 'revoke' | 'ignore'
export type Decision = { action: Action; reason: string; event: string; eventKey: string; orderId: string; email: string; name: string; sanitized: { event: string; data: any } }
export type ParseCfg = { productIds: string[] }
const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]+$/
const s = (v: any) => (typeof v === 'string' ? v : v == null ? '' : String(v))
const eq = (a: string, b: string) => { const x = Buffer.from(a), y = Buffer.from(b); return x.length === y.length && timingSafeEqual(x, y) }

/** Assinatura (recomendada): HMAC-SHA256 de "{timestamp}.{corpo cru}" com o segredo; cabeçalho "v1=<hex>".
 *  Sem cabeçalho de assinatura, aceita o campo `secret` do corpo (alternativa documentada). */
export function verifyCakto(raw: Buffer | string, h: { timestamp?: string | null; signature?: string | null }, bodySecret: unknown, secret: string, toleranceSec = 3600, nowSec = Date.now() / 1000) {
  if (!secret) return { ok: false, reason: 'segredo_nao_configurado' }
  if (h.signature) {
    const ts = Number(h.timestamp)
    if (!h.timestamp || !Number.isFinite(ts)) return { ok: false, reason: 'timestamp_ausente' }
    if (Math.abs(nowSec - ts) > toleranceSec) return { ok: false, reason: 'timestamp_fora_da_janela' }
    const expected = 'v1=' + createHmac('sha256', secret).update(`${h.timestamp}.`).update(raw).digest('hex')
    return h.signature.split(',').some((x) => eq(x.trim(), expected)) ? { ok: true, reason: '' } : { ok: false, reason: 'assinatura_invalida' }
  }
  return typeof bodySecret === 'string' && eq(bodySecret, secret) ? { ok: true, reason: '' } : { ok: false, reason: 'segredo_invalido' }
}

/** Guarda só o necessário (minimização, LGPD): sem CPF, telefone, endereço, cartão, Pix, comissões. */
function pick(d: any) {
  return { id: d.id, refId: d.refId, status: d.status, offer_type: d.offer_type, amount: d.amount, currency: d.currency, paymentMethod: d.paymentMethod,
    createdAt: d.createdAt, paidAt: d.paidAt, refundedAt: d.refundedAt, chargedbackAt: d.chargedbackAt, canceledAt: d.canceledAt,
    customer: { name: d.customer?.name, email: d.customer?.email }, product: { id: d.product?.id, short_id: d.product?.short_id, name: d.product?.name } }
}
const hash = (...p: any[]) => createHash('sha256').update(p.map(s).join('|')).digest('hex')

function decideOne(event: string, d: any, cfg: ParseCfg): Decision {
  const ok = d && typeof d === 'object'
  const base = { event, orderId: ok ? s(d.id) : '', email: ok ? s(d.customer?.email).trim().toLowerCase() : '', name: ok ? s(d.customer?.name).trim() : '' }
  const sanitized = { event, data: ok ? pick(d) : {} }
  // chave de deduplicação: evento + pedido + situação + datas (um mesmo evento reenviado tem a mesma chave)
  const eventKey = ok && base.orderId ? hash(event, base.orderId, d.status, d.paidAt, d.refundedAt, d.chargedbackAt, d.canceledAt) : hash(event, JSON.stringify(d ?? null))
  const mk = (action: Action, reason = ''): Decision => ({ ...base, action, reason, eventKey, sanitized })
  if (!ok) return mk('ignore', 'sem_data')
  if (event === 'checkout_abandonment' || !base.orderId) return mk('ignore', 'sem_pedido')
  if (cfg.productIds.length && ![s(d.product?.id), s(d.product?.short_id)].some((x) => cfg.productIds.includes(x))) return mk('ignore', 'produto_nao_autorizado')
  if (event === 'purchase_approved') {
    if (d.status !== 'paid') return mk('ignore', 'status_nao_pago:' + s(d.status))
    return EMAIL.test(base.email) ? mk('grant') : mk('ignore', 'email_invalido')
  }
  if (event === 'refund') return mk('revoke')
  if (event === 'chargeback') return d.status === 'chargedback' ? mk('revoke') : mk('ignore', 'chargeback_nao_confirmado:' + s(d.status)) // pré-chargeback/MED chegam com outro status
  return mk('ignore', 'evento_sem_efeito')
}
/** Aceita `data` como objeto (webhook V1) ou lista (webhook V2). */
export function parseCakto(payload: any, cfg: ParseCfg): Decision[] {
  const event = s(payload?.event)
  return (Array.isArray(payload?.data) ? payload.data : [payload?.data]).map((d: any) => decideOne(event, d, cfg))
}
