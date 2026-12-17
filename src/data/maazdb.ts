export const VERSION = 'v13.6.0' as const;
export const PROTOCOL_VERSION = '2.1' as const;

export const SITE = {
  name: 'MaazDB',
  tagline: 'Proprietary Rust Columnar Database Engine',
  description:
    'MaazDB v13.6.0 is a closed-source Rust relational database with append-first WAL durability, 4 KB ChaCha20 columnar storage, lock-free MVCC reads, and public 2.0.0 SDKs over TLS 1.3 Protocol v2.1.',
  version: VERSION,
  protocolVersion: PROTOCOL_VERSION,
  url: 'https://maazdb.vercel.app',
  email: 'wwork4287@gmail.com',
  ogImage: '/images/maazdb-og.png',
  logo: '/images/maazdb-logo-256.png',
  logoFull: '/images/maazdb-logo.png',
  nav: [
    { label: 'Docs', href: '/docs/' },
    { label: 'Ecosystem', href: '/ecosystem/' },
    { label: 'Install', href: '/install/' },
  ],
  socials: [
    { id: 'github', label: 'GitHub', handle: '42Wor', href: 'https://github.com/42Wor' },
    { id: 'x', label: 'X', handle: '@wwork4287', href: 'https://x.com/wwork4287' },
    { id: 'instagram', label: 'Instagram', handle: '@maa.zwaheed', href: 'https://instagram.com/maa.zwaheed' },
    { id: 'huggingface', label: 'HuggingFace', handle: 'Maazwaheed', href: 'https://huggingface.co/Maazwaheed' },
    { id: 'portfolio', label: 'Portfolio', handle: 'maaz-dev.vercel.app', href: 'https://maaz-dev.vercel.app/' },
    { id: 'portal', label: 'Portal', handle: 'portal.mbktech.org', href: 'https://portal.mbktech.org/@maaz.waheed' },
  ],
} as const;

export const SOURCE_BOUNDARY = [
  {
    component: 'maazdb-server',
    role: 'Core Database Engine',
    visibility: 'Closed Source',
    license: 'Proprietary compiled binaries (v13.6.0)',
    distribution: 'Private server releases served via /install/ (Linux amd64, macOS arm64, Windows x64)',
    isPublic: false,
  },
  {
    component: 'maazdb-cli',
    role: 'Interactive SQL REPL, Batch Runner & TUI Monitor',
    visibility: 'Public',
    license: 'Public CLI binary & client tooling',
    distribution: 'Bundled in v13.6.0 installers & 42Wor/maazdb-cli',
    isPublic: true,
  },
  {
    component: 'maazdb-rs / py / go / js',
    role: 'Official Language Drivers (v2.0.0)',
    visibility: 'Public',
    license: 'Open client SDK repositories',
    distribution: 'crates.io · PyPI · pkg.go.dev · npm · GitHub',
    isPublic: true,
  },
] as const;

export interface ClientSnippet {
  id: 'cli' | 'rust' | 'python' | 'go' | 'node';
  label: string;
  packageName: string;
  version: string;
  driverId: string;
  install: string;
  registry?: { label: string; url: string };
  repo?: string;
  docsHref: string;
  lang: string;
  code: string;
}

