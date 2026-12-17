const REPO = '42Wor/maazdb';
const DEFAULT_TAG = 'v13.6.0';
const TAG_RE = /^v\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?$/;

const ALLOWED_ASSETS = new Set<string>([
  'maazdb-linux-amd64.tar.gz',
  'checksums-linux.txt',
  'maazdb-macos-arm64.tar.gz',
  'checksums-macos.txt',
  'maazdb-windows-installer-x64.exe',
  'maazdb-windows-amd64.zip',
  'checksums-windows.txt',
]);

interface GitHubAsset {
  readonly name: string;
  readonly url: string;
}

interface GitHubRelease {
  readonly assets?: readonly GitHubAsset[];
}

function getToken(): string | undefined {
  const proc = (globalThis as { process?: { env?: Record<string, string | undefined> } }).process;
  return proc?.env?.MAAZDB_RELEASE_TOKEN ?? proc?.env?.GITHUB_TOKEN;
}

function jsonError(status: number, message: string): Response {
  return new Response(JSON.stringify({ error: message }), {
    status,
    headers: {
      'Content-Type': 'application/json; charset=utf-8',
      'Cache-Control': 'no-store',
    },
  });
}

export async function GET(request: Request): Promise<Response> {
  const reqUrl = new URL(request.url);
  const rawTag = (reqUrl.searchParams.get('tag') ?? DEFAULT_TAG).trim();
  const tag = rawTag.startsWith('v') ? rawTag : `v${rawTag}`;
  const asset = (reqUrl.searchParams.get('asset') ?? '').trim();

  if (!TAG_RE.test(tag)) {
    return jsonError(400, 'Invalid release tag format.');
  }
  if (!ALLOWED_ASSETS.has(asset)) {
    return jsonError(400, 'Requested asset is not in the public allowlist.');
  }

  const token = getToken();
  if (!token) {
    return jsonError(503, 'Release download token is not configured.');
  }

  const ghHeaders: Record<string, string> = {
    Authorization: `Bearer ${token}`,
    Accept: 'application/vnd.github+json',
    'X-GitHub-Api-Version': '2022-11-28',
    'User-Agent': 'maazdb-website-release-proxy',
  };

  const relRes = await fetch(
    `https://api.github.com/repos/${REPO}/releases/tags/${encodeURIComponent(tag)}`,
    { headers: ghHeaders },
  );
  if (!relRes.ok) {
    return jsonError(relRes.status === 404 ? 404 : 502, 'Unable to resolve release metadata.');
  }

  const release = (await relRes.json()) as GitHubRelease;
  const match = release.assets?.find((item) => item.name === asset);
  if (!match) {
    return jsonError(404, `Asset '${asset}' not found in release ${tag}.`);
  }

  const assetRes = await fetch(match.url, {
    headers: {
      Authorization: `Bearer ${token}`,
      Accept: 'application/octet-stream',
      'X-GitHub-Api-Version': '2022-11-28',
      'User-Agent': 'maazdb-website-release-proxy',
    },
    redirect: 'manual',
  });

  const signedLocation = assetRes.headers.get('location');
  if (signedLocation && assetRes.status >= 300 && assetRes.status < 400) {
    return new Response(null, {
      status: 302,
      headers: {
        Location: signedLocation,
        'Cache-Control': 'no-store',
      },
    });
  }

  if (assetRes.ok && assetRes.body) {
    return new Response(assetRes.body, {
      status: 200,
      headers: {
        'Content-Type': 'application/octet-stream',
        'Content-Disposition': `attachment; filename="${asset}"`,
        'Cache-Control': 'no-store',
      },
    });
  }

  return jsonError(502, 'Failed to obtain download URL for asset.');
}