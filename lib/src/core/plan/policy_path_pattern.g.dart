// Generated from contracts/json/policy.schema.json. Do not edit.
const policyVersion = 4;
const policyMinimumProjects = 1;

const policyRootProperties = {
  "examples",
  "exclude",
  "exclude_directory_basenames",
  "external_dependencies",
  "forbidden_dependencies",
  "forbidden_reachability",
  "intra_module_file_cycles",
  "layers",
  "nodes",
  "projects",
  "scope",
  "structure",
  "subsystems",
  "version",
};

const policyDirectShape = {"type": "object", "propertyNames": {"type": "string", "pattern": "^[A-Za-z][A-Za-z0-9_.-]*\$"}, "additionalProperties": {"type": "object", "properties": {"from": {"type": "array", "minItems": 1, "items": {"oneOf": [{"type": "object", "properties": {"module": {"type": "string", "pattern": "^[A-Za-z][A-Za-z0-9_.-]*\$"}}, "required": ["module"], "additionalProperties": false}, {"type": "object", "properties": {"subsystem": {"type": "string", "pattern": "^[A-Za-z][A-Za-z0-9_.-]*\$"}}, "required": ["subsystem"], "additionalProperties": false}, {"type": "object", "properties": {"path": {"type": "string"}}, "required": ["path"], "additionalProperties": false}]}}, "to": {"type": "array", "minItems": 1, "items": {"oneOf": [{"type": "object", "properties": {"module": {"type": "string", "pattern": "^[A-Za-z][A-Za-z0-9_.-]*\$"}}, "required": ["module"], "additionalProperties": false}, {"type": "object", "properties": {"path": {"type": "string"}}, "required": ["path"], "additionalProperties": false}, {"type": "object", "properties": {"dependency": {"type": "string", "pattern": "^(package|dart):[A-Za-z_][A-Za-z0-9_]*\$", "selectorKind": "use"}}, "required": ["dependency"], "additionalProperties": false}, {"type": "object", "properties": {"dependency": {"type": "string", "pattern": "^package:[A-Za-z_][A-Za-z0-9_]*(?![\\s\\S])", "selectorKind": "package"}, "target_file": {"type": "string"}}, "required": ["dependency", "target_file"], "additionalProperties": false}]}}, "except_from": {"type": "array", "items": {"type": "object", "properties": {"path": {"type": "string"}}, "required": ["path"], "additionalProperties": false}}}, "required": ["from", "to"], "additionalProperties": false}};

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
