import assert from 'node:assert/strict';
import test from 'node:test';

import { calculateLabel, type LabelInput } from '../src/modules/scans/label-nutrition.ts';

const label: LabelInput = {
  productName: 'Biskuit Uji',
  basis: 'serving',
  servingSize: { amount: '30', unit: 'g' },
  packageServings: '4',
  consumedServings: '1',
  nutrients: { energyKcal: '140', sugarG: '0', sodiumMg: '110' },
};

test('per kemasan dan konsumsi memakai basis berbeda serta mempertahankan nilai nol', () => {
  const result = calculateLabel(label);
  assert.deepEqual(result?.perPackage, { energyKcal: '560', sugarG: '0', sodiumMg: '440' });
  assert.deepEqual(result?.consumed, { energyKcal: '140', sugarG: '0', sodiumMg: '110' });
  assert.equal(result?.perServing.proteinG, undefined);
});

test('basis 100 ml memakai satuan yang sama dan menghitung dari nilai asli sebelum pembulatan', () => {
  const result = calculateLabel({
    productName: 'Minuman Uji',
    basis: '100ml',
    servingSize: { amount: '125', unit: 'ml' },
    consumedServings: '1.5',
    nutrients: { energyKcal: '17.25', saltG: '0.001' },
  });
  assert.deepEqual(result?.perServing, { energyKcal: '21.563', saltG: '0.001' });
  assert.deepEqual(result?.consumed, { energyKcal: '32.344', saltG: '0.002' });
  assert.equal(result?.perPackage, null);
  assert.equal(calculateLabel({ ...label, basis: '100ml' }), undefined);
  assert.equal(calculateLabel({ ...label, consumedServings: '0' }), undefined);
});
