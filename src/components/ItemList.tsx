'use client'
import Link from 'next/link'
import { useState } from 'react'
import { toggleFav } from '@/app/actions'
export type Item = { id: string; title: string; disc: string; discSlug: string; available: boolean; href: string; fav: boolean; grade?: string; stage?: string; levels?: string[] }
export function Rows({ items }: { items: Item[] }) {
  return (<div className="list">{items.map((i) => (
    <div className="it" key={i.id}><div className="t"><b>{i.title}</b><span className="mu">{i.disc}</span></div>
      {i.grade && <span className="tag">{i.grade}</span>}<span className={'tag ' + (i.available ? 'ok' : '')}>{i.available ? 'Disponível' : 'Em preparação'}</span>
      <form action={toggleFav.bind(null, i.id)}><button className={'fav ' + (i.fav ? 'on' : '')} aria-label="Favoritar" aria-pressed={i.fav}>{i.fav ? '★' : '☆'}</button></form>
      <Link className="btn ghost" href={i.href}>Abrir</Link></div>))}</div>)
}
export function Library({ items, discs }: { items: Item[]; discs: { slug: string; name: string }[] }) {
  const [q, setQ] = useState(''), [d, setD] = useState(''), [s, setS] = useState(''), [g, setG] = useState(''), [lv, setLv] = useState('')
  const grades = [...new Set(items.filter((i) => i.grade).map((i) => i.stage + '|' + i.grade))]
  const l = items.filter((i) => (!d || i.discSlug === d) && (!g || (i.stage + '|' + i.grade) === g) && (!lv || (i.levels ?? []).includes(lv)) && (!s || (i.available ? '1' : '0') === s) && (i.title + ' ' + i.disc).toLowerCase().includes(q.toLowerCase()))
  return (<><div className="tools"><input type="search" placeholder="Buscar módulo ou disciplina" aria-label="Buscar" value={q} onChange={(e) => setQ(e.target.value)} />
    <select aria-label="Disciplina" value={d} onChange={(e) => setD(e.target.value)}><option value="">Todas as disciplinas</option>{discs.map((x) => <option key={x.slug} value={x.slug}>{x.name}</option>)}</select>
    <select aria-label="Ano escolar" value={g} onChange={(e) => setG(e.target.value)}><option value="">Todos os anos</option>{grades.map((x) => <option key={x} value={x}>{x.replace('|', ' · ')}</option>)}</select>
    <select aria-label="Nível" value={lv} onChange={(e) => setLv(e.target.value)}><option value="">Todos os níveis</option><option value="basico">Básico</option><option value="intermediario">Intermediário</option><option value="avancado">Avançado</option></select>
    <select aria-label="Situação" value={s} onChange={(e) => setS(e.target.value)}><option value="">Qualquer situação</option><option value="1">Disponível</option><option value="0">Em preparação</option></select></div>
    <div className="box">{l.length ? <Rows items={l} /> : <p className="mu" style={{ margin: '6px 4px' }}>Nenhum módulo encontrado. Limpe a busca ou troque os filtros.</p>}</div></>)
}
