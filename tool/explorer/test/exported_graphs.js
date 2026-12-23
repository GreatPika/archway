import { readFileSync } from 'node:fs';
import { createModel } from '#explorer/model.js';
import { layered } from './helpers.js';

const page = readFileSync(new URL('../../../.dart_tool/architecture.html', import.meta.url), 'utf8');
const data = JSON.parse(page.split('id="archway-data">')[1].split('</script>')[0]);
export const archway = createModel(data, data.source.policy_path);
export const graphs = [['Archway', archway], ['layered subsystems', layered]];
