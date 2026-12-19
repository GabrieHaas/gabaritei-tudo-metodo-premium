import './globals.css'
import 'katex/dist/katex.min.css'
export const metadata = { title: 'Gabaritei Tudo', description: 'Seu universo de estudos em um só lugar.', icons: { icon: '/img/logo.png' } }
export default function Root({ children }: { children: React.ReactNode }) {
  return (<html lang="pt-BR"><head>
    <meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover" />
    <link rel="preconnect" href="https://fonts.googleapis.com" /><link rel="preconnect" href="https://fonts.gstatic.com" crossOrigin="" />
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@300;400;500;700&family=Source+Serif+4:opsz,wght@8..60,400;8..60,600&display=swap" rel="stylesheet" />
  </head><body>{children}</body></html>)
}
