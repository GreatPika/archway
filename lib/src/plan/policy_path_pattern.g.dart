// Generated from contracts/json/policy.schema.json. Do not edit.
const policyRootProperties = {
  "examples",
  "exclude",
  "exclude_directory_basenames",
  "external_dependencies",
  "forbidden_reachability",
  "intra_module_file_cycles",
  "nodes",
  "projects",
  "scope",
  "structure",
  "subsystems",
  "version",
};

const policyUseSelectorPattern =
    "^(package|dart):[A-Za-z_][A-Za-z0-9_]*\$";

const policyPathPattern =
    "^(?!/|[A-Za-z]:)[^\\x00-\\x1f*?\\[\\]{}]+(?![\\s\\S])";

const namedExceptionUriPatterns = [
  "^[A-Za-z][A-Za-z0-9+.-]*:(?:[A-Za-z0-9._~:/?#\\[\\]@!\$&'()*+,;=-]|%[0-9A-Fa-f]{2})+(?![\\s\\S])",
  "^(?![^#]*#[^#]*#)",
  "^[A-Za-z][A-Za-z0-9+.-]*:(?:(?!//)[^\\[\\]]*|//(?:[^@\\[\\]/?#]*@)?(?:\\[[^\\[\\]/?#]+\\]|[A-Za-z0-9._~!\$&'()*+,;=%-]*)(?::[0-9]*)?(?:[/?#][^\\[\\]]*)?)(?![\\s\\S])",
  "^(?:[^\\[\\]]*\\[(?:v[0-9A-Fa-f]+\\.[A-Za-z0-9._~!\$&'()*+,;=:-]+|(?:(?:[0-9A-Fa-f]{1,4}:){7}[0-9A-Fa-f]{1,4}|(?!:*(?:[0-9A-Fa-f]{1,4}:+){7}[0-9A-Fa-f]{1,4})(?:[0-9A-Fa-f]{1,4}(?::[0-9A-Fa-f]{1,4}){0,6})?::(?:[0-9A-Fa-f]{1,4}(?::[0-9A-Fa-f]{1,4}){0,6})?|(?:(?:[0-9A-Fa-f]{1,4}:){6}|(?!:*(?:[0-9A-Fa-f]{1,4}:+){6})(?:[0-9A-Fa-f]{1,4}(?::[0-9A-Fa-f]{1,4}){0,4})?::(?:[0-9A-Fa-f]{1,4}:){0,5})(?:(?:25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])\\.){3}(?:25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9]))(?:%[0-9A-Fa-f]{2}(?:[A-Za-z0-9._~-]|%[0-9A-Fa-f]{2})*)?)\\])?[^\\[\\]]*(?![\\s\\S])",
];