export const CLIENT_ECOSYSTEM: readonly ClientSnippet[] = [
  {
    id: 'cli',
    label: 'CLI',
    packageName: 'maazdb-cli',
    version: 'v13.6.0',
    driverId: 'maazdb-cli-client-v1',
    install: 'maazdb-cli -c   # Configure host, port, credentials',
    docsHref: '/docs/cli/',
    lang: 'sh',
    code: `# Interactive TLS 1.3 REPL + TUI telemetry monitor
maazdb-cli
maazdb-cli -m                # Live CPU, RAM, disk & server monitor
maazdb-cli -f json seed.sql  # Batch script with JSON formatter`,
  },
  {
    id: 'rust',
    label: 'Rust',
    packageName: 'maazdb-rs',
    version: '2.0.0',
    driverId: 'maazdb-rust-driver-v1',
    install: 'cargo add maazdb-rs && cargo add tokio --features full',
    registry: { label: 'crates.io', url: 'https://crates.io/crates/maazdb-rs' },
    repo: 'https://github.com/42Wor/maazdb-rs',
    docsHref: '/docs/sdk-rust/',
    lang: 'rust',
    code: `use maazdb_rs::MaazDB;

let db = MaazDB::connect("127.0.0.1", 8888, "admin", "admin").await?;
db.query("USE demo_db;").await?;

let db_a = db.clone();
let db_b = db.clone();
let (r1, r2) = tokio::try_join!(
    tokio::spawn(async move { db_a.query("SELECT * FROM products ORDER BY id;").await }),
    tokio::spawn(async move { db_b.query("SELECT COUNT(*) FROM products;").await }),
)?;`,
  },
  {
    id: 'python',
    label: 'Python',
    packageName: 'maazdb-py',
    version: '2.0.0',
    driverId: 'maazdb-python-sdk-v1',
    install: 'pip install maazdb-py',
    registry: { label: 'PyPI', url: 'https://pypi.org/project/maazdb-py/' },
    repo: 'https://github.com/42Wor/maazdb-py',
    docsHref: '/docs/sdk-python/',
    lang: 'python',
    code: `from maazdb import MaazDB

with MaazDB() as db:
    db.connect("127.0.0.1", 8888, "admin", "admin")
    db.query("USE py_app;")
    db.query("INSERT INTO events (title) VALUES ('boot');")
    # Automatically tagged with FLAG_EARLY_DATA (0x02)
    print(db.query("SELECT * FROM events;"))`,
  },
  {
    id: 'go',
    label: 'Go',
    packageName: 'github.com/42Wor/maazdb-go/v2',
    version: 'v2.0.0',
    driverId: 'maazdb-go-client-v1',
    install: 'go get github.com/42Wor/maazdb-go/v2',
    registry: { label: 'pkg.go.dev', url: 'https://pkg.go.dev/github.com/42Wor/maazdb-go/v2' },
    repo: 'https://github.com/42Wor/maazdb-go',
    docsHref: '/docs/sdk-go/',
    lang: 'go',
    code: `import "github.com/42Wor/maazdb-go/v2/maazdb"

db, err := maazdb.Connect("127.0.0.1", 8888, "admin", "admin")
if err != nil { log.Fatal(err) }
defer db.Close()

db.Query("USE go_app;")
res, err := db.Query("SELECT * FROM users;") // 0x02 FLAG_EARLY_DATA`,
  },
  {
    id: 'node',
    label: 'Node.js',
    packageName: 'maazdb-js',
    version: '2.0.0',
    driverId: 'maazdb-nodejs-driver-v1',
    install: 'npm install maazdb-js',
    registry: { label: 'npm', url: 'https://www.npmjs.com/package/maazdb-js' },
    repo: 'https://github.com/42Wor/maazdb-js',
    docsHref: '/docs/sdk-node/',
    lang: 'javascript',
    code: `const MaazDB = require('maazdb-js');

const db = new MaazDB();
await db.connect('127.0.0.1', 8888, 'admin', 'admin');
await db.query('USE node_app;');

const rows = await db.query('SELECT * FROM users ORDER BY id;');
db.close();`,
  },
] as const;

export const RELEASE_TAG_URL = '/install/';
export const ASSET_BASE = `/api/download/?tag=${VERSION}&asset=`;

export interface PlatformRelease {
  id: 'linux' | 'macos' | 'windows';
  label: string;
  arch: string;
  oneLiner: { shell: string; command: string };
  primary: { name: string; kind: string; url: string };
  extras: readonly { name: string; kind: string; url: string }[];
  checksums: { name: string; url: string };
  verifyCmd: string;
  notes: string;
}

export const PLATFORMS: readonly PlatformRelease[] = [
  {
    id: 'linux',
    label: 'Linux',
    arch: 'amd64',
    oneLiner: { shell: 'sh', command: 'curl -sSfL https://maazdb.vercel.app/install.sh | sh' },
    primary: { name: 'maazdb-linux-amd64.tar.gz', kind: 'Archive (.tar.gz)', url: `${ASSET_BASE}maazdb-linux-amd64.tar.gz` },
    extras: [],
    checksums: { name: 'checksums-linux.txt', url: `${ASSET_BASE}checksums-linux.txt` },
    verifyCmd: 'sha256sum -c checksums-linux.txt',
    notes: 'Verifies SHA-256, installs maazdb-server + maazdb-cli, and registers systemd when available.',
  },
  {
    id: 'macos',
    label: 'macOS',
    arch: 'arm64',
    oneLiner: { shell: 'sh', command: 'curl -sSfL https://maazdb.vercel.app/install.sh | sh' },
    primary: { name: 'maazdb-macos-arm64.tar.gz', kind: 'Archive (.tar.gz)', url: `${ASSET_BASE}maazdb-macos-arm64.tar.gz` },
    extras: [],
    checksums: { name: 'checksums-macos.txt', url: `${ASSET_BASE}checksums-macos.txt` },
    verifyCmd: 'shasum -a 256 -c checksums-macos.txt',
    notes: 'Verifies SHA-256, installs maazdb-server + maazdb-cli for Apple Silicon, and configures LaunchAgent.',
  },
  {
    id: 'windows',
    label: 'Windows',
    arch: 'x64',
    oneLiner: { shell: 'PowerShell', command: 'irm https://maazdb.vercel.app/install.ps1 | iex' },
    primary: { name: 'maazdb-windows-installer-x64.exe', kind: 'Installer (.exe)', url: `${ASSET_BASE}maazdb-windows-installer-x64.exe` },
    extras: [{ name: 'maazdb-windows-amd64.zip', kind: 'Portable (.zip)', url: `${ASSET_BASE}maazdb-windows-amd64.zip` }],
    checksums: { name: 'checksums-windows.txt', url: `${ASSET_BASE}checksums-windows.txt` },
    verifyCmd: 'Get-FileHash .\\maazdb-windows-installer-x64.exe -Algorithm SHA256',
    notes: 'Verifies SHA-256, installs server + CLI to User bin, updates PATH, and registers MaazDB service if Admin.',
  },
];

