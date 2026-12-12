import { VERSION } from './releases';

export const SITE = {
  name: 'MaazDB',
  version: VERSION,
  url: 'https://maazdb.vercel.app',
  email: 'wwork4287@gmail.com',
  ogImage: '/images/maazdb-og.png',
  logo: '/images/maazdb-logo.png',
  icon: '/images/maazdb-ican.png',
  twitter: '@wwork4287',
  nav: [
    { label: 'Docs',      href: '/docs/' },
    { label: 'Ecosystem', href: '/ecosystem/' },
    { label: 'Install',   href: '/install/' },
  ],
  social: [
    { label: 'GitHub',      href: 'https://github.com/42Wor' },
    { label: 'X',           href: 'https://x.com/wwork4287' },
    { label: 'Instagram',   href: 'https://instagram.com/maa.zwaheed' },
    { label: 'HuggingFace', href: 'https://huggingface.co/Maazwaheed' },
    { label: 'Portfolio',   href: 'https://maaz-dev.vercel.app/' },
    { label: 'Portal',      href: 'https://portal.mbktech.org/@maaz.waheed' },
  ],
} as const;