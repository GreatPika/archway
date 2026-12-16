import { englishEntries } from '#explorer/english_dictionary.js';

export const placeholderPattern = /\{([A-Za-z][A-Za-z0-9]*)\}/g;
export const pluralCategories = Object.freeze(['zero', 'one', 'two', 'few', 'many', 'other']);

export function createTranslator({ locale = 'en', entries = {} } = {}) {
  const rules = localePluralRules(locale);
  function selectTemplate(key, values) {
    if (!Object.hasOwn(englishEntries, key)) throw new Error(`Unknown Explorer dictionary key: ${key}`);
    const hasTranslation = Object.hasOwn(entries, key);
    const entry = hasTranslation ? entries[key] : englishEntries[key];
    if (typeof entry === 'string') return entry;
    const category = hasTranslation ? rules?.select(values.count) : values.count === 1 ? 'one' : 'other';
    return entry[category] ?? entry.other;
  }
  return Object.freeze({
    locale,
    text: (key, values = {}) => selectTemplate(key, values).replace(placeholderPattern, (_, name) => String(values[name])),
    templateParts: (key, values = {}) => selectTemplate(key, values).split(placeholderPattern),
  });
}

function localePluralRules(locale) {
  try {
    if (Intl.PluralRules.supportedLocalesOf(locale).length) return new Intl.PluralRules(locale);
  } catch {
    // Some browsers have no plural data for the dictionary's language.
  }
}

export const englishTranslator = createTranslator();
