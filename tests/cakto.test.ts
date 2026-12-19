// Testes locais da integração Cakto. Eventos SINTÉTICOS (formato da documentação), não são eventos reais.
import assert from 'node:assert/strict'
import { createHmac } from 'node:crypto'
import { parseCakto, verifyCakto } from '../src/lib/cakto'
import { handleCakto, reprocessStored, type Deps, type Store, type EventsRepo } from '../src/lib/cakto-handler'

const SECRET = 'segredo-de-teste-0000', NOW = 1_800_000_000
const PROD = { id: 'cd287b31-d4b7-4e94-858a-96e05ce2f4a2', short_id: '42bruPi', name: 'Gabaritei Tudo', type: 'unique' }
const order = (o: any = {}) => ({ id: 'ord-1', refId: 'REF1', status: 'paid', offer_type: 'main', baseAmount: 19.9, amount: 19.9, currency: 'BRL', paymentMethod: 'pix',
  customer: { id: 1, name: 'Maria Souza', email: 'Maria.Souza@Example.com', phone: '5511999998888', birthDate: '2010-01-01', docType: 'cpf', docNumber: '12345678909' },
  address: { street: 'Rua Secreta 1', zipcode: '01000000' }, card: { holderName: 'MARIA S', lastDigits: '4242', brand: 'visa' }, pix: { qrCode: 'QR-SECRETO' },
  commissions: [{ user: 'dono@x.com' }], product: PROD, createdAt: '2026-12-01T10:00:00-03:00', paidAt: '2026-12-01T10:01:00-03:00', refundedAt: null, chargedbackAt: null, canceledAt: null, ...o })
const body = (event: string, data: any, secret = SECRET) => JSON.stringify({ secret, event, data })
const sign = (raw: string, ts = NOW, key = SECRET) => ({ timestamp: String(ts), signature: 'v1=' + createHmac('sha256', key).update(`${ts}.${raw}`).digest('hex') })

function makeDeps(over: Partial<Deps> = {}, flags: any = {}) {
  const users = new Map<string, string>(), ent = new Map<string, string>(), orders = new Map<string, any>(), ev = new Map<string, any>(), audit: string[] = [], invites: string[] = []
  const store: Store = {
    async findUserIdByEmail(e) { return users.get(e) ?? null },
    async inviteUser(e) { if (flags.failInvite) throw new Error('convite: SMTP indisponivel'); const id = 'u-' + (users.size + 1); users.set(e, id); invites.push(e); return id },
    async setEntitlement(u, s) { ent.set(u, s) },
    async getOrder(id) { return orders.get(id) ?? null },
    async upsertOrder(o) { orders.set(o.externalId, o) },
    async countGrantedOrders(email, except) { return [...orders.values()].filter((o) => o.email === email && o.status === 'grant' && o.externalId !== except).length },
    async audit(a) { audit.push(a) } }
  const events: EventsRepo = {
    async insert(k, p) { if (flags.failEvents) throw new Error('db down'); if (ev.has(k)) return 'duplicate'; ev.set(k, { payload: p, processed: false }); return 'new' },
    async finish(k, r) { Object.assign(ev.get(k), r) } }
  const deps: Deps = { secret: SECRET, toleranceSec: 3600, productIds: [], events, store, nowSec: () => NOW, ...over }
  return { deps, users, ent, orders, ev, audit, invites }
}
const post = (raw: string, deps: Deps, h = sign(raw)) => handleCakto(Buffer.from(raw), h, deps)
let n = 0; const t = async (name: string, f: () => any) => { await f(); n++; console.log('  ok', name) }

