export interface Sdk {
  id: 'rust' | 'python' | 'go' | 'node';
  language: string;
  packageName: string;
  version: string;
  install: string;
  registry: { label: string; url: string };
  repo: string;
  docsHref: string;
}

export const SDKS: readonly Sdk[] = [
  {
    id: 'rust',
    language: 'Rust',
    packageName: 'maazdb-rs',
    version: '2.0.0',
    install: 'cargo add maazdb-rs',
    registry: { label: 'crates.io', url: 'https://crates.io/crates/maazdb-rs' },
    repo: 'https://github.com/42Wor/maazdb-rs',
    docsHref: '/docs/sdk-rust/',
  },
  {
    id: 'python',
    language: 'Python',
    packageName: 'maazdb-py',
    version: '2.0.0',
    install: 'pip install maazdb-py',
    registry: { label: 'PyPI', url: 'https://pypi.org/project/maazdb-py/' },
    repo: 'https://github.com/42Wor/maazdb-py',
    docsHref: '/docs/sdk-python/',
  },
  {
    id: 'go',
    language: 'Go',
    packageName: 'github.com/42Wor/maazdb-go/v2',
    version: 'v2.0.0',
    install: 'go get github.com/42Wor/maazdb-go/v2',
    registry: { label: 'pkg.go.dev', url: 'https://pkg.go.dev/github.com/42Wor/maazdb-go/v2' },
    repo: 'https://github.com/42Wor/maazdb-go',
    docsHref: '/docs/sdk-go/',
  },
  {
    id: 'node',
    language: 'Node.js',
    packageName: 'maazdb-js',
    version: '2.0.0',
    install: 'npm install maazdb-js',
    registry: { label: 'npm', url: 'https://www.npmjs.com/package/maazdb-js' },
    repo: 'https://github.com/42Wor/maazdb-js',
    docsHref: '/docs/sdk-node/',
  },
] as const;