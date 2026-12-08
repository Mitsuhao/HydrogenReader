export interface WindowOrientationEvent {
  sequence: number;
  landscape: boolean;
  duration: number;
  source: string;
}

export function initialWindowOrientationEvent(): WindowOrientationEvent {
  return { sequence: 0, landscape: false, duration: 0, source: '' };
}

/** Recognize a quarter turn once, even when both window callbacks report it. */
export class WindowOrientationMotion {
  private width: number = 0;
  private height: number = 0;
  private sequence: number = 0;

  resetGeometry(): void {
    this.width = 0;
    this.height = 0;
  }

  observe(width: number, height: number, fullScreen: boolean, orientation: number = -1): WindowOrientationEvent | null {
    if (!Number.isFinite(width) || !Number.isFinite(height) || width <= 0 || height <= 0) return null;
    const landscape = width > height;
    // Ignore near-square intermediary frames until there is a clear layout direction again.
    if (Math.max(width, height) / Math.min(width, height) < 1.04) return null;

    const nativeDirection = Number.isInteger(orientation) && orientation >= 0 && orientation <= 3;
    if (nativeDirection && (orientation % 2 === 1) !== landscape) return null;
    const changed = this.width > 0 && (this.width > this.height) !== landscape;
    const swapped = fullScreen && Math.abs(width - this.height) <= this.height * 0.06 &&
      Math.abs(height - this.width) <= this.width * 0.06;
    this.width = width;
    this.height = height;
    if (!changed || (!nativeDirection && !swapped)) return null;

    this.sequence++;
    return { sequence: this.sequence, landscape: landscape, duration: 150, source: nativeDirection ? 'rotation' : 'geometry' };
  }
}
