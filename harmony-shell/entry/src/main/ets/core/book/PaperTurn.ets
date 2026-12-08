/** Draw the outgoing page, its turned edge and the cast shadow in the same coordinate space. */
export function paperTurnPath(width: number, height: number, progress: number, direction: number,
  layer: string): string {
  const amount = Math.max(0, Math.min(1, progress));
  const arc = Math.sin(Math.PI * amount);
  const seam = width * (1 - amount);
  const bow = width * 0.19 * arc;
  const fold = width * 0.105 * arc;
  const shadow = width * 0.08 * arc;
  const top = seam + bow * 0.35;
  const control = seam - bow;
  const bottom = seam - bow * 0.5;
  const x = (value: number): number => Math.round((direction < 0 ? width - value : value) * 100) / 100;
  if (layer === 'back') {
    return `M ${x(top)} 0 Q ${x(control)} ${height * 0.47} ${x(bottom)} ${height} ` +
      `L ${x(bottom + fold * 0.22)} ${height} Q ${x(control + fold * 1.75)} ${height * 0.45} ` +
      `${x(top + fold)} 0 Z`;
  }
  if (layer === 'shadow') {
    return `M ${x(top)} 0 Q ${x(control)} ${height * 0.47} ${x(bottom)} ${height} ` +
      `L ${x(bottom + fold + shadow * 0.3)} ${height} Q ${x(control + fold + shadow * 1.7)} ${height * 0.47} ` +
      `${x(top + fold + shadow)} 0 Z`;
  }
  return `M ${x(0)} 0 L ${x(top)} 0 Q ${x(control)} ${height * 0.47} ${x(bottom)} ${height} L ${x(0)} ${height} Z`;
}
