export async function moduleItems(s: any, userId: string) {
  const [{ data: mods }, { data: favs }] = await Promise.all([
    s.from('modules').select('id,title,sort,discipline:disciplines(slug,name,sort),grade:grades(name,sort,stage:stages(name,sort)),lessons(id,sort,level)'),
    s.from('favorites').select('module_id').eq('user_id', userId)])
  const fav = new Set((favs ?? []).map((f: any) => f.module_id))
  return (mods ?? []).sort((a: any, b: any) => a.discipline.sort - b.discipline.sort || a.sort - b.sort).map((m: any) => {
    const first = [...m.lessons].sort((a: any, b: any) => a.sort - b.sort)[0]
    return { id: m.id, title: m.title, disc: m.discipline.name, discSlug: m.discipline.slug, available: !!first,
      href: first ? `/aula/${first.id}` : `/disciplina/${m.discipline.slug}`, fav: fav.has(m.id), grade: m.grade?.name ?? '', stage: m.grade?.stage?.name ?? '', levels: [...new Set(m.lessons.map((x: any) => x.level))] }
  })
}
