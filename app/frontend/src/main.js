import './style.css';

const notesEl = document.getElementById('notes');
const statsEl = document.getElementById('stats');
const cacheEl = document.getElementById('cache');
const errorEl = document.getElementById('error');
const form = document.getElementById('note-form');
const input = document.getElementById('note-input');

// Relative URLs keep the app same-origin everywhere (Compose, kind, EKS): no CORS.
async function api(path, options) {
  const res = await fetch(`/api${path}`, options);
  if (!res.ok) throw new Error(`Request failed: ${res.status}`);
  return res;
}

function showError(message) {
  errorEl.textContent = message;
  errorEl.hidden = !message;
}

async function loadNotes() {
  try {
    const res = await api('/notes');
    const notes = await res.json();
    cacheEl.textContent = `cache: ${res.headers.get('X-Cache') ?? 'n/a'}`;
    notesEl.replaceChildren(
      ...notes.map((n) => {
        const li = document.createElement('li');
        li.textContent = n.content; // textContent, never innerHTML
        return li;
      })
    );
    showError('');
  } catch (err) {
    showError(err.message);
  }
}

async function loadStats() {
  try {
    const { visits, pod } = await (await api('/stats')).json();
    statsEl.textContent = `Served by pod ${pod} | visits: ${visits ?? 'cache unavailable'}`;
  } catch (err) {
    statsEl.textContent = 'backend unreachable';
  }
}

form.addEventListener('submit', async (event) => {
  event.preventDefault();
  try {
    await api('/notes', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ content: input.value }),
    });
    input.value = '';
    await loadNotes();
  } catch (err) {
    showError(err.message);
  }
});

loadNotes();
loadStats();
setInterval(loadStats, 5000);
