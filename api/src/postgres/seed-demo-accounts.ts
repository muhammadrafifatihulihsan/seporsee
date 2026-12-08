import type { LabelInput } from '../modules/scans/label-nutrition.ts';

/** Kata sandi bersama yang sederhana untuk seluruh 5 akun seed demo non-produksi. */
export const DEMO_ACCOUNT_PASSWORD = 'seporsee-demo-2026';

export interface DemoAccountSpec {
  readonly id: string;
  readonly email: string;
  readonly nickname: string;
  readonly focuses: readonly string[];
  readonly allergies:
    | { readonly status: 'unanswered' | 'none' }
    | {
        readonly status: 'reported';
        readonly known: readonly string[];
        readonly custom: readonly string[];
      };
  readonly explanationStyle: 'unset' | 'concise' | 'detailed';
  readonly showHomeSummary: boolean;
  readonly onboardingStep: 1 | 2 | 3 | 4;
}

/** 5 akun seed demo non-produksi dengan variasi onboarding, alergi, dan preferensi beranda. */
export const DEMO_ACCOUNTS: readonly DemoAccountSpec[] = [
  {
    id: '00000000-0000-4000-8000-000000000001',
    email: 'demo@seporsee.local',
    nickname: 'Rafi Demo',
    focuses: ['daily-nutrition', 'compare-labels'],
    allergies: { status: 'none' },
    explanationStyle: 'concise',
    showHomeSummary: true,
    onboardingStep: 4,
  },
  {
    id: '00000000-0000-4000-8000-000000000002',
    email: 'melia@seporsee.local',
    nickname: 'Melia',
    focuses: ['compare-labels', 'local-foods'],
    allergies: { status: 'reported', known: ['peanut', 'soy'], custom: ['wijen'] },
    explanationStyle: 'detailed',
    showHomeSummary: true,
    onboardingStep: 4,
  },
  {
    id: '00000000-0000-4000-8000-000000000003',
    email: 'hasan@seporsee.local',
    nickname: 'Hasan',
    focuses: ['daily-journal'],
    allergies: { status: 'reported', known: ['shellfish', 'milk'], custom: [] },
    explanationStyle: 'concise',
    showHomeSummary: false,
    onboardingStep: 4,
  },
  {
    id: '00000000-0000-4000-8000-000000000004',
    email: 'budi@seporsee.local',
    nickname: 'Budi Baru',
    focuses: [],
    allergies: { status: 'unanswered' },
    explanationStyle: 'unset',
    showHomeSummary: false,
    onboardingStep: 1,
  },
  {
    id: '00000000-0000-4000-8000-000000000005',
    email: 'siti@seporsee.local',
    nickname: 'Siti',
    focuses: ['daily-nutrition', 'daily-journal'],
    allergies: { status: 'none' },
    explanationStyle: 'detailed',
    showHomeSummary: true,
    onboardingStep: 4,
  },
];

export const DEMO_ACCOUNT_ID = DEMO_ACCOUNTS[0]?.id ?? '00000000-0000-4000-8000-000000000001';
export const DEMO_ACCOUNT_EMAIL = DEMO_ACCOUNTS[0]?.email ?? 'demo@seporsee.local';

/** Contoh label gizi kemasan terverifikasi untuk akun utama `demo@seporsee.local`. */
export const DEMO_LABEL: LabelInput = {
  productName: 'Susu Kedelai Rendah Gula',
  basis: 'serving',
  servingSize: { amount: '250', unit: 'ml' },
  consumedServings: '1',
  nutrients: {
    energyKcal: '140',
    carbohydrateG: '12',
    sugarG: '6',
    proteinG: '7',
    fatG: '5',
    fibreG: '2',
    sodiumMg: '95',
  },
};
