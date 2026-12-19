import Link from 'next/link'
import { adminCtx } from '@/lib/ctx'
import { adminClient } from '@/lib/supabase/admin'
import { reprocessEvent } from '../actions'
export default async function Page() {
  await adminCtx(); const { data } = await adminClient().from('webhook_events').select('*').order('received_at', { ascending: false }).limit(30)
  return (<><p className="crumb"><Link href="/admin">Administração</Link> / Eventos da Cakto</p><h1>Eventos recebidos</h1>
    <p className="mu">Guardamos só o necessário de cada evento: pedido, situação, nome e e-mail. CPF, telefone, endereço e cartão não são gravados.</p>
    {(data ?? []).map((e: any) => { const ign = (e.error ?? '').startsWith('ignorado'); const bad = !e.processed || (e.error && !ign)
      return (<details key={e.id} className="box" style={{ marginTop: 10 }}><summary>{new Date(e.received_at).toLocaleString('pt-BR')} · {e.payload?.event ?? '?'} · {e.payload?.data?.refId ?? ''} · {bad ? 'FALHOU: ' + (e.error ?? 'não processado') : ign ? e.error : 'processado'}</summary>
        <pre style={{ overflow: 'auto', fontSize: 12 }}>{JSON.stringify(e.payload, null, 2)}</pre>
        {bad && <form action={reprocessEvent.bind(null, e.id)}><button className="btn ghost">Reprocessar</button></form>}</details>) })}
    {!data?.length && <p className="mu">Nenhum evento ainda.</p>}</>)
}