export const PROTOCOL = {
  version: '2.1',
  transport: 'TLS 1.3 (rustls / tokio-rustls)',
  tcpNoDelay: true,
  maxConcurrentQueries: 16,
  handshakeTimeoutSec: 5,
  idleTimeoutSec: 60,
  maxPayloadLabel: '10 MB (10,485,760 B)',
  headerBytes: 8,
  authDigest: 'HMAC-SHA256',
  passwordKdf: 'Argon2id',
} as const;

export const FRAME_FIELDS = [
  { id: 'ptype', offset: '0', size: '1 B', name: 'ptype', type: 'u8', endian: '—', color: 'red', description: 'Packet opcode distinguishing auth handshake, query, message, and result frames.' },
  { id: 'flags', offset: '1', size: '1 B', name: 'flags', type: 'u8', endian: '—', color: 'amber', description: 'Bitfield: 0x02 FLAG_EARLY_DATA enables 0-RTT read-only dispatch enforced by is_mutating().' },
  { id: 'req_id', offset: '2..4', size: '2 B', name: 'req_id', type: 'u16', endian: 'BE', color: 'blue', description: 'Multiplexing correlation identifier allowing up to 16 concurrent queries per TLS socket.' },
  { id: 'payload_len', offset: '4..8', size: '4 B', name: 'payload_len', type: 'u32', endian: 'BE', color: 'slate', description: 'Big-endian byte length of the raw payload immediately following the 8-byte header (strict 10 MB max).' },
] as const;

export const FLAGS = [
  { hex: '0x01', name: 'FLAG_COMPRESSED', status: 'reserved', description: 'Reserved header bit. Compression is not active in v13.6.0.' },
  { hex: '0x02', name: 'FLAG_EARLY_DATA', status: 'active', description: '0-RTT read-only opt-in. Server rejects mutations via is_mutating().' },
  { hex: '0x04', name: 'FLAG_LAST_CHUNK', status: 'reserved', description: 'Reserved for multi-frame streaming.' },
] as const;

export const PTYPES = [
  { hex: '0x10', name: 'CHALLENGE_REQ', dir: 'S → C', description: 'Server sends 32-byte random challenge nonce.' },
  { hex: '0x11', name: 'CHALLENGE_RESP', dir: 'C → S', description: 'username\\0password\\0driver_id\\0hmac_sha256_hex' },
  { hex: '0x12', name: 'AUTH_OK', dir: 'S → C', description: 'Challenge + Argon2id check accepted.' },
  { hex: '0x13', name: 'AUTH_ERR', dir: 'S → C', description: 'Authentication rejected.' },
  { hex: '0x20', name: 'QUERY', dir: 'C → S', description: 'SQL query execution frame.' },
  { hex: '0x02', name: 'MSG', dir: 'C → S', description: 'Control / message frame.' },
  { hex: '0x03', name: 'DATA', dir: 'S → C', description: 'Serialized query result payload.' },
] as const;

export const HANDSHAKE = [
  { step: '01', dir: 'S → C', opcode: '0x10 CHALLENGE_REQ', detail: 'Server sends 32-byte random nonce inside TLS 1.3 tunnel (5s timeout).' },
  { step: '02', dir: 'C → S', opcode: '0x11 CHALLENGE_RESP', detail: 'Client replies with username, password, allowed driver_id, and HMAC-SHA256 digest.' },
  { step: '03', dir: 'S → C', opcode: '0x12 AUTH_OK / 0x13 AUTH_ERR', detail: 'Server validates driver_id, HMAC-SHA256, and salted Argon2id hash in users.json.' },
] as const;