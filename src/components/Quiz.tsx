'use client'
import { useState } from 'react'
const LV: any = { basico: 'básico', intermediario: 'intermediário', avancado: 'avançado' }
export function Quiz({ items }: { items: any[] }) {
  const [pick, setPick] = useState<Record<string, number>>({}), [shown, setShown] = useState<Record<string, boolean>>({})
  return (<>{items.map((e, n) => (<div className="quiz" key={e.id}><b>Exercício {n + 1} · {LV[e.level]}</b><p>{e.prompt}</p>
    {e.options.map((o: string, i: number) => (<label key={i} style={{ display: 'block', padding: '6px 0' }}><input type="radio" name={e.id} disabled={shown[e.id]} onChange={() => setPick({ ...pick, [e.id]: i })} /> {o}</label>))}
    {!shown[e.id] ? <button className="btn ghost" disabled={pick[e.id] === undefined} onClick={() => setShown({ ...shown, [e.id]: true })}>Verificar</button>
      : <p><span className="ok">{pick[e.id] === e.answer_index ? 'Correto. ' : `Resposta certa: ${e.options[e.answer_index]}. `}</span>{e.explanation}</p>}</div>))}</>)
}
