// Public rendering only: retain the original immutable tuple for retries.
// A conservative exact-token list is not a universal language classifier.
// Ordinary initials can have ambiguous meanings; never infer user intent.
const blocked = new Set(['ASS','FAG','FUK','FUC','KKK','KYS','NIG','SEX','TIT','DIE','148','88']);
const substitutions = Object.freeze({'0':'O','1':'I','3':'E','4':'A','5':'S','7':'T','8':'B'});
export function publicInitials(value) {
  if (typeof value !== 'string' || !/^[A-Z0-9]{1,3}$/.test(value)) return 'RTO';
  const folded = value.replace(/[0134578]/g, c => substitutions[c]);
  return blocked.has(value) || blocked.has(folded) ? 'RTO' : value;
}
