// Test helpers for the debug build. In the page: await import('/dev.js')
const c = document.getElementById('canvas');
window.errs = window.errs || [];
if (!window.hooked) { window.hooked = 1; const oe = console.error; console.error = (...a) => { errs.push(a.join(' ').slice(0, 240)); oe(...a); }; }
window.W = (ms) => new Promise((r) => setTimeout(r, ms));
const KEY = { KeyZ: 'z', KeyX: 'x', KeyM: 'm' };
window.K = async (code, ms = 70) => { const o = { code, key: KEY[code] || code, bubbles: true }; c.focus(); c.dispatchEvent(new KeyboardEvent('keydown', o)); await W(ms); c.dispatchEvent(new KeyboardEvent('keyup', o)); await W(60); };
window.A = async (n = 1, gap = 350) => { for (let i = 0; i < n; i++) { await K('KeyZ'); await W(gap); } };
window.E = () => [...new Set(errs)].slice(0, 6).join(' | ').slice(0, 900);
// Fingers: T(id, 'touchstart' | 'touchmove' | 'touchend', x, y)
window.T = (id, type, x, y) => { const t = new Touch({ identifier: id, target: c, clientX: x, clientY: y, pageX: x, pageY: y }); c.dispatchEvent(new TouchEvent(type, { bubbles: true, cancelable: true, changedTouches: [t], touches: type === 'touchend' ? [] : [t], targetTouches: type === 'touchend' ? [] : [t] })); };
