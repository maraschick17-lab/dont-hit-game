const {test} = require('node:test');
const assert = require('node:assert/strict');
const {chooseCampaignTarget} = require('../ios/qa/campaign-steering.cjs');
const snapshot = () => ({stage: 1, stageProgress: 15, elapsed: 15, fuel: 40,
  H: 844, playerY: .78, playerPos: 0, targetPos: 0, speed: 1200,
  shiftTime: .65, objects: []});

test('a queued fast follower remains hazardous while the free lane is safe', () => {
  for (const stage of [1, 2]) {
    const s = snapshot(); s.stage = stage;
    const py = s.H * s.playerY;
    s.objects = [
      {type: 'car', lane: 1, y: py + 110, closing: .2},
      {type: 'car', lane: 1, y: py + 25, closing: 1},
      {type: 'coin', lane: 2, y: py - 100, closing: 1}
    ];
    const before = JSON.stringify(s), choice = chooseCampaignTarget(s, 0);
    assert(choice.p <= .5, 'must not chase fuel through the still-queued follower');
    assert.equal(choice.choices.find(c => c.p === 0).risk, 0);
    assert(choice.choices.find(c => c.p === 2).risk > 0);
    assert.equal(JSON.stringify(s), before, 'controller must not mutate the game snapshot');
  }
});

test('fuel routing remains useful when needed, without chasing it near a safe finish', () => {
  const s = snapshot();
  s.objects = [{type: 'coin', lane: 2, y: s.H * s.playerY - 500, closing: 1}];
  assert.equal(chooseCampaignTarget(s, .08).p, 2);
  s.stageProgress = 26; s.fuel = 80;
  assert.equal(chooseCampaignTarget(s, .08).p, 0);
});

test('input dispatch latency is included in a lane-crossing decision', () => {
  const s = snapshot(); s.fuel = 100;
  s.playerPos = .5; s.targetPos = 1;
  s.objects = [{type: 'car', lane: 1, y: s.H * s.playerY - 80, closing: 1}];
  const delayed = chooseCampaignTarget(s, .12);
  assert(delayed.choices.find(c => c.p === 0).risk > 0,
    'cannot assume an instantaneous reversal before the touch arrives');
  assert.equal(chooseCampaignTarget(s, 0).choices.find(c => c.p === 0).risk, 0);
});

test('a latency allowance cannot invent a safe wait when the touch arrives immediately', () => {
  const s = snapshot(); s.speed = 800;
  s.objects = [
    {type: 'car', lane: 1, y: s.H * s.playerY, closing: 1},
    {type: 'coin', lane: 2, y: s.H * s.playerY - 320, closing: 1}
  ];
  const choice = chooseCampaignTarget(s, .08);
  assert(choice.p <= .5, 'immediate lane crossing is unsafe even if a delayed one would clear');
  assert(choice.choices.find(c => c.p === 2).risk > 0);
});
