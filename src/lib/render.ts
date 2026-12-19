import { Marked } from 'marked'
import markedKatex from 'marked-katex-extension'
const esc = (s: string) => s.replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' } as any)[c])
const md = new Marked({ gfm: true })
md.use(markedKatex({ throwOnError: false, output: 'html' }))
// Segurança: HTML cru é descartado; imagens só do nosso armazenamento; links só http(s)/mailto.
md.use({ renderer: {
  html: () => '',
  image({ href, text }: any) { return /^storage:\/\/lesson-files\/[\w\-./]+$/.test(href) ? `<img src="${esc(href)}" alt="${esc(text)}" loading="lazy">` : '' },
  link({ href, tokens }: any) { const t = (this as any).parser.parseInline(tokens); return /^(https?:\/\/|mailto:)/i.test(href) ? `<a href="${esc(href)}" rel="noopener noreferrer" target="_blank">${t}</a>` : t },
} })
export function mdToHtml(src: string): string { return md.parse(src ?? '', { async: false }) as string }
/** Troca storage://lesson-files/... por links temporários (1h) que respeitam as permissões do usuário. */
export async function renderMd(src: string, s: any): Promise<string> {
  let html = mdToHtml(src)
  const paths = [...new Set([...html.matchAll(/storage:\/\/lesson-files\/([\w\-./]+)/g)].map((m) => m[1]))]
  if (paths.length) {
    const { data } = await s.storage.from('lesson-files').createSignedUrls(paths, 3600)
    for (const r of data ?? []) if (r.signedUrl) html = html.split(`storage://lesson-files/${r.path}`).join(r.signedUrl)
  }
  return html
}
