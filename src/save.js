// Checkpoint + persistence. Uses localStorage when available (browser) and
// falls back to an in-memory store (tests / Electron pre-load).
const KEY = "umbral-hollow-save-v1";

const mem = { data: null };

function store() {
  try {
    if (typeof localStorage !== "undefined") return localStorage;
  } catch { /* access denied */ }
  return {
    getItem: () => mem.data,
    setItem: (_k, v) => { mem.data = v; },
    removeItem: () => { mem.data = null; },
  };
}

export function saveCheckpoint(state) {
  try { store().setItem(KEY, JSON.stringify(state)); } catch { /* ignore */ }
}

export function loadCheckpoint() {
  try {
    const raw = store().getItem(KEY);
    return raw ? JSON.parse(raw) : null;
  } catch { return null; }
}

export function clearSave() {
  try { store().removeItem(KEY); } catch { /* ignore */ }
}
