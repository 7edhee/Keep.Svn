export const APP_VERSION = '1.0.0';
export const APP_BUILD = '1';

export interface ReleaseAsset {
  name: string;
  downloadUrl: string;
  sizeBytes: number;
  contentType: string | null;
}

export interface UpdateInfo {
  currentVersion: string;
  latestVersion: string;
  updateAvailable: boolean;
  releaseName: string;
  releaseNotes: string;
  htmlUrl: string;
  publishedAt: string | null;
  assets: ReleaseAsset[];
}

export class UpdateCheckException extends Error {
  readonly offline: boolean;

  constructor(message: string, offline = false) {
    super(message);
    this.name = 'UpdateCheckException';
    this.offline = offline;
  }
}

/**
 * Strip a leading `v`/`V`, build metadata (`+...`), and surrounding space.
 */
export function normalizeVersion(version: string): string {
  let v = version.trim();
  if (v.startsWith('v') || v.startsWith('V')) {
    v = v.slice(1);
  }
  const plus = v.indexOf('+');
  if (plus >= 0) {
    v = v.slice(0, plus);
  }
  return v.trim();
}

interface VersionParts {
  core: number[];
  preRelease: string;
}

function parseVersionParts(version: string): VersionParts {
  let v = normalizeVersion(version);
  let preRelease = '';
  const dash = v.indexOf('-');
  if (dash >= 0) {
    preRelease = v.slice(dash + 1);
    v = v.slice(0, dash);
  }
  const core = v.split('.').map((part) => {
    const parsed = Number.parseInt(part.trim(), 10);
    return Number.isNaN(parsed) ? 0 : parsed;
  });
  return { core, preRelease };
}

function compareCore(a: number[], b: number[]): number {
  const len = Math.max(a.length, b.length);
  for (let i = 0; i < len; i++) {
    const x = i < a.length ? a[i] : 0;
    const y = i < b.length ? b[i] : 0;
    if (x < y) return -1;
    if (x > y) return 1;
  }
  return 0;
}

/**
 * Compare two semver-ish versions. Returns >0 if `a` is newer than `b`,
 * <0 if older, 0 if equal. Pre-release (e.g. `1.0.0-beta`) sorts before `1.0.0`.
 */
export function compareVersions(a: string, b: string): number {
  const pa = parseVersionParts(a);
  const pb = parseVersionParts(b);

  const core = compareCore(pa.core, pb.core);
  if (core !== 0) return core;

  if (pa.preRelease.length === 0 && pb.preRelease.length > 0) return 1;
  if (pa.preRelease.length > 0 && pb.preRelease.length === 0) return -1;
  if (pa.preRelease < pb.preRelease) return -1;
  if (pa.preRelease > pb.preRelease) return 1;
  return 0;
}

const API_BASE = 'https://api.github.com';

export async function checkForUpdate(params: {
  owner: string;
  repo: string;
  currentVersion: string;
  timeoutMs?: number;
}): Promise<UpdateInfo> {
  const owner = params.owner.trim();
  const repo = params.repo.trim();
  const timeoutMs = params.timeoutMs ?? 15000;

  if (!owner || !repo) {
    throw new UpdateCheckException(
      'No GitHub repository configured. Set the owner and repo name in Settings.',
    );
  }

  const url = `${API_BASE}/repos/${encodeURIComponent(owner)}/${encodeURIComponent(repo)}/releases/latest`;
  const controller = new AbortController();
  const timer = window.setTimeout(() => controller.abort(), timeoutMs);

  let response: Response;
  try {
    response = await fetch(url, {
      method: 'GET',
      headers: {
        Accept: 'application/vnd.github+json',
        'X-GitHub-Api-Version': '2022-11-28',
      },
      signal: controller.signal,
    });
  } catch (err) {
    window.clearTimeout(timer);
    if (err instanceof DOMException && err.name === 'AbortError') {
      throw new UpdateCheckException(
        'Timed out contacting GitHub. Are you online?',
        true,
      );
    }
    const msg = err instanceof Error ? err.message : String(err);
    const looksOffline =
      (typeof navigator !== 'undefined' && navigator.onLine === false) ||
      msg.toLowerCase().includes('fetch') ||
      msg.toLowerCase().includes('network');
    throw new UpdateCheckException(
      `Could not reach GitHub. ${looksOffline ? 'Are you online? ' : ''}(${msg})`,
      looksOffline,
    );
  } finally {
    window.clearTimeout(timer);
  }

  if (response.status === 404) {
    throw new UpdateCheckException(
      `No releases found for ${owner}/${repo} (or the repository is private).`,
    );
  }
  if (response.status === 403) {
    throw new UpdateCheckException(
      'GitHub refused the request (rate limit or permissions). Try again later.',
    );
  }
  if (response.status < 200 || response.status >= 300) {
    throw new UpdateCheckException(`GitHub returned HTTP ${response.status}.`);
  }

  let json: Record<string, unknown>;
  try {
    json = (await response.json()) as Record<string, unknown>;
  } catch {
    throw new UpdateCheckException('Could not parse GitHub response.');
  }

  const tag = typeof json.tag_name === 'string' ? json.tag_name : '';
  const latestVersion = normalizeVersion(tag);
  const currentNorm = normalizeVersion(params.currentVersion);
  const assetsRaw = Array.isArray(json.assets) ? json.assets : [];
  const assets: ReleaseAsset[] = assetsRaw
    .filter((a): a is Record<string, unknown> => typeof a === 'object' && a !== null)
    .map((a) => ({
      name: typeof a.name === 'string' ? a.name : '',
      downloadUrl:
        typeof a.browser_download_url === 'string' ? a.browser_download_url : '',
      sizeBytes: typeof a.size === 'number' ? a.size : 0,
      contentType: typeof a.content_type === 'string' ? a.content_type : null,
    }));

  return {
    currentVersion: currentNorm,
    latestVersion,
    updateAvailable: compareVersions(latestVersion, currentNorm) > 0,
    releaseName: typeof json.name === 'string' && json.name ? json.name : tag,
    releaseNotes: typeof json.body === 'string' ? json.body : '',
    htmlUrl: typeof json.html_url === 'string' ? json.html_url : '',
    publishedAt: typeof json.published_at === 'string' ? json.published_at : null,
    assets,
  };
}
