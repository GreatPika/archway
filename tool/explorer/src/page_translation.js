import { translatedHTML } from '#explorer/markup.js';

const attributeBindings = {
  'data-translate-label': 'aria-label',
  'data-translate-placeholder': 'placeholder',
  'data-translate-tooltip': 'data-tooltip',
};

export function translatePage(document, translator) {
  document.documentElement.lang = translator.locale;
  document.title = translator.text('page.title', { product: 'Archway' });
  for (const element of document.querySelectorAll('[data-translate]')) {
    element.textContent = translator.text(element.dataset.translate);
  }
  for (const [bindingAttribute, targetAttribute] of Object.entries(attributeBindings)) {
    for (const element of document.querySelectorAll(`[${bindingAttribute}]`)) {
      element.setAttribute(targetAttribute, translator.text(element.getAttribute(bindingAttribute)));
    }
  }
  document.getElementById('help-declared-link').textContent = translator.text('help.declaredLink', { field: 'allows' });
  const gestureKeycap = key => `<kbd class="kbd">${translatedHTML(translator, key)}</kbd>`;
  document.getElementById('help-pointer-actions').innerHTML = translatedHTML(translator, 'help.pointerActions', {}, {
    click: gestureKeycap('help.click'), doubleClick: gestureKeycap('help.doubleClick'),
    separator: '<span class="mx-1 opacity-40">·</span>',
  });
}
