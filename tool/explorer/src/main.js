import { createApp } from '#explorer/app.js';
import { createModel, failedModel } from '#explorer/model.js';

const store = createApp();
try {
  const data = JSON.parse(document.getElementById('archway-data').textContent);
  store.load(createModel(data, data.source.policy_path));
} catch (error) {
  store.load(failedModel(error.message));
}
