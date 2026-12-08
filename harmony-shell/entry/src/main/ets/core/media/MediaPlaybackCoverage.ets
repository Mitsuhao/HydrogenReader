/** A completion event is eligible only after playback from the start without skipping forward. */
export class MediaPlaybackCoverage {
  private eligible: boolean = true;
  private sampled: boolean = false;
  private position: number = 0;
  private sampleTime: number = 0;
  private seeking: boolean = false;
  private seekOrigin: number = 0;

  reset(position: number): void {
    this.eligible = position <= 0;
    this.sampled = false;
    this.position = Math.max(0, position);
    this.sampleTime = 0;
    this.seeking = false;
  }

  resume(now: number = Date.now()): void {
    this.sampleTime = now;
  }

  beforeSeek(target: number, current: number): void {
    if (target > current) this.eligible = false;
    this.seekOrigin = Math.min(this.position + 250, current);
    this.seeking = true;
  }

  afterSeek(position: number, now: number = Date.now()): void {
    if (this.seeking && position > this.seekOrigin + 250) this.eligible = false;
    this.position = position;
    this.sampleTime = now;
    this.seeking = false;
  }

  observe(position: number, now: number = Date.now()): void {
    if (!this.eligible || this.seeking || !Number.isFinite(position) || position < 0 || this.sampleTime === 0) return;
    const elapsed = Math.max(0, now - this.sampleTime);
    // Both players offer at most 2× speed. Leave room for batched native callbacks and decoder jitter.
    if (position - this.position > elapsed * 2.5 + 1000) this.eligible = false;
    this.position = position;
    this.sampleTime = now;
    this.sampled = this.sampled || position > 0;
  }

  finish(duration: number, finalPosition: number, now: number = Date.now()): boolean {
    if (!this.sampled || !Number.isFinite(duration) || duration <= 0) return false;
    this.observe(Math.max(this.position, finalPosition), now);
    const tailTolerance = Math.min(1200, duration * 0.1);
    const complete = this.eligible && !this.seeking && this.position >= duration - tailTolerance;
    this.eligible = false;
    return complete;
  }
}
