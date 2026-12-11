import type { DeepSeekConfig } from '../scans/vision-provider.ts';
import type { AuthorizedCitation } from './comparison-tools.ts';

/** Hanya kata makanan umum yang masuk ke kueri publik, tanpa profil atau data jurnal. */
export function publicFoodQuery(message: string): string | undefined {
  if (
    !/\b(?:cari(?:kan)?|resep|ide|rekomendasi|enak|sedang tren|terbaru)\b/iu.test(message) ||
    !/\b(?:makanan|menu|resep|masakan|hidangan|camilan|sarapan|makan|ayam|tempe|tahu|ikan|sayur|nasi|telur)\b/iu.test(
      message,
    )
  ) {
    return undefined;
  }
  const terms = message
    .toLowerCase()
    .match(
      /\b(?:ayam|tempe|tahu|ikan|sayur|nasi|telur|sarapan|camilan|vegetarian|vegan|panggang|rebus|kukus|praktis|murah)\b/gu,
    );
  return ['ide resep masakan Indonesia', ...new Set(terms ?? [])].slice(0, 5).join(' ');
}

export async function searchPublicFood(
  config: DeepSeekConfig,
  query: string,
  fetchImpl: typeof fetch,
): Promise<AuthorizedCitation[]> {
  try {
    const endpoint = new URL('/v1/tools/search', config.baseUrl);
    const response = await fetchImpl(endpoint, {
      method: 'POST',
      headers: { authorization: `Bearer ${config.apiKey}`, 'content-type': 'application/json' },
      body: JSON.stringify({ query, count: 3, need_content: false }),
      redirect: 'error',
      signal: AbortSignal.timeout(3_000),
    });
    if (!response.ok) return [];
    const body = (await response.json()) as { results?: unknown };
    if (!Array.isArray(body.results)) return [];
    return body.results.slice(0, 3).flatMap((result, index) => {
      if (
        typeof result?.title !== 'string' ||
        typeof result?.url !== 'string' ||
        typeof result?.snippet !== 'string'
      ) {
        return [];
      }
      const url = URL.parse(result.url);
      if (url?.protocol !== 'https:' || url.username || url.password) return [];
      return [
        {
          citationKey: `web:${index + 1}`,
          kind: 'web' as const,
          title: result.title.slice(0, 160),
          publisher: url.hostname,
          version: '',
          pageNumber: null,
          excerpt: result.snippet.slice(0, 320),
          url: url.href,
        },
      ];
    });
  } catch {
    return [];
  }
}
