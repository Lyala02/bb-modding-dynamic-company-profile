"""Audit private native contracts and test proposed pay seams; no installation."""
import argparse, hashlib, json, math, re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--output', type=Path, required=True)
    a = p.parse_args()
    rows = []
    for f in sorted((ROOT/'artifacts/reference/vanilla/scripts/contracts/contracts').glob('*.nut')):
        raw = f.read_bytes(); text = raw.decode('utf-8')
        rows.append({'contract': f.stem, 'sha256': hashlib.sha256(raw).hexdigest(),
                     'paymentMultCalls': len(re.findall(r'\bgetPaymentMult\(', text)),
                     'poolReferences': len(re.findall(r'Payment\.Pool\b', text)),
                     'paymentGetters': sorted(set(re.findall(r'Payment\.(get\w+)\(', text)))})
    by_name = {r['contract']: r for r in rows}
    sources = ROOT/'artifacts/reference/vanilla/scripts/contracts/contracts'
    returned = (sources/'return_item_contract.nut').read_text(encoding='utf-8')
    marauding = (sources/'marauding_greenskins_contract.nut').read_text(encoding='utf-8')
    assert re.search(r'Flags.set\("Bribe",[^;]*Payment.getOnCompletion\(', returned)
    assert re.search(r'Flags.set\("MerchantReward",[^;]*getPaymentMult\(', marauding)
    assert by_name['marauding_greenskins_contract']['paymentMultCalls'] == 2
    # Isolated prototype, independent of DCP production: a payment getter wrapper
    # cannot distinguish Return Item's reward from its incidental bribe call.
    native_round = lambda n: math.floor(n+0.5)
    completion = native_round(1000*0.75*0.1)*10
    decorated = native_round(1000*1.04*0.75*0.1)*10
    bribe = completion*2; decorated_bribe = decorated*2
    assert completion == 750 and decorated == 780
    assert bribe != decorated_bribe
    # A shared multiplier also changes the separate merchant reward, and a pool
    # multiplier changes every cost derived from that pool. Neither is isolated.
    merchant = max(150, 50*5*1.0); scaled_merchant = max(150, 50*5*1.04)
    assert merchant == 250 and scaled_merchant == 260
    result = {'status': 'passed', 'decision': 'defer_rank_pay', 'productionPayHooks': 0,
              'families': rows, 'familiesCount': len(rows),
              'familiesUsingPaymentMult': sum(r['paymentMultCalls'] > 0 for r in rows),
              'prototype': {'returnItemCompletion': [completion, decorated],
                            'returnItemIncidentalBribe': [bribe, decorated_bribe],
                            'maraudingIncidentalMerchantReward': [merchant, scaled_merchant]},
              'reason': 'Shared multiplier/pool/getter seams also affect excluded incidental income or costs. Complete isolation would need native family-specific economic rewrites. The approved honours-first release leaves all pay native.'}
    out = a.output.resolve()
    if not out.is_relative_to(ROOT): raise ValueError('Output must stay in DCP')
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_bytes((json.dumps(result, indent=2)+'\n').encode('utf-8'))
    print(json.dumps({k: result[k] for k in ['status','decision','familiesCount','familiesUsingPaymentMult','prototype']}))


if __name__ == '__main__': main()