;(async () => {
  console.log('Autenticidade')
  const raw = body('purchase_approved', order())
  await t('assinatura valida', () => assert.equal(verifyCakto(raw, sign(raw), 'x', SECRET, 3600, NOW).ok, true))
  await t('segredo errado na assinatura', () => assert.equal(verifyCakto(raw, sign(raw, NOW, 'outro'), 'x', SECRET, 3600, NOW).reason, 'assinatura_invalida'))
  await t('corpo adulterado', () => assert.equal(verifyCakto(raw + ' ', sign(raw), 'x', SECRET, 3600, NOW).reason, 'assinatura_invalida'))
  await t('horario fora da janela', () => assert.equal(verifyCakto(raw, sign(raw, NOW - 4000), 'x', SECRET, 3600, NOW).reason, 'timestamp_fora_da_janela'))
  await t('assinatura sem horario', () => assert.equal(verifyCakto(raw, { signature: 'v1=abc' }, 'x', SECRET, 3600, NOW).reason, 'timestamp_ausente'))
  await t('sem assinatura: segredo do corpo certo', () => assert.equal(verifyCakto(raw, {}, SECRET, SECRET, 3600, NOW).ok, true))
  await t('sem assinatura: segredo do corpo errado ou ausente', () => { assert.equal(verifyCakto(raw, {}, 'x', SECRET).ok, false); assert.equal(verifyCakto(raw, {}, undefined, SECRET).ok, false) })
  await t('assinatura invalida NAO cai no segredo do corpo', () => assert.equal(verifyCakto(raw, { timestamp: String(NOW), signature: 'v1=errada' }, SECRET, SECRET, 3600, NOW).ok, false))
  await t('segredo nao configurado', () => assert.equal(verifyCakto(raw, sign(raw), SECRET, '').reason, 'segredo_nao_configurado'))
  await t('varias assinaturas no cabecalho (v2 futura)', () => { const s = sign(raw); assert.equal(verifyCakto(raw, { ...s, signature: 'v2=zzz, ' + s.signature }, 'x', SECRET, 3600, NOW).ok, true) })

  console.log('Regras de decisao')
  const cfg = { productIds: [] as string[] }
  const dec = (e: string, d: any, c = cfg) => parseCakto({ event: e, data: d }, c)[0]
  await t('compra aprovada e paga = liberar', () => { const d = dec('purchase_approved', order()); assert.equal(d.action, 'grant'); assert.equal(d.email, 'maria.souza@example.com') })
  await t('compra aprovada nao paga = ignorar', () => assert.match(dec('purchase_approved', order({ status: 'waiting_payment' })).reason, /status_nao_pago/))
  await t('reembolso = revogar', () => assert.equal(dec('refund', order({ status: 'refunded', refundedAt: '2026-12-05T10:00:00-03:00' })).action, 'revoke'))
  await t('chargeback confirmado = revogar', () => assert.equal(dec('chargeback', order({ status: 'chargedback', chargedbackAt: 'x' })).action, 'revoke'))
  await t('pre-chargeback/MED = ignorar e anotar', () => assert.match(dec('chargeback', order({ status: 'MED' })).reason, /chargeback_nao_confirmado:MED/))
  await t('eventos sem efeito', () => { for (const e of ['purchase_refused', 'pix_gerado', 'boleto_gerado', 'refund_requested', 'subscription_created', 'subscription_canceled']) assert.equal(dec(e, order()).action, 'ignore', e) })
  await t('abandono de checkout (sem id) nao quebra', () => assert.equal(dec('checkout_abandonment', { customerEmail: 'a@b.com', offer: { id: 'x' }, createdAt: 'z' }).action, 'ignore'))
  await t('data vazia / nula nao quebra', () => { assert.equal(dec('purchase_approved', null).action, 'ignore'); assert.equal(dec('purchase_approved', 'texto').action, 'ignore') })
  await t('e-mail invalido nao libera', () => assert.equal(dec('purchase_approved', order({ customer: { name: 'x', email: 'sem-arroba' } })).reason, 'email_invalido'))
  await t('filtro de produto (id e short_id)', () => {
    assert.equal(dec('purchase_approved', order(), { productIds: [PROD.id] }).action, 'grant'); assert.equal(dec('purchase_approved', order(), { productIds: ['42bruPi'] }).action, 'grant')
    assert.equal(dec('purchase_approved', order(), { productIds: ['outro'] }).reason, 'produto_nao_autorizado') })
  await t('webhook V2 (data em lista) processa cada pedido', () => { const r = parseCakto({ event: 'purchase_approved', data: [order(), order({ id: 'ord-2' })] }, cfg); assert.equal(r.length, 2); assert.equal(r[1].orderId, 'ord-2') })
  await t('chave: igual para repeticao, diferente entre evento/situacao', () => {
    const a = dec('purchase_approved', order()).eventKey; assert.equal(a, dec('purchase_approved', order()).eventKey)
    assert.notEqual(a, dec('refund', order({ status: 'refunded' })).eventKey) })
  await t('minimizacao: nada de CPF, telefone, endereco, cartao, Pix, comissoes', () => {
    const j = JSON.stringify(dec('purchase_approved', order()).sanitized)
    for (const x of ['12345678909', '5511999998888', 'Rua Secreta', '4242', 'QR-SECRETO', 'dono@x.com', 'docNumber', '2010-01-01']) assert.ok(!j.includes(x), 'vazou: ' + x)
    assert.ok(j.includes('Maria Souza') && j.includes('ord-1')) })

  console.log('Fluxo completo (webhook -> conta -> acesso)')
  await t('compra aprovada: cria conta, convida, libera, guarda minimizado', async () => {
    const m = makeDeps(); const r = await post(raw, m.deps)
    assert.equal(r.status, 200); assert.deepEqual(m.invites, ['maria.souza@example.com']); assert.equal(m.ent.get('u-1'), 'active')
    assert.equal(m.orders.get('ord-1').status, 'grant'); assert.ok(![...m.ev.values()].some((e) => JSON.stringify(e).includes('12345678909'))) })
  await t('evento reenviado: nao duplica convite nem acesso', async () => {
    const m = makeDeps(); await post(raw, m.deps); const r = await post(raw, m.deps)
    assert.equal(r.status, 200); assert.equal(m.invites.length, 1); assert.equal(m.ev.size, 1); assert.deepEqual(r.body.results, [{ key: r.body.results[0].key, duplicate: true }]) })
  await t('mesmo e-mail ja cadastrado: libera sem novo convite', async () => {
    const m = makeDeps(); m.users.set('maria.souza@example.com', 'u-9'); await post(raw, m.deps)
    assert.equal(m.invites.length, 0); assert.equal(m.ent.get('u-9'), 'active') })
  await t('reembolso revoga', async () => {
    const m = makeDeps(); await post(raw, m.deps)
    const rf = body('refund', order({ status: 'refunded', refundedAt: '2026-12-05T10:00:00-03:00' })); const r = await post(rf, m.deps)
    assert.equal(r.status, 200); assert.equal(m.ent.get('u-1'), 'revoked'); assert.equal(m.orders.get('ord-1').status, 'revoke') })
  await t('chargeback confirmado revoga; MED nao', async () => {
    const m = makeDeps(); await post(raw, m.deps)
    await post(body('chargeback', order({ status: 'MED', chargedbackAt: 'a' })), m.deps); assert.equal(m.ent.get('u-1'), 'active')
    await post(body('chargeback', order({ status: 'chargedback', chargedbackAt: 'b' })), m.deps); assert.equal(m.ent.get('u-1'), 'revoked') })
  await t('revoga usando o e-mail do pedido guardado, mesmo se o evento vier sem e-mail', async () => {
    const m = makeDeps(); await post(raw, m.deps)
    await post(body('refund', order({ status: 'refunded', refundedAt: 'r', customer: { name: 'x' } })), m.deps); assert.equal(m.ent.get('u-1'), 'revoked') })
  await t('duas compras: reembolsar uma mantem o acesso', async () => {
    const m = makeDeps(); await post(raw, m.deps); await post(body('purchase_approved', order({ id: 'ord-2', refId: 'REF2' })), m.deps)
    await post(body('refund', order({ status: 'refunded', refundedAt: 'r' })), m.deps); assert.equal(m.ent.get('u-1'), 'active')
    await post(body('refund', order({ id: 'ord-2', status: 'refunded', refundedAt: 'r2' })), m.deps); assert.equal(m.ent.get('u-1'), 'revoked') })
  await t('reembolso de comprador desconhecido nao quebra', async () => {
    const m = makeDeps(); const r = await post(body('refund', order({ status: 'refunded', refundedAt: 'r' })), m.deps); assert.equal(r.status, 200); assert.equal(m.ent.size, 0) })
  await t('recompra depois de reembolso reativa', async () => {
    const m = makeDeps(); await post(raw, m.deps); await post(body('refund', order({ status: 'refunded', refundedAt: 'r' })), m.deps)
    await post(body('purchase_approved', order({ id: 'ord-3', refId: 'R3' })), m.deps); assert.equal(m.ent.get('u-1'), 'active'); assert.equal(m.invites.length, 1) })
  await t('produto de outra oferta nao libera', async () => {
    const m = makeDeps({ productIds: ['outro'] }); await post(raw, m.deps); assert.equal(m.ent.size, 0); assert.equal(m.invites.length, 0) })

  console.log('Respostas de erro e recuperacao')
  await t('sem assinatura nem segredo: 401 e nada gravado', async () => {
    const m = makeDeps(); const r = await handleCakto(Buffer.from(raw.replace(SECRET, 'x')), {}, m.deps); assert.equal(r.status, 401); assert.equal(m.ev.size, 0); assert.equal(m.invites.length, 0) })
  await t('assinatura de outro segredo: 401', async () => { const m = makeDeps(); assert.equal((await post(raw, m.deps, sign(raw, NOW, 'x'))).status, 401) })
  await t('JSON invalido (assinado): 400', async () => { const bad = '{nao e json'; const m = makeDeps(); assert.equal((await post(bad, m.deps, sign(bad))).status, 400) })
  await t('servidor sem segredo configurado: 500', async () => { const m = makeDeps({ secret: '' }); assert.equal((await post(raw, m.deps)).status, 500) })
  await t('armazenamento fora do ar: 503', async () => { const m = makeDeps({}, { failEvents: true }); assert.equal((await post(raw, m.deps)).status, 503) })
  await t('falha ao convidar: 2xx, erro registrado, reprocessar resolve', async () => {
    const flags: any = { failInvite: true }; const m = makeDeps({}, flags); const r = await post(raw, m.deps)
    assert.equal(r.status, 200); const e = [...m.ev.values()][0]; assert.equal(e.processed, false); assert.match(e.error, /SMTP/); assert.equal(m.ent.size, 0)
    flags.failInvite = false; const rp = await reprocessStored(e.payload, m.deps, m.deps.store)
    assert.equal(rp.ok, true); assert.equal(m.ent.get('u-1'), 'active'); assert.equal(m.invites.length, 1)
    assert.equal((await reprocessStored(e.payload, m.deps, m.deps.store)).ok, true); assert.equal(m.invites.length, 1) })
  await t('reprocessar evento minimizado (sem CPF etc.) funciona', async () => { const m = makeDeps(); await post(raw, m.deps); const e = [...m.ev.values()][0]; assert.equal((await reprocessStored(e.payload, m.deps, m.deps.store)).ok, true) })
  await t('assinatura valida com corpo acentuado (bytes exatos)', async () => {
    const r2 = body('purchase_approved', order({ customer: { name: 'José Conceição', email: 'jose@x.com' } })); const m = makeDeps(); assert.equal((await post(r2, m.deps)).status, 200); assert.equal(m.invites[0], 'jose@x.com') })
  console.log(`\nTODOS OS ${n} TESTES DA CAKTO PASSARAM`)
})().catch((e) => { console.error('FALHOU:', e.message); process.exit(1) })
