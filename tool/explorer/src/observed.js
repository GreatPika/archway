import { esc } from '#explorer/markup.js';

export function observedHTML(data, text) {
  const source = path => {
    const href = data.source.project_root + path.split('/').map(encodeURIComponent).join('/');
    return `<a class="underline" href="${esc(href)}">${esc(path)}</a>`;
  };
  const link = edge => `<li data-edge class="border-b py-3">
    <strong>${source(edge.from)} → ${edge.kind === 'local' && !edge.to.startsWith('file:') ? source(edge.to) : esc(edge.to)}</strong>
    <div class="text-muted-foreground mt-1">${esc(edge.detail)}</div></li>`;
  const sections = ['links', 'violations', 'gaps', 'tool_errors', 'declarations', 'warnings', 'diagnostics'];
  return `<main class="h-dvh overflow-y-auto"><article class="mx-auto max-w-5xl p-6 [overflow-wrap:anywhere]">
    <h1 class="text-2xl font-semibold">${esc(text('observed.title'))} · ${esc(data.status)}</h1>
    ${sections.map(key => {
      const rows = data[key];
      if (!rows.length && key !== 'links') return '';
      const items = rows.map(key === 'links' ? link : row => `<li class="border-b py-3">${esc(row)}</li>`).join('');
      return `<section class="mt-6"><h2 class="text-lg font-semibold">${esc(text(key === 'tool_errors' ? 'observed.toolErrors' : 'observed.' + key))} (${rows.length})</h2>
        <ol class="font-mono text-sm">${items}</ol></section>`;
    }).join('')}
  </article></main>`;
}
