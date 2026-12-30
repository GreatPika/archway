import { observedHTML } from '#explorer/observed.js';
import { createApp } from '#explorer/app.js';
import { createTranslator } from '#explorer/translator.js';
import { createModel, failedModel } from '#explorer/model.js';
import { translatePage } from '#explorer/page_translation.js';

const dictionaryJson = document.getElementById('archway-explorer-dictionary').textContent;
const translator = createTranslator(dictionaryJson ? JSON.parse(dictionaryJson) : undefined);
translatePage(document, translator);
try {
  const data = JSON.parse(document.getElementById('archway-data').textContent);
  if (data.status) {
    document.body.innerHTML = observedHTML(data, translator.text);
  } else {
    createApp(translator).load(createModel(data, data.source.policy_path));
  }
} catch (error) {
  console.error(error);
  createApp(translator).load(failedModel(error.message));
}
