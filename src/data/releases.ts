export const VERSION = 'v13.6.0' as const;
export const RELEASE_TAG_URL = `https://github.com/42Wor/maazdb/releases/tag/${VERSION}`;
export const ASSET_BASE      = `https://github.com/42Wor/maazdb/releases/download/${VERSION}`;

export type AssetKind = 'archive' | 'installer' | 'checksums';

export interface ReleaseAsset {
  name: string;
  kind: AssetKind;
  url: string;
}

export interface PlatformRelease {
  id: 'linux' | 'macos' | 'windows';
  label: string;
  arch: string;
  primary: ReleaseAsset;
  extras: ReleaseAsset[];
  checksums: ReleaseAsset;
  oneLiner?: { shell: 'sh' | 'powershell'; command: string };
}

export const PLATFORMS: readonly PlatformRelease[] = [
  {
    id: 'linux',
    label: 'Linux',
    arch: 'amd64',
    primary:   { name: 'maazdb-linux-amd64.tar.gz', kind: 'archive', url: `${ASSET_BASE}/maazdb-linux-amd64.tar.gz` },
    extras:    [],
    checksums: { name: 'checksums-linux.txt', kind: 'checksums', url: `${ASSET_BASE}/checksums-linux.txt` },
    oneLiner:  { shell: 'sh', command: 'curl -sSfL https://maazdb.vercel.app/install.sh | sh' },
  },
  {
    id: 'macos',
    label: 'macOS',
    arch: 'arm64',
    primary:   { name: 'maazdb-macos-arm64.tar.gz', kind: 'archive', url: `${ASSET_BASE}/maazdb-macos-arm64.tar.gz` },
    extras:    [],
    checksums: { name: 'checksums-macos.txt', kind: 'checksums', url: `${ASSET_BASE}/checksums-macos.txt` },
    oneLiner:  { shell: 'sh', command: 'curl -sSfL https://maazdb.vercel.app/install.sh | sh' },
  },
  {
    id: 'windows',
    label: 'Windows',
    arch: 'x64',
    primary:   { name: 'maazdb-windows-installer-x64.exe', kind: 'installer', url: `${ASSET_BASE}/maazdb-windows-installer-x64.exe` },
    extras:    [{ name: 'maazdb-windows-amd64.zip', kind: 'archive', url: `${ASSET_BASE}/maazdb-windows-amd64.zip` }],
    checksums: { name: 'checksums-windows.txt', kind: 'checksums', url: `${ASSET_BASE}/checksums-windows.txt` },
    oneLiner:  { shell: 'powershell', command: 'irm https://maazdb.vercel.app/install.ps1 | iex' },
  },
];

export const INSTALL_SCRIPTS = {
  sh:  { path: '/install.sh',  command: 'curl -sSfL https://maazdb.vercel.app/install.sh | sh' },
  ps1: { path: '/install.ps1', command: 'irm https://maazdb.vercel.app/install.ps1 | iex' },
} as const;