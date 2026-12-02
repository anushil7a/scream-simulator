"""Validate saved Metronome native JSON without launching Studio."""
import argparse
import json
import math
from pathlib import Path


def check(result):
    assert result['ok'] and result['bossHealth'] == 0
    players = result['players']
    assert len(players) == len({player['id'] for player in players}) == 2
    assert sum(player['hits'] for player in players) == result['hitCount']
    assert math.isclose(sum(player['damage'] for player in players), 265, abs_tol=1e-4)
    for player in players:
        assert player['hits'] > 0 and player['damage'] >= 265 * .05
        assert player['promptShown'] and player['localSurvey'] and player['survey']
        assert player['cooldown'] > 0 and len(player['rewards']) == 1
        reward = player['rewards'][0]
        share = player['damage'] / 265
        assert math.isclose(reward['share'], share, abs_tol=1e-6)
        assert reward['xp'] == math.floor(100 * share)
        assert reward['coins'] == math.floor(35 * share)
        before, after = player['before'], player['after']
        assert before['level'] == after['level'] == 30
        assert after['xp'] - before['xp'] == reward['xp']
        assert after['coins'] - before['coins'] == reward['coins']
        assert player['receipt'] == (
            f"Whispering Metronome defeated · +{reward['xp']} XP · +{reward['coins']} coins"
            " · Regional survey completed"
        )
        assert player['receiptCount'] == 1


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    default = Path(__file__).resolve().parents[1] / 'evidence/metronome-coop-2026-12-01.json'
    parser.add_argument('result', type=Path, nargs='?', default=default)
    args = parser.parse_args()
    check(json.loads(args.result.read_text(encoding='utf-8')))
    print(f'PASS two-player contribution, payout, cooldown and receipt evidence in {args.result}')
