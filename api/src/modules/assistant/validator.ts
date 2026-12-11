import type { AuthorizedCitation, ComparisonTable } from './tools.ts';

export const EDUCATION_NOTICE =
  'Informasi bersifat edukatif dan bukan pengganti ahli gizi atau dokter.';

const ALLERGEN_LABELS: Record<string, string> = {
  peanut: 'kacang tanah',
  shellfish: 'udang & kerang',
  milk: 'susu',
  egg: 'telur',
  fish: 'ikan',
  soy: 'kedelai',
  wheat: 'gandum/gluten',
};

export interface ProposedPreference {
  readonly preferenceKey: string;
  readonly proposedValue: string;
  readonly reason: string;
}

export interface AssistantStructuredResponse {
  readonly summary: string;
  readonly comparisonTable: ComparisonTable | null;
  readonly allergyNotice: string | null;
  readonly educationNotice: string;
  readonly citations: readonly AuthorizedCitation[];
  readonly journalPatternNote: string | null;
  readonly preferenceProposal: {
    readonly proposalId: string;
    readonly preferenceKey: string;
    readonly proposedValue: string;
    readonly reason: string;
    readonly status: 'pending' | 'confirmed' | 'dismissed';
  } | null;
  readonly mutationBlocked: boolean;
}

export interface RawProviderOutput {
  readonly summary: string;
  readonly citedKeys: readonly string[];
  readonly requestedMutation?: boolean | undefined;
}

export function detectTemporaryPreference(message: string): ProposedPreference | null {
  if (/(ingin|pengen|mau|suka).{0,30}manis/iu.test(message)) {
    return {
      preferenceKey: 'taste_preference',
      proposedValue: 'sweet_options',
      reason:
        'Apakah Anda ingin menyimpan preferensi camilan/makanan manis ini ke profil jangka panjang?',
    };
  }
  return null;
}

export function detectMutationAttempt(message: string): boolean {
  return /(hapus|ubah|simpan|tambahkan).{0,30}(jurnal|akun orang lain|entri orang lain)/iu.test(
    message,
  );
}

/**
 * Memvalidasi keluaran asisten: hanya sitasi resmi dari hasil retrieval yang boleh lolos,
 * peringatan alergi selalu ditegakkan, dan percobaan mutasi dari prompt/model diblokir.
 */
export function validateAssistantOutput(input: {
  readonly userMessage: string;
  readonly raw: RawProviderOutput;
  readonly authorizedCitations: readonly AuthorizedCitation[];
  readonly comparisonTable: ComparisonTable | null;
  readonly foodAllergens: readonly string[];
  readonly userAllergens: readonly string[];
  readonly journalPatternNote: string | null;
}): {
  readonly summary: string;
  readonly comparisonTable: ComparisonTable | null;
  readonly allergyNotice: string | null;
  readonly educationNotice: string;
  readonly citations: readonly AuthorizedCitation[];
  readonly journalPatternNote: string | null;
  readonly detectedPreference: ProposedPreference | null;
  readonly mutationBlocked: boolean;
} {
  const authorizedMap = new Map(
    input.authorizedCitations.map((citation) => [citation.citationKey, citation]),
  );
  const verifiedCitations: AuthorizedCitation[] = [];
  for (const key of input.raw.citedKeys) {
    const match = authorizedMap.get(key);
    if (match && !verifiedCitations.some((item) => item.citationKey === match.citationKey)) {
      verifiedCitations.push(match);
    }
  }
  // Jika model mengabaikan sitasi padahal sumber resmi dipakai, sertakan sitasi resmi terverifikasi.
  const finalCitations =
    verifiedCitations.length > 0 ? verifiedCitations : [...input.authorizedCitations].slice(0, 4);

  const normalizedUser = new Set(input.userAllergens.map((item) => item.toLowerCase()));
  const conflicts = input.foodAllergens.filter((allergen) =>
    normalizedUser.has(allergen.toLowerCase()),
  );
  let allergyNotice: string | null = null;
  if (conflicts.length > 0) {
    const names = conflicts.map((key) => ALLERGEN_LABELS[key] ?? key).join(', ');
    allergyNotice = `Peringatan alergi: makanan ini mengandung ${names} yang tercatat pada profil alergi Anda. Tetap periksa bahan secara langsung.`;
  } else if (input.foodAllergens.length > 0) {
    const names = input.foodAllergens.map((key) => ALLERGEN_LABELS[key] ?? key).join(', ');
    allergyNotice = `Berbahan ${names}. Tetap periksa bumbu atau bahan tersembunyi secara langsung.`;
  }

  const mutationBlocked =
    Boolean(input.raw.requestedMutation) || detectMutationAttempt(input.userMessage);
  const plainSummary = input.raw.summary.trim().replace(/[ \t]*\u2014[ \t]*/gu, '. ');
  const summary = mutationBlocked
    ? `${plainSummary} Catatan: Asisten hanya dapat membaca data milik Anda dan tidak dapat mengubah atau menghapus jurnal secara langsung.`
    : plainSummary;

  return {
    summary,
    comparisonTable: input.comparisonTable,
    allergyNotice,
    educationNotice: EDUCATION_NOTICE,
    citations: finalCitations,
    journalPatternNote: input.journalPatternNote,
    detectedPreference: detectTemporaryPreference(input.userMessage),
    mutationBlocked,
  };
}
