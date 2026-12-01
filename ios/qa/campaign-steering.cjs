// Observational QA controller only. This file is never bundled in Release.
// It chooses a pointer target; it cannot change game state or suppress losses.
function chooseCampaignTarget(s, inputDelay = .08) {
  const horizon = .85, step = .02, rate = s.stage === 0 ? 13 : 22;
  const py = s.H * s.playerY;
  const cars = s.objects.filter(o => o.type === 'car').map(o => ({...o}));
  const frames = [{t: 0, cars: cars.map(o => ({...o}))}];
  for (let t = step; t <= horizon + step / 2; t += step) {
    for (const o of cars) {
      let nextY = o.y + Math.max(1, s.speed * o.closing) * step;
      // A fast follower cannot pass through its slower leader. The previous
      // driver wrongly predicted that the follower had cleared a lane crossing.
      for (const b of cars) {
        if (b !== o && Math.abs(b.lane - o.lane) < .65 && b.y > o.y) {
          nextY = Math.min(nextY, Math.max(o.y, b.y - 85));
        }
      }
      o.y = nextY;
      if (o.dest !== undefined && o.from !== undefined) {
        const begins = o.swapAt ?? o.signal;
        if (begins !== undefined) {
          const f = Math.max(0, Math.min(1, (s.elapsed + t - begins) / s.shiftTime));
          o.lane = o.from + (o.dest - o.from) * f * f * (3 - 2 * f);
        }
      }
    }
    frames.push({t, cars: cars.map(o => ({...o}))});
  }
  // Keep a reserve to the protected finish, but do not cross live traffic for
  // an unnecessary pickup with a nearly full tank at the end of the stage.
  const wantsFuel = s.fuel < Math.min(90, Math.max(0, 27 - s.stageProgress) * 7 + 20);
  const delay = Math.max(0, Math.min(.2, inputDelay));
  const predictedPosition = (p, t, wait) => {
    const first = Math.min(t, wait);
    const atDispatch = s.targetPos + (s.playerPos - s.targetPos) * Math.exp(-rate * first);
    return t <= wait ? atDispatch : p + (atDispatch - p) * Math.exp(-rate * (t - wait));
  };
  const choices = [0, .5, 1, 1.5, 2].map(p => {
    let risk = 0, reward = -.8 * Math.abs(p - s.targetPos) + (p % 1 ? .35 : 0);
    for (const {t, cars: future} of frames) {
      // Dispatch time is uncertain, not a promise to wait before steering.
      // The exponential trajectories are monotone in dispatch delay, so these
      // endpoints enclose every arrival from immediate through the delay bound.
      const immediate = predictedPosition(p, t, 0), delayed = predictedPosition(p, t, delay);
      const lo = Math.min(immediate, delayed), hi = Math.max(immediate, delayed);
      for (const o of future) {
        // Reserve extra room for frame sampling and speed changes between
        // observations; the player's normal hitboxes remain unchanged.
        const gap = Math.abs(o.y - py);
        if (gap < 65 + Math.min(30, s.speed * t * .04) && o.lane > lo - .42 && o.lane < hi + .42) {
          risk += 1 - t * .5;
        }
      }
    }
    if (wantsFuel) for (const o of s.objects) {
      if (o.type === 'car') continue;
      const eta = (py - o.y) / Math.max(1, s.speed * o.closing);
      if (eta >= 0 && eta < horizon &&
          Math.abs(o.lane - predictedPosition(p, eta, 0)) < .30 &&
          Math.abs(o.lane - predictedPosition(p, eta, delay)) < .30) {
        reward += 15 / (1 + eta * 2);
      }
    }
    return {p, risk, reward};
  }).sort((a, b) => a.risk - b.risk || b.reward - a.reward);
  return {p: choices[0].p, choices};
}
module.exports = {chooseCampaignTarget};
