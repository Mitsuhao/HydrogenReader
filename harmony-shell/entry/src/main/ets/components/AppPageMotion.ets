import { curves } from '@kit.ArkUI';
import { normalizeAppMotionDamping } from '../core/book/AppAppearance';

/** Fixed-duration curves keep transitions short even when a spring preset is selected. */
export function appMotionCurve(level: number, _swiper: boolean = false): Curve | ICurve {
  const preset = normalizeAppMotionDamping(level);
  return preset === 0 ? Curve.EaseOut : appControlMotionCurve(preset);
}

export function appControlMotionCurve(level: number): ICurve {
  const preset = normalizeAppMotionDamping(level);
  const damping = preset === 1 ? 34 : preset === 3 ? 44 : 39;
  return curves.springCurve(0, 1, 320, damping);
}

export const APP_PAGE_ENTER_MS: number = 280;
export const APP_PAGE_EXIT_MS: number = 195;
export const APP_REVEAL_MS: number = 210;
export const APP_NOTICE_MS: number = 150;

function springDamping(level: number): number {
  const preset = normalizeAppMotionDamping(level);
  return preset === 1 ? 0.50 : preset === 3 ? 0.77 : 0.60;
}

export function appSpringAnimation(level: number, reduceMotion: boolean,
  duration: number = APP_REVEAL_MS): AnimateParam {
  if (reduceMotion) return { duration: 0 };
  // ArkUI's physical spring inherits velocity when the same property is retargeted.
  const curve = level === 0 ? Curve.EaseOut : curves.springMotion(0.31, springDamping(level), 0.08);
  return { duration: duration, curve: curve };
}

/** Keep bounds predictable when a control moves or gains a hit area. */
export function appLayoutAnimation(reduceMotion: boolean, duration: number = APP_REVEAL_MS): AnimateParam {
  return { duration: reduceMotion ? 0 : duration, curve: Curve.EaseOut };
}

export function appNavSlideAnimation(hidden: boolean, level: number, reduceMotion: boolean): AnimateParam {
  if (reduceMotion) return { duration: 0 };
  if (!hidden) return appSpringAnimation(level, false, 260);
  // The negative initial slope lifts the bar slightly before it slides down.
  const curve = level === 0 ? Curve.EaseInOut : curves.cubicBezierCurve(0.28, -0.45, 0.52, 1);
  return { duration: 290, curve: curve };
}

export function appNavFadeAnimation(hidden: boolean, reduceMotion: boolean): AnimateParam {
  if (reduceMotion) return { duration: 0 };
  // Keep the fade visible during the upward spring and finish as the bar settles.
  return hidden ? { duration: 290, curve: Curve.EaseIn } : { duration: 330, curve: Curve.EaseInOut };
}

export function appDragReleaseCurve(velocity: number, remaining: number, level: number): Curve | ICurve {
  if (level === 0) return Curve.EaseOut;
  const normalized = Math.abs(remaining) < 1 || !Number.isFinite(velocity) ? 0 :
    Math.max(-12, Math.min(12, velocity / remaining));
  const stiffness = 410;
  return curves.interpolatingSpring(normalized, 1, stiffness, 2 * Math.sqrt(stiffness) * springDamping(level));
}

export function appRouteTransition(level: number, reduceMotion: boolean, subsection: boolean,
  centerX: string, centerY: string): TransitionEffect {
  if (reduceMotion) return TransitionEffect.IDENTITY;
  const distance = subsection ? 15 : 27;
  const enter = TransitionEffect.opacity(0.45).combine(TransitionEffect.translate({ x: distance }))
    .combine(TransitionEffect.scale({ x: 0.978, y: 0.978, centerX: centerX, centerY: centerY }))
    .animation(appSpringAnimation(level, false, APP_PAGE_ENTER_MS));
  const exit = TransitionEffect.OPACITY.combine(TransitionEffect.translate({ x: distance }))
    .animation(appLayoutAnimation(false, APP_PAGE_EXIT_MS));
  return TransitionEffect.asymmetric(enter, exit);
}

export function appRevealTransition(level: number, reduceMotion: boolean, distance: number = 8): TransitionEffect {
  if (reduceMotion) return TransitionEffect.IDENTITY;
  const enter = TransitionEffect.opacity(0.55).combine(TransitionEffect.translate({ y: distance }))
    .animation(appSpringAnimation(level, false));
  const exit = TransitionEffect.OPACITY.combine(TransitionEffect.translate({ y: distance / 2 }))
    .animation(appLayoutAnimation(false, APP_NOTICE_MS));
  return TransitionEffect.asymmetric(enter, exit);
}

export function appOverlayTransition(level: number, reduceMotion: boolean, bottom: boolean): TransitionEffect {
  if (reduceMotion) return TransitionEffect.IDENTITY;
  const enter = TransitionEffect.opacity(0.50).combine(TransitionEffect.translate({ y: bottom ? 34 : 12 }))
    .combine(TransitionEffect.scale({ x: bottom ? 0.985 : 0.92, y: bottom ? 0.97 : 0.92,
      centerX: '50%', centerY: bottom ? '100%' : '50%' }))
    .animation(appSpringAnimation(level, false, APP_PAGE_ENTER_MS));
  const exit = TransitionEffect.OPACITY.combine(TransitionEffect.translate({ y: bottom ? 23 : 8 }))
    .animation(appLayoutAnimation(false, APP_PAGE_EXIT_MS));
  return TransitionEffect.asymmetric(enter, exit);
}

export function appNoticeTransition(reduceMotion: boolean): TransitionEffect {
  if (reduceMotion) return TransitionEffect.IDENTITY;
  return TransitionEffect.OPACITY.animation(appLayoutAnimation(false, APP_NOTICE_MS));
}

export const APP_MAIN_PAGES: string[] = ['shelf', 'explore', 'subscriptions', 'browser', 'settings'];

export function appMainIndex(page: string): number {
  return APP_MAIN_PAGES.indexOf(page);
}

export function mainNavScrollPosition(index: number, position: number): number {
  return Math.max(0, Math.min(APP_MAIN_PAGES.length - 1, index - position));
}

export function mainNavLabelOpacity(index: number, progress: number): number {
  return Math.max(0, 1 - Math.abs(index - progress));
}

export function touchAnchor(offset: number, extent: number): string {
  if (offset < 0 || !Number.isFinite(offset) || extent <= 0) return '50%';
  return `${Math.round(Math.min(1, offset / extent) * 100)}%`;
}

export function backDragOffset(distance: number, width: number): number {
  return Math.min(Math.max(0, distance), width > 0 ? width : 360);
}

export function commitsBackDrag(distance: number, velocity: number, width: number): boolean {
  const threshold = Math.max(64, Math.min(128, width * 0.24));
  return (distance >= threshold && velocity >= -180) || (distance >= 30 && velocity >= 650);
}
