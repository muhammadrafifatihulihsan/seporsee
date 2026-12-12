import type { DeepSeekConfig } from '../scans/vision-provider.ts';
import type { AuthorizedCitation } from './comparison-tools.ts';

const FOOD_TOPIC_PATTERN =
  /\b(?:makanan|menu|resep|masakan|hidangan|camilan|cemilan|jajanan|sarapan|makan|daging|sapi|kambing|ayam|bebek|tempe|tahu|ikan|udang|cumi|seafood|sayur|nasi|mie|mi|bubur|roti|telur|sup|sop|soto)\b/iu;

const PUBLIC_FOOD_TERM_SPECS: readonly (readonly [RegExp, string])[] = [
  [/\bdaging\s+sapi\b/iu, 'daging sapi'],
  [/\bdaging\s+kambing\b/iu, 'daging kambing'],
  [/\bdaging\b/iu, 'daging'],
  [/\bsapi\b/iu, 'sapi'],
  [/\bkambing\b/iu, 'kambing'],
  [/\bayam\b/iu, 'ayam'],
  [/\bbebek\b/iu, 'bebek'],
  [/\bikan\b/iu, 'ikan'],
  [/\budang\b/iu, 'udang'],
  [/\bcumi\b/iu, 'cumi'],
  [/\bseafood\b/iu, 'seafood'],
  [/\btelur\b/iu, 'telur'],
  [/\btempe\b/iu, 'tempe'],
  [/\btahu\b/iu, 'tahu'],
  [/\bsayur\b/iu, 'sayur'],
  [/\bnasi\b/iu, 'nasi'],
  [/\bmie?\b/iu, 'mie'],
  [/\bbubur\b/iu, 'bubur'],
  [/\broti\b/iu, 'roti'],
  [/\boat\b/iu, 'oat'],
  [/\bkentang\b/iu, 'kentang'],
  [/\bjamur\b/iu, 'jamur'],
  [/\bgurih(?:2|-gurih)?\b/iu, 'gurih'],
  [/\bped[ae]s(?:2|-ped[ae]s)?\b/iu, 'pedas'],
  [/\bmanis(?:2|-manis)?\b/iu, 'manis'],
  [/\basam\b/iu, 'asam'],
  [/\bsegar\b/iu, 'segar'],
  [/\b(?:ber)?kuah(?:2)?\b/iu, 'berkuah'],
  [/\b(?:sup|sop)\b/iu, 'sop'],
  [/\bsoto\b/iu, 'soto'],
  [/\brawon\b/iu, 'rawon'],
  [/\brendang\b/iu, 'rendang'],
  [/\bsemur\b/iu, 'semur'],
  [/\bempal\b/iu, 'empal'],
  [/\bdendeng\b/iu, 'dendeng'],
  [/\bsate\b/iu, 'sate'],
  [/\bbakso\b/iu, 'bakso'],
  [/\bgulai\b/iu, 'gulai'],
  [/\btongseng\b/iu, 'tongseng'],
  [/\bsteak\b/iu, 'steak'],
  [/\btumis\b/iu, 'tumis'],
  [/\bpanggang\b/iu, 'panggang'],
  [/\bbakar\b/iu, 'bakar'],
  [/\brebus\b/iu, 'rebus'],
  [/\bkukus\b/iu, 'kukus'],
  [/\bgoreng\b/iu, 'goreng'],
  [/\bpepes\b/iu, 'pepes'],
  [/\bsarapan\b/iu, 'sarapan'],
  [/\b(?:camilan|cemilan)\b/iu, 'camilan'],
  [/\bvegetarian\b/iu, 'vegetarian'],
  [/\bvegan\b/iu, 'vegan'],
  [/\bpraktis\b/iu, 'praktis'],
  [/\bmurah\b/iu, 'murah'],
  [/\bsehat\b/iu, 'sehat'],
];

/** Hanya kata makanan umum yang masuk ke kueri publik, tanpa profil atau data jurnal. */
export function publicFoodQuery(message: string): string | undefined {
  if (
    !/\b(?:cari(?:kan)?|resep|ide|rekomendasi|enak|sedang tren|terbaru)\b/iu.test(message) ||
    !FOOD_TOPIC_PATTERN.test(message)
  ) {
    return undefined;
  }
  return ['ide resep masakan Indonesia', ...publicFoodTerms(message)].join(' ');
}

function publicFoodTerms(message: string): string[] {
  const normalized = message.toLowerCase();
  const terms: string[] = [];
  for (const [pattern, label] of PUBLIC_FOOD_TERM_SPECS) {
    if (!pattern.test(normalized)) continue;
    if (terms.some((existing) => existing.includes(label))) continue;
    terms.push(label);
    if (terms.length >= 4) break;
  }
  return terms;
}

/** Sends only public food terms from a proposed identity, never free-form scan text. */
export function publicMealLookupQuery(...names: string[]): string | undefined {
  const terms = [...new Set(names.flatMap(publicFoodTerms))].slice(0, 6);
  return terms.length === 0 ? undefined : ['bahan makanan Indonesia', ...terms].join(' ');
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
      const excerpt = typeof result?.summary === 'string' ? result.summary : result?.snippet;
      if (
        typeof result?.title !== 'string' ||
        typeof result?.url !== 'string' ||
        typeof excerpt !== 'string' ||
        !excerpt.trim()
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
          excerpt: excerpt.slice(0, 320),
          url: url.href,
        },
      ];
    });
  } catch {
    return [];
  }
}
